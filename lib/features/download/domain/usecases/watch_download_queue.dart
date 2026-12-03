import '../../../../core/usecase/usecase.dart';
import '../entities/download_task.dart';
import '../repositories/download_repository.dart';

class WatchDownloadQueue implements StreamUseCase<List<DownloadTask>, NoParams> {
  const WatchDownloadQueue(this._repo);
  final DownloadRepository _repo;

  @override
  Stream<List<DownloadTask>> call(NoParams params) => _repo.watchQueue();

  List<DownloadTask> get current => _repo.tasks;
}
