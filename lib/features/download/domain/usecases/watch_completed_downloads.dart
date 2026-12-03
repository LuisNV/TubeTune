import '../../../../core/usecase/usecase.dart';
import '../entities/download_task.dart';
import '../repositories/download_repository.dart';

class WatchCompletedDownloads implements StreamUseCase<DownloadTask, NoParams> {
  const WatchCompletedDownloads(this._repo);
  final DownloadRepository _repo;

  @override
  Stream<DownloadTask> call(NoParams params) => _repo.watchCompleted();
}
