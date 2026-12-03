import 'dart:typed_data';

import 'process_runner.dart';
import 'tool_paths.dart';

/// Client dùng chung cho mọi feature cần ffmpeg.
class FfmpegClient {
  FfmpegClient(this._runner, this._paths);

  final ProcessRunner _runner;
  final ToolPaths _paths;

  static final _time = RegExp(r'out_time_ms=(\d+)');

  /// Giải mã file thành PCM 16-bit mono với [sampleRate] để vẽ waveform.
  Future<Int16List> decodePcm(String input, {int sampleRate = 2000}) async {
    final bytes = await _runner.runBytes(_paths.ffmpeg, [
      '-v',
      'error',
      '-i',
      input,
      '-ac',
      '1',
      '-ar',
      '$sampleRate',
      '-f',
      's16le',
      '-',
    ]);
    final data = Uint8List.fromList(bytes);
    return data.buffer.asInt16List(0, data.lengthInBytes ~/ 2);
  }

  /// Chạy ffmpeg với [args]; [onProgress] nhận số giây đã xử lý.
  /// Trả về hàm huỷ thông qua [onStarted].
  Future<void> run(
    List<String> args, {
    void Function(double seconds)? onProgress,
    void Function(void Function() cancel)? onStarted,
  }) async {
    final process = await _runner.start(_paths.ffmpeg, [
      '-hide_banner',
      '-y',
      '-progress',
      'pipe:1',
      '-nostats',
      ...args,
    ]);
    onStarted?.call(process.cancel);
    final sub = process.lines.listen((line) {
      final m = _time.firstMatch(line);
      if (m != null) onProgress?.call(int.parse(m.group(1)!) / 1e6);
    });
    try {
      await process.done;
    } finally {
      await sub.cancel();
    }
  }
}

/// Kiểu file đầu ra khi cắt.
enum ClipContainer { mp3, m4a, ringtone, mp4 }

/// Sinh tham số ffmpeg để cắt [input] từ [start] đến [end] (giây),
/// có fade in/out (cả hình và tiếng với MP4) và mã hoá lại cho chính xác.
List<String> clipArgs({
  required String input,
  required String output,
  required int start,
  required int end,
  required ClipContainer container,
  int audioKbps = 320,
  bool fadeIn = false,
  bool fadeOut = false,
  int fadeSeconds = 2,
  String title = '',
  String artist = '',
}) {
  final length = end - start;
  final fade = fadeSeconds.clamp(0, length ~/ 2);
  final outStart = length - fade;
  final audioFilters = [
    if (fadeIn && fade > 0) 'afade=t=in:st=0:d=$fade',
    if (fadeOut && fade > 0) 'afade=t=out:st=$outStart:d=$fade',
  ].join(',');
  final videoFilters = [
    if (fadeIn && fade > 0) 'fade=t=in:st=0:d=$fade',
    if (fadeOut && fade > 0) 'fade=t=out:st=$outStart:d=$fade',
  ].join(',');
  final isVideo = container == ClipContainer.mp4;

  return [
    '-ss',
    '$start',
    '-to',
    '$end',
    '-i',
    input,
    if (!isVideo) '-vn',
    if (isVideo && videoFilters.isNotEmpty) ...['-vf', videoFilters],
    if (audioFilters.isNotEmpty) ...['-af', audioFilters],
    ...switch (container) {
      ClipContainer.mp3 => ['-c:a', 'libmp3lame', '-b:a', '${audioKbps}k'],
      ClipContainer.m4a => ['-c:a', 'aac', '-b:a', '${audioKbps}k'],
      ClipContainer.ringtone => ['-c:a', 'aac', '-b:a', '256k', '-f', 'ipod'],
      ClipContainer.mp4 => [
        '-c:v',
        'libx264',
        '-preset',
        'veryfast',
        '-crf',
        '20',
        '-pix_fmt',
        'yuv420p',
        '-c:a',
        'aac',
        '-b:a',
        '192k',
        '-movflags',
        '+faststart',
      ],
    },
    if (title.isNotEmpty) ...['-metadata', 'title=$title'],
    if (artist.isNotEmpty) ...['-metadata', 'artist=$artist'],
    output,
  ];
}
