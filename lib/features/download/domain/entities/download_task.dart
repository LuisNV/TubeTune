import 'download_request.dart';

enum DownloadStatus { queued, downloading, converting, completed, failed, cancelled }

/// Một mục trong hàng đợi.
class DownloadTask {
  const DownloadTask({
    required this.id,
    required this.request,
    this.status = DownloadStatus.queued,
    this.progress = 0,
    this.outputPath,
    this.error,
  });

  final String id;
  final DownloadRequest request;
  final DownloadStatus status;

  /// 0..1
  final double progress;
  final String? outputPath;
  final String? error;

  bool get isActive => status == DownloadStatus.downloading || status == DownloadStatus.converting;
  bool get isFinished =>
      status == DownloadStatus.completed ||
      status == DownloadStatus.failed ||
      status == DownloadStatus.cancelled;

  DownloadTask copyWith({
    DownloadStatus? status,
    double? progress,
    String? outputPath,
    String? error,
  }) =>
      DownloadTask(
        id: id,
        request: request,
        status: status ?? this.status,
        progress: progress ?? this.progress,
        outputPath: outputPath ?? this.outputPath,
        error: error ?? this.error,
      );
}
