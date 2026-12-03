import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/history_entry.dart';
import '../repositories/history_repository.dart';

class GetHistory implements UseCase<List<HistoryEntry>, NoParams> {
  const GetHistory(this._repo);
  final HistoryRepository _repo;
  @override
  Future<Result<List<HistoryEntry>>> call(NoParams params) => _repo.getAll();
}

class WatchHistory implements StreamUseCase<List<HistoryEntry>, NoParams> {
  const WatchHistory(this._repo);
  final HistoryRepository _repo;
  @override
  Stream<List<HistoryEntry>> call(NoParams params) => _repo.watch();
}

class AddHistoryEntry implements UseCase<Unit, HistoryEntry> {
  const AddHistoryEntry(this._repo);
  final HistoryRepository _repo;
  @override
  Future<Result<Unit>> call(HistoryEntry params) => _repo.add(params);
}

class RemoveHistoryEntry implements UseCase<Unit, String> {
  const RemoveHistoryEntry(this._repo);
  final HistoryRepository _repo;
  @override
  Future<Result<Unit>> call(String id) => _repo.remove(id);
}

class ClearHistory implements UseCase<Unit, NoParams> {
  const ClearHistory(this._repo);
  final HistoryRepository _repo;
  @override
  Future<Result<Unit>> call(NoParams params) => _repo.clear();
}

class OpenHistoryFile implements UseCase<Unit, String> {
  const OpenHistoryFile(this._repo, {this.reveal = false});
  final HistoryRepository _repo;
  final bool reveal;
  @override
  Future<Result<Unit>> call(String path) => reveal ? _repo.reveal(path) : _repo.open(path);
}

class CheckHistoryFileExists {
  const CheckHistoryFileExists(this._repo);
  final HistoryRepository _repo;
  bool call(String path) => _repo.exists(path);
}
