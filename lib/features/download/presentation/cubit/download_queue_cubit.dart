import 'dart:async';

import '../../../../core/presentation/safe_cubit.dart';
import '../../../../core/presentation/ui_message.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/download_task.dart';
import '../../domain/usecases/clear_finished_downloads.dart';
import '../../domain/usecases/manage_download.dart';
import '../../domain/usecases/open_downloaded_file.dart';
import '../../domain/usecases/watch_download_queue.dart';

part 'download_queue_state.dart';

/// Cubit của panel "Hàng đợi".
class DownloadQueueCubit extends SafeCubit<DownloadQueueState> {
  DownloadQueueCubit({
    required WatchDownloadQueue watchQueue,
    required ManageDownload manageDownload,
    required ClearFinishedDownloads clearFinished,
    required OpenDownloadedFile openFile,
    required RevealDownloadedFile revealFile,
  }) : _manage = manageDownload,
       _clearFinished = clearFinished,
       _openFile = openFile,
       _revealFile = revealFile,
       super(DownloadQueueState(tasks: watchQueue.current)) {
    _sub = watchQueue(const NoParams())
        .listen((tasks) => safeEmit(DownloadQueueState(tasks: tasks, message: state.message)));
  }

  final ManageDownload _manage;
  final ClearFinishedDownloads _clearFinished;
  final OpenDownloadedFile _openFile;
  final RevealDownloadedFile _revealFile;
  late final StreamSubscription<List<DownloadTask>> _sub;

  void cancel(String id) => _manage(ManageDownloadParams(id, DownloadAction.cancel));
  void retry(String id) => _manage(ManageDownloadParams(id, DownloadAction.retry));
  void remove(String id) => _manage(ManageDownloadParams(id, DownloadAction.remove));
  void clearFinished() => _clearFinished(const NoParams());

  Future<void> open(DownloadTask task) => _withFile(task, _openFile.call);
  Future<void> reveal(DownloadTask task) => _withFile(task, _revealFile.call);

  Future<void> _withFile(DownloadTask task, Future<Result<Unit>> Function(String path) action) async {
    final path = task.outputPath;
    if (path == null) return;
    final error = (await action(path)).failureOrNull?.message;
    if (error != null) safeEmit(DownloadQueueState(tasks: state.tasks, message: UiMessage(error)));
  }

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
