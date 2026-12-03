import '../../../../core/error/failures.dart';
import '../../../../core/utils/file_name.dart';
import '../../../../core/utils/result.dart';
import '../entities/export_request.dart';
import '../repositories/trim_repository.dart';

/// Kiểm tra quy tắc nghiệp vụ rồi xuất đoạn cắt.
class ExportClip {
  const ExportClip(this._repo);
  final TrimRepository _repo;

  static Failure? validate(ExportRequest r) {
    final max = r.format.maxSeconds;
    if (max != null && r.selection.length > max) {
      return ValidationFailure('Nhạc chuông tối đa $max giây, đoạn đang chọn dài ${r.selection.length} giây');
    }
    if (r.selection.length < 1) return const ValidationFailure('Đoạn cắt quá ngắn');
    if (r.outputDirectory.trim().isEmpty) return const ValidationFailure('Chưa chọn thư mục lưu');
    return null;
  }

  Future<Result<String>> call(ExportRequest request, {ProgressListener? onProgress}) async {
    final failure = validate(request);
    if (failure != null) return Error(failure);
    return _repo.export(
      ExportRequest(
        audio: request.audio,
        selection: request.selection,
        format: request.format,
        bitrateKbps: request.bitrateKbps,
        outputDirectory: request.outputDirectory,
        fileName: sanitizeFileName(stripExtension(request.fileName)),
        title: request.title,
        artist: request.artist,
        sourceUrl: request.sourceUrl,
        videoHeight: request.videoHeight,
      ),
      onProgress: onProgress,
    );
  }
}
