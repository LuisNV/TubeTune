import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/file_name.dart';
import '../../../../core/utils/result.dart';
import '../entities/download_request.dart';
import '../repositories/download_repository.dart';

/// Kiểm tra và thêm một hay nhiều yêu cầu vào hàng đợi.
class EnqueueDownloads implements UseCase<List<String>, List<DownloadRequest>> {
  const EnqueueDownloads(this._repo);
  final DownloadRepository _repo;

  @override
  Future<Result<List<String>>> call(List<DownloadRequest> params) async {
    if (params.isEmpty) return const Error(ValidationFailure('Không có gì để tải'));
    final normalized = <DownloadRequest>[];
    for (final r in params) {
      if (r.outputDirectory.trim().isEmpty) {
        return const Error(ValidationFailure('Chưa chọn thư mục lưu'));
      }
      final clip = r.clip;
      if (clip != null && (clip.startSeconds < 0 || clip.lengthSeconds <= 0)) {
        return const Error(ValidationFailure('Đoạn cắt không hợp lệ'));
      }
      normalized.add(
        DownloadRequest(
          url: r.url,
          title: r.title,
          artist: r.artist,
          fileName: sanitizeFileName(stripExtension(r.fileName)),
          outputDirectory: r.outputDirectory,
          bitrateKbps: r.bitrateKbps,
          format: r.format,
          embedMetadata: r.embedMetadata,
          clip: clip,
          videoHeight: r.videoHeight,
        ),
      );
    }
    return Success(_repo.enqueue(normalized));
  }
}
