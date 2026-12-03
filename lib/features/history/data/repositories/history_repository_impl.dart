import 'dart:async';
import 'dart:io';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/platform/file_launcher.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/history_entry.dart';
import '../../domain/repositories/history_repository.dart';
import '../datasources/history_local_data_source.dart';

class HistoryRepositoryImpl implements HistoryRepository {
  HistoryRepositoryImpl(this._local, this._launcher);

  final HistoryLocalDataSource _local;
  final FileLauncher _launcher;
  final _controller = StreamController<List<HistoryEntry>>.broadcast();
  List<HistoryEntry>? _cache;

  Future<List<HistoryEntry>> _entries() async => _cache ??= await _local.read();

  @override
  Future<Result<List<HistoryEntry>>> getAll() async => Success(List.unmodifiable(await _entries()));

  @override
  Stream<List<HistoryEntry>> watch() => _controller.stream;

  @override
  Future<Result<Unit>> add(HistoryEntry entry) =>
      _mutate((list) => [entry, ...list.where((e) => e.filePath != entry.filePath)]);

  @override
  Future<Result<Unit>> remove(String id) => _mutate((list) => list.where((e) => e.id != id).toList());

  @override
  Future<Result<Unit>> clear() => _mutate((_) => []);

  @override
  Future<Result<Unit>> open(String path) async =>
      await _launcher.openFile(path) ? const Success(unit) : const Error(StorageFailure('File không còn tồn tại'));

  @override
  Future<Result<Unit>> reveal(String path) async =>
      await _launcher.revealInFolder(path)
          ? const Success(unit)
          : const Error(StorageFailure('Không mở được thư mục'));

  @override
  bool exists(String path) => File(path).existsSync();

  Future<Result<Unit>> _mutate(List<HistoryEntry> Function(List<HistoryEntry>) change) async {
    try {
      final next = change(await _entries());
      await _local.write(next);
      _cache = next;
      _controller.add(List.unmodifiable(next));
      return const Success(unit);
    } on StorageException catch (e) {
      return Error(StorageFailure(e.message));
    }
  }
}
