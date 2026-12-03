import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/download_repository.dart';

class ClearFinishedDownloads implements UseCase<Unit, NoParams> {
  const ClearFinishedDownloads(this._repo);
  final DownloadRepository _repo;

  @override
  Future<Result<Unit>> call(NoParams params) async {
    _repo.clearFinished();
    return const Success(unit);
  }
}
