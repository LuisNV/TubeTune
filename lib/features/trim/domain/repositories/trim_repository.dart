import '../../../../core/utils/result.dart';
import '../entities/export_request.dart';
import '../entities/prepared_audio.dart';
import '../entities/waveform.dart';

typedef ProgressListener = void Function(double progress);

abstract interface class TrimRepository {
  /// Tải audio gốc về bộ nhớ tạm (có cache).
  Future<Result<PreparedAudio>> prepare(String url, {ProgressListener? onProgress});

  Future<Result<Waveform>> waveform(PreparedAudio audio, {int bars = 120});

  /// Xuất đoạn cắt, trả về đường dẫn file.
  Future<Result<String>> export(ExportRequest request, {ProgressListener? onProgress});

  /// Phát ra mỗi khi xuất xong.
  Stream<ExportedClip> watchExports();

  Future<Result<Unit>> open(String path);
}

/// Phát thử đoạn đã chọn.
abstract interface class AudioPreviewRepository {
  Stream<int> get positionMs;
  Stream<bool> get playing;
  Future<void> play(String path, {required int fromSeconds, required int toSeconds});
  Future<void> updateRange({required int fromSeconds, required int toSeconds});
  Future<void> pause();
  Future<void> dispose();
}
