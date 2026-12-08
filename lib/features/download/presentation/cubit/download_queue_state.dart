part of 'download_queue_cubit.dart';

class DownloadQueueState {
  const DownloadQueueState({this.tasks = const [], this.message});

  final List<DownloadTask> tasks;

  /// Thông báo một lần (vd. lỗi khi mở file).
  final UiMessage? message;

  bool get hasFinished =>
      tasks.any((t) => t.status == DownloadStatus.completed || t.status == DownloadStatus.cancelled);
}
