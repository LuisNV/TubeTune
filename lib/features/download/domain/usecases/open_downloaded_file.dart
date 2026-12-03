import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/download_repository.dart';

class OpenDownloadedFile implements UseCase<Unit, String> {
  const OpenDownloadedFile(this._repo);
  final DownloadRepository _repo;

  @override
  Future<Result<Unit>> call(String path) => _repo.open(path);
}

class RevealDownloadedFile implements UseCase<Unit, String> {
  const RevealDownloadedFile(this._repo);
  final DownloadRepository _repo;

  @override
  Future<Result<Unit>> call(String path) => _repo.reveal(path);
}
