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
        final job = await _ytDlp.start(request.url, _extractArgs(request, target));
        cancelCurrent = job.cancel;
        if (cancelled) job.cancel();
        job.progress.listen((e) => onProgress(
              e.phase == YtDlpPhase.converting ? 0.99 : (e.percent ?? 0) * 0.98,
              e.phase == YtDlpPhase.converting,
            ));
        return job.result;
      }

      // Có đoạn cắt: tải audio gốc vào thư mục tạm rồi cắt bằng ffmpeg.
      final tmpDir = Directory(p.join((await getTemporaryDirectory()).path, 'tubetune', 'dl'));
      await tmpDir.create(recursive: true);
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final job = await _ytDlp.start(request.url, [
        '-f', 'bestaudio[ext=m4a]/bestaudio/best',
        '-o', _escape(p.join(tmpDir.path, '$stamp.%(ext)s')),
      ]);
      cancelCurrent = job.cancel;
      if (cancelled) job.cancel();
      job.progress.listen((e) => onProgress((e.percent ?? 0) * 0.8, false));
      final source = await job.result;
      if (cancelled) throw const ProcessCancelledException();

      try {
        final clip = request.clip!;
        onProgress(0.8, true);
        await _ffmpeg.run(
          [
            '-ss', '${clip.startSeconds}',
            '-to', '${clip.endSeconds}',
            '-i', source,
            '-vn',
            if (_filters(request).isNotEmpty) ...['-af', _filters(request)],
            ..._codecArgs(request.format, request.bitrateKbps),
            if (request.embedMetadata) ...[
              '-metadata', 'title=${request.title}',
              if (request.artist.isNotEmpty) ...['-metadata', 'artist=${request.artist}'],
            ],
            target,
          ],
          onStarted: (c) {
            cancelCurrent = c;
            if (cancelled) c();
          },
          onProgress: (sec) => onProgress(
            0.8 + 0.2 * (sec / clip.lengthSeconds).clamp(0, 1),
            true,
          ),
        );
        return target;
      } finally {
        File(source).delete().ignore();
      }
    }

    return DownloadHandle(run(), () {
      cancelled = true;
      cancelCurrent?.call();
    });
  }

  List<String> _extractArgs(DownloadRequest r, String target) {
    final base = p.withoutExtension(target);
    return [
      '-f', 'bestaudio/best',
      '-x',
      '--audio-format', r.format.extension,
      '--audio-quality', '${r.bitrateKbps}K',
      if (r.embedMetadata) ...['--embed-metadata', '--embed-thumbnail', '--convert-thumbnails', 'jpg'],
      '-o', '${_escape(base)}.%(ext)s',
    ];
  }

  static List<String> _codecArgs(AudioFormat f, int kbps) => switch (f) {
        AudioFormat.mp3 => ['-c:a', 'libmp3lame', '-b:a', '${kbps}k'],
        AudioFormat.m4a => ['-c:a', 'aac', '-b:a', '${kbps}k'],
      };

  static String _filters(DownloadRequest r) {
    final c = r.clip!;
    final fade = c.fadeSeconds.clamp(0, c.lengthSeconds ~/ 2);
    return [
      if (c.fadeIn && fade > 0) 'afade=t=in:st=0:d=$fade',
      if (c.fadeOut && fade > 0) 'afade=t=out:st=${c.lengthSeconds - fade}:d=$fade',
    ].join(',');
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
