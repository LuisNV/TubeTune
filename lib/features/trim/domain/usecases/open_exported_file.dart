import '../../../../core/utils/result.dart';
import '../repositories/trim_repository.dart';

class OpenExportedFile {
  const OpenExportedFile(this._repo);
  final TrimRepository _repo;

  Future<Result<Unit>> call(String path) => _repo.open(path);
}
