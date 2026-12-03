import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../../core/process/ffmpeg_client.dart';
import '../../../../core/process/yt_dlp_client.dart';
import '../../domain/entities/export_format.dart';
import '../../domain/entities/export_request.dart';
import '../../domain/entities/prepared_audio.dart';
import '../../domain/entities/trim_selection.dart';
import '../../domain/entities/waveform.dart';

abstract interface class TrimAudioDataSource {
  Future<PreparedAudio> prepare(String url, void Function(double)? onProgress);
  Future<Waveform> waveform(PreparedAudio audio, int bars);
  Future<String> export(ExportRequest r, void Function(double)? onProgress);
}

class TrimAudioDataSourceImpl implements TrimAudioDataSource {
  TrimAudioDataSourceImpl(this._ytDlp, this._ffmpeg);

  final YtDlpClient _ytDlp;
  final FfmpegClient _ffmpeg;

  static const _sampleRate = 2000;

  Future<Directory> _cacheDir() async {
    final dir = Directory(p.join((await getTemporaryDirectory()).path, 'tubetune', 'trim'));
    await dir.create(recursive: true);
    return dir;
  }

  @override
  Future<PreparedAudio> prepare(String url, void Function(double)? onProgress) async {
    final dir = await _cacheDir();
    final safeKey = _key(url);

    // Tái sử dụng file đã tải trước đó.
    final existing = dir
        .listSync()
        .whereType<File>()
        .where((f) => p.basenameWithoutExtension(f.path) == safeKey && !f.path.endsWith('.part'))
        .toList();
    final String path;
    if (existing.isNotEmpty) {
      path = existing.first.path;
    } else {
      // Ưu tiên m4a để trình phát hệ thống (Windows/macOS/Linux) đều mở được.
      final job = await _ytDlp.start(url, [
        '-f', 'bestaudio[ext=m4a]/bestaudio/best',
        // `%` là ký tự đặc biệt trong output template của yt-dlp.
        '-o', p.join(dir.path.replaceAll('%', '%%'), '$safeKey.%(ext)s'),
      ]);
      job.progress.listen((e) => onProgress?.call(e.percent ?? 0));
      path = await job.result;
    }
    onProgress?.call(1);
    final pcm = await _ffmpeg.decodePcm(path, sampleRate: _sampleRate);
    _pcmCache[path] = pcm;
    return PreparedAudio(path: path, durationSeconds: math.max(1, pcm.length ~/ _sampleRate));
  }

  final _pcmCache = <String, List<int>>{};

  @override
  Future<Waveform> waveform(PreparedAudio audio, int bars) async {
    final pcm = _pcmCache[audio.path] ?? await _ffmpeg.decodePcm(audio.path, sampleRate: _sampleRate);
    final peaks = List<double>.filled(bars, 0);
    if (pcm.isEmpty) return Waveform(peaks, durationSeconds: audio.durationSeconds);
    final per = math.max(1, pcm.length ~/ bars);
    for (var b = 0; b < bars; b++) {
      final from = b * per;
      final to = math.min(pcm.length, from + per);
      var sum = 0.0;
      for (var i = from; i < to; i++) {
        final v = pcm[i] / 32768.0;
        sum += v * v;
      }
      final rms = to > from ? math.sqrt(sum / (to - from)) : 0.0;
      peaks[b] = rms;
    }
    final top = peaks.reduce(math.max);
    final norm = top <= 0 ? 1.0 : top;
    return Waveform([
      for (final v in peaks) (0.08 + 0.92 * (v / norm)).clamp(0.0, 1.0),
    ], durationSeconds: audio.durationSeconds);
  }

  @override
  Future<String> export(ExportRequest r, void Function(double)? onProgress) async {
    await Directory(r.outputDirectory).create(recursive: true);
    final target = _uniquePath(r.outputDirectory, r.fileName, r.format.extension);
    final s = r.selection;

    var input = r.audio.path;
    var share = 0.0; // phần tiến độ dành cho bước tải video
    if (r.format.isVideo) {
      share = 0.6;
      input = await _prepareVideo(r.sourceUrl, r.videoHeight, (p) => onProgress?.call(p * share));
    }

    await _ffmpeg.run(
      clipArgs(
        input: input,
        output: target,
        start: s.start,
        end: s.end,
        container: switch (r.format) {
          ExportFormat.mp3 => ClipContainer.mp3,
          ExportFormat.m4a => ClipContainer.m4a,
          ExportFormat.mp4 => ClipContainer.mp4,
          ExportFormat.ringtone => ClipContainer.ringtone,
        },
        audioKbps: r.bitrateKbps,
        fadeIn: s.fadeIn,
        fadeOut: s.fadeOut,
        fadeSeconds: TrimSelection.fadeSeconds,
        title: r.title,
        artist: r.artist,
      ),
      onProgress: (sec) => onProgress?.call(share + (1 - share) * (sec / s.length).clamp(0, 1)),
    );
    onProgress?.call(1);
    return target;
  }

  /// Tải video MP4 gốc vào bộ nhớ tạm (có cache theo link + chất lượng).
  Future<String> _prepareVideo(String url, int? height, void Function(double) onProgress) async {
    final dir = await _cacheDir();
    final key = '${_key(url)}-v${height ?? 'best'}';
    final existing = dir
        .listSync()
        .whereType<File>()
        .where((f) => p.basenameWithoutExtension(f.path) == key && f.path.endsWith('.mp4'))
        .toList();
    if (existing.isNotEmpty) return existing.first.path;
    final job = await _ytDlp.start(url, [
      ...mp4FormatArgs(height),
      '-o',
      p.join(dir.path.replaceAll('%', '%%'), '$key.%(ext)s'),
    ], streams: 2);
    job.progress.listen((e) => onProgress(e.percent ?? 0));
    return job.result;
  }

  static String _key(String url) {
    final key = base64Url.encode(utf8.encode(url)).replaceAll('=', '');
    return key.length > 80 ? key.substring(key.length - 80) : key;
  }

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
