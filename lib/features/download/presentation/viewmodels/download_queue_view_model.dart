import 'dart:async';

import '../../../../core/presentation/base_view_model.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/download_task.dart';
import '../../domain/usecases/clear_finished_downloads.dart';
import '../../domain/usecases/manage_download.dart';
import '../../domain/usecases/open_downloaded_file.dart';
import '../../domain/usecases/watch_download_queue.dart';

/// ViewModel của panel "Hàng đợi".
class DownloadQueueViewModel extends BaseViewModel {
  DownloadQueueViewModel({
    required WatchDownloadQueue watchQueue,
    required ManageDownload manageDownload,
    required ClearFinishedDownloads clearFinished,
    required OpenDownloadedFile openFile,
    required RevealDownloadedFile revealFile,
  })  : _manage = manageDownload,
        _clearFinished = clearFinished,
        _openFile = openFile,
        _revealFile = revealFile,
        _tasks = watchQueue.current {
    _sub = watchQueue(const NoParams()).listen((tasks) {
      _tasks = tasks;
      notify();
    });
  }

  final ManageDownload _manage;
  final ClearFinishedDownloads _clearFinished;
  final OpenDownloadedFile _openFile;
  final RevealDownloadedFile _revealFile;
  late final StreamSubscription<List<DownloadTask>> _sub;

  List<DownloadTask> _tasks;
  List<DownloadTask> get tasks => _tasks;

  String? _message;

  /// Thông báo một lần (vd. lỗi khi mở file); view đọc rồi gọi [consumeMessage].
  String? get message => _message;
  void consumeMessage() => _message = null;

  bool get hasFinished => _tasks.any((t) =>
      t.status == DownloadStatus.completed || t.status == DownloadStatus.cancelled);

  void cancel(String id) => _manage(ManageDownloadParams(id, DownloadAction.cancel));
  void retry(String id) => _manage(ManageDownloadParams(id, DownloadAction.retry));
  void remove(String id) => _manage(ManageDownloadParams(id, DownloadAction.remove));
  void clearFinished() => _clearFinished(const NoParams());

  Future<void> open(DownloadTask task) async {
    final path = task.outputPath;
    if (path == null) return;
    final r = await _openFile(path);
    _message = r.failureOrNull?.message;
    if (_message != null) notify();
  }

  Future<void> reveal(DownloadTask task) async {
    final path = task.outputPath;
    if (path == null) return;
    final r = await _revealFile(path);
    _message = r.failureOrNull?.message;
    if (_message != null) notify();
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
