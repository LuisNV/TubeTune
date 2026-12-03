import '../../../../core/utils/result.dart';
import '../entities/download_request.dart';
import '../entities/download_task.dart';

abstract interface class DownloadRepository {
  List<DownloadTask> get tasks;
  Stream<List<DownloadTask>> watchQueue();

  /// Phát ra mỗi khi một tác vụ hoàn tất thành công.
  Stream<DownloadTask> watchCompleted();

  List<String> enqueue(List<DownloadRequest> requests);
  void cancel(String id);
  void retry(String id);
  void remove(String id);
  void clearFinished();

  Future<Result<Unit>> open(String path);
  Future<Result<Unit>> reveal(String path);
}
