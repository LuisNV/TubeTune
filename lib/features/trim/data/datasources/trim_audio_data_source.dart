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
    final key = base64Url.encode(utf8.encode(url)).replaceAll('=', '');
    final safeKey = key.length > 80 ? key.substring(key.length - 80) : key;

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
    return Waveform(
      [for (final v in peaks) (0.08 + 0.92 * (v / norm)).clamp(0.0, 1.0)],
      durationSeconds: audio.durationSeconds,
    );
  }

  @override
  Future<String> export(ExportRequest r, void Function(double)? onProgress) async {
    await Directory(r.outputDirectory).create(recursive: true);
    final target = _uniquePath(r.outputDirectory, r.fileName, r.format.extension);
    final s = r.selection;
    final fade = math.min(2, s.length ~/ 2);
    final filters = [
      if (s.fadeIn && fade > 0) 'afade=t=in:st=0:d=$fade',
      if (s.fadeOut && fade > 0) 'afade=t=out:st=${s.length - fade}:d=$fade',
    ].join(',');

    await _ffmpeg.run(
      [
        '-ss', '${s.start}',
        '-to', '${s.end}',
        '-i', r.audio.path,
        '-vn',
        if (filters.isNotEmpty) ...['-af', filters],
        ...switch (r.format) {
          ExportFormat.mp3 => ['-c:a', 'libmp3lame', '-b:a', '${r.bitrateKbps}k'],
          ExportFormat.m4a => ['-c:a', 'aac', '-b:a', '${r.bitrateKbps}k'],
          ExportFormat.ringtone => ['-c:a', 'aac', '-b:a', '256k', '-f', 'ipod'],
        },
        if (r.title.isNotEmpty) ...['-metadata', 'title=${r.title}'],
        if (r.artist.isNotEmpty) ...['-metadata', 'artist=${r.artist}'],
        target,
      ],
      onProgress: (sec) => onProgress?.call((sec / s.length).clamp(0, 1)),
    );
    onProgress?.call(1);
    return target;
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
