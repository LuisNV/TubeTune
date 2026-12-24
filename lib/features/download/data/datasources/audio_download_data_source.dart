import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/process/ffmpeg_client.dart';
import '../../../../core/process/yt_dlp_client.dart';
import '../../domain/entities/audio_quality.dart';
import '../../domain/entities/download_request.dart';

/// Tiến độ tổng hợp (0..1) và có đang chuyển đổi không.
typedef ProgressCallback = void Function(double progress, bool converting);

/// Một lượt tải đang chạy, có thể huỷ.
class DownloadHandle {
  DownloadHandle(this.result, this._cancel);
  final Future<String> result;
  final void Function() _cancel;
  void cancel() => _cancel();
}

abstract interface class AudioDownloadDataSource {
  DownloadHandle start(DownloadRequest request, ProgressCallback onProgress);
}

class AudioDownloadDataSourceImpl implements AudioDownloadDataSource {
  AudioDownloadDataSourceImpl(this._ytDlp, this._ffmpeg);

  final YtDlpClient _ytDlp;
  final FfmpegClient _ffmpeg;

  @override
  DownloadHandle start(DownloadRequest request, ProgressCallback onProgress) {
    void Function()? cancelCurrent;
    var cancelled = false;

    Future<String> run() async {
      await Directory(request.outputDirectory).create(recursive: true);
      final target = _uniquePath(request.outputDirectory, request.fileName, request.format.extension);

      if (request.clip == null) {
        final job = await _ytDlp.start(
          request.url,
          _fullArgs(request, target),
          streams: request.isVideo ? 2 : 1,
        );
        cancelCurrent = job.cancel;
        if (cancelled) job.cancel();
        job.progress.listen(
          (e) => onProgress(
            e.phase == YtDlpPhase.converting ? 0.99 : (e.percent ?? 0) * 0.98,
            e.phase == YtDlpPhase.converting,
          ),
        );
        return job.result;
      }

      // Có đoạn cắt: tải bản gốc vào thư mục tạm rồi cắt bằng ffmpeg. Nhiều đoạn của
      // cùng một video (vd. tách theo phân cảnh) dùng chung một bản tải gốc.
      // Video mã hoá lại lâu hơn nên dành nhiều phần tiến độ hơn cho bước cắt.
      final dlShare = request.isVideo ? 0.6 : 0.8;
      final key = _sourceKey(request);
      final shared = await _acquireSource(key, request);
      var released = false;
      void release({bool cancel = false}) {
        if (released) return;
        released = true;
        _releaseSource(key, shared, cancel: cancel);
      }

      cancelCurrent = () => release(cancel: true);
      if (cancelled) release(cancel: true);
      final sub = shared.progress.listen((pc) => onProgress(pc * dlShare, false));
      final String source;
      try {
        source = await shared.future;
      } finally {
        await sub.cancel();
      }
      if (cancelled) throw const ProcessCancelledException();

      try {
        final clip = request.clip!;
        onProgress(dlShare, true);
        await _ffmpeg.run(
          clipArgs(
            input: source,
            output: target,
            start: clip.startSeconds,
            end: clip.endSeconds,
            container: switch (request.format) {
              MediaFormat.mp3 => ClipContainer.mp3,
              MediaFormat.m4a => ClipContainer.m4a,
              MediaFormat.mp4 => ClipContainer.mp4,
            },
            audioKbps: request.bitrateKbps,
            fadeIn: clip.fadeIn,
            fadeOut: clip.fadeOut,
            fadeSeconds: clip.fadeSeconds,
            title: request.embedMetadata ? request.title : '',
            artist: request.embedMetadata ? request.artist : '',
          ),
          onStarted: (c) {
            cancelCurrent = c;
            if (cancelled) c();
          },
          onProgress: (sec) =>
              onProgress(dlShare + (1 - dlShare) * (sec / clip.lengthSeconds).clamp(0, 1), true),
        );
        return target;
      } finally {
        release();
      }
    }

    return DownloadHandle(run(), () {
      cancelled = true;
      cancelCurrent?.call();
    });
  }

  // ---- bản tải gốc dùng chung cho các đoạn cắt ------------------------------

  final _sources = <String, _SharedSource>{};

  /// Giữ bản gốc thêm một lúc sau khi đoạn cuối dùng xong, phòng khi người dùng cắt tiếp.
  static const _keepSource = Duration(minutes: 10);

  static String _sourceKey(DownloadRequest r) =>
      '${r.url}|${r.isVideo ? 'v${r.videoHeight ?? 'best'}' : 'a'}';

  Future<_SharedSource> _acquireSource(String key, DownloadRequest request) async {
    final existing = _sources[key];
    if (existing != null && !existing.failed && (!existing.done || File(existing.path ?? '').existsSync())) {
      existing
        ..users += 1
        ..expiry?.cancel();
      return existing;
    }

    final tmpDir = Directory(p.join((await getTemporaryDirectory()).path, 'tubetune', 'dl'));
    await tmpDir.create(recursive: true);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final progress = StreamController<double>.broadcast();
    late final _SharedSource entry;
    Future<String> download() async {
      final job = await _ytDlp.start(request.url, [
        if (request.isVideo)
          ...mp4FormatArgs(request.videoHeight)
        else ...[
          '-f',
          'bestaudio[ext=m4a]/bestaudio/best',
        ],
        '-o',
        _escape(p.join(tmpDir.path, '$stamp.%(ext)s')),
      ], streams: request.isVideo ? 2 : 1);
      entry.cancel = job.cancel;
      if (entry.users == 0) job.cancel();
      final sub = job.progress.listen((e) => progress.add(e.percent ?? 0));
      try {
        return await job.result;
      } finally {
        await sub.cancel();
        await progress.close();
      }
    }

    entry = _SharedSource(progress.stream)..users = 1;
    entry.future = download().then(
      (path) {
        entry
          ..done = true
          ..path = path;
        return path;
      },
      onError: (Object e) {
        entry.failed = true;
        if (identical(_sources[key], entry)) _sources.remove(key);
        throw e;
      },
    );
    // Mọi đoạn có thể đã huỷ trước khi tải xong: không để lỗi huỷ thành lỗi chưa xử lý.
    entry.future.ignore();
    _sources[key] = entry;
    return entry;
  }

  void _releaseSource(String key, _SharedSource entry, {bool cancel = false}) {
    entry.users -= 1;
    if (entry.users > 0) return;
    if (!entry.done) {
      // Không còn ai chờ bản đang tải: huỷ luôn.
      if (cancel) {
        entry.cancel?.call();
        if (identical(_sources[key], entry)) _sources.remove(key);
      }
      return;
    }
    entry.expiry = Timer(_keepSource, () {
      if (entry.users > 0) return;
      if (identical(_sources[key], entry)) _sources.remove(key);
      final path = entry.path;
      if (path != null) File(path).delete().ignore();
    });
  }

  List<String> _fullArgs(DownloadRequest r, String target) {
    final base = p.withoutExtension(target);
    final meta = r.embedMetadata
        ? ['--embed-metadata', '--embed-thumbnail', '--convert-thumbnails', 'jpg']
        : const <String>[];
    if (r.isVideo) {
      return [...mp4FormatArgs(r.videoHeight), ...meta, '-o', '${_escape(base)}.%(ext)s'];
    }
    return [
      '-f',
      'bestaudio/best',
      '-x',
      '--audio-format',
      r.format.extension,
      '--audio-quality',
      '${r.bitrateKbps}K',
      ...meta,
      '-o',
      '${_escape(base)}.%(ext)s',
    ];
  }

  /// `%` có nghĩa đặc biệt trong output template của yt-dlp.
  static String _escape(String path) => path.replaceAll('%', '%%');

  static String _uniquePath(String dir, String name, String ext) {
    var candidate = p.join(dir, '$name.$ext');
    var i = 1;
    while (File(candidate).existsSync()) {
      candidate = p.join(dir, '$name ($i).$ext');
      i++;
    }
    return candidate;
  }
}

/// Một bản tải gốc đang tải hoặc đã tải xong, dùng chung cho nhiều đoạn cắt.
class _SharedSource {
  _SharedSource(this.progress);

  /// Tiến độ tải (0..1).
  final Stream<double> progress;
  late final Future<String> future;
  void Function()? cancel;

  /// Số đoạn cắt đang dùng bản này.
  int users = 0;
  bool done = false;
  bool failed = false;
  String? path;
  Timer? expiry;
}
