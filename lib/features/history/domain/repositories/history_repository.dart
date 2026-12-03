import '../../../../core/utils/result.dart';
import '../entities/history_entry.dart';

abstract interface class HistoryRepository {
  Future<Result<List<HistoryEntry>>> getAll();
  Stream<List<HistoryEntry>> watch();
  Future<Result<Unit>> add(HistoryEntry entry);
  Future<Result<Unit>> remove(String id);
  Future<Result<Unit>> clear();
  Future<Result<Unit>> open(String path);
  Future<Result<Unit>> reveal(String path);
  bool exists(String path);
}
