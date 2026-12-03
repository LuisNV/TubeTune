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
      '-v', 'error',
      '-i', input,
      '-ac', '1',
      '-ar', '$sampleRate',
      '-f', 's16le',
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
      '-progress', 'pipe:1',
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
