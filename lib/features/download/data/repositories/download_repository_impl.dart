import 'dart:async';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/platform/file_launcher.dart';
import '../../../../core/process/yt_dlp_client.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/download_request.dart';
import '../../domain/entities/download_task.dart';
import '../../domain/repositories/download_repository.dart';
import '../datasources/audio_download_data_source.dart';

/// Quản lý hàng đợi trong bộ nhớ, chạy tối đa [maxConcurrent] tác vụ cùng lúc.
class DownloadRepositoryImpl implements DownloadRepository {
  DownloadRepositoryImpl(this._source, this._launcher, {this.maxConcurrent = 2});

  final AudioDownloadDataSource _source;
  final FileLauncher _launcher;
  final int maxConcurrent;

  final _tasks = <DownloadTask>[];
  final _handles = <String, DownloadHandle>{};
  final _queueController = StreamController<List<DownloadTask>>.broadcast();
  final _completedController = StreamController<DownloadTask>.broadcast();
  int _seq = 0;

  @override
  List<DownloadTask> get tasks => List.unmodifiable(_tasks);

  @override
  Stream<List<DownloadTask>> watchQueue() => _queueController.stream;

  @override
  Stream<DownloadTask> watchCompleted() => _completedController.stream;

  @override
  List<String> enqueue(List<DownloadRequest> requests) {
    final ids = <String>[];
    for (final r in requests) {
      final id = 'dl-${DateTime.now().millisecondsSinceEpoch}-${_seq++}';
      _tasks.insert(0, DownloadTask(id: id, request: r));
      ids.add(id);
    }
    _emit();
    _pump();
    return ids;
  }

  @override
  void cancel(String id) {
    final handle = _handles[id];
    if (handle != null) {
      handle.cancel();
    } else {
      _update(
        id,
        (t) => t.status == DownloadStatus.queued ? t.copyWith(status: DownloadStatus.cancelled) : t,
      );
    }
  }

  @override
  void retry(String id) {
    final i = _tasks.indexWhere((t) => t.id == id);
    if (i < 0 || !_tasks[i].isFinished) return;
    _tasks[i] = DownloadTask(id: id, request: _tasks[i].request);
    _emit();
    _pump();
  }

  @override
  void remove(String id) {
    cancel(id);
    _tasks.removeWhere((t) => t.id == id);
    _emit();
  }

  @override
  void clearFinished() {
    _tasks.removeWhere((t) => t.status == DownloadStatus.completed || t.status == DownloadStatus.cancelled);
    _emit();
  }

  @override
  Future<Result<Unit>> open(String path) async => await _launcher.openFile(path)
      ? const Success(unit)
      : const Error(StorageFailure('Không mở được file'));

  @override
  Future<Result<Unit>> reveal(String path) async => await _launcher.revealInFolder(path)
      ? const Success(unit)
      : const Error(StorageFailure('Không mở được thư mục'));

  // ---------------------------------------------------------------------

  void _pump() {
    final running = _tasks.where((t) => t.isActive).length;
    var slots = maxConcurrent - running;
    // Chạy theo thứ tự thêm vào (cuối danh sách là cũ nhất).
    for (final t in _tasks.reversed.toList()) {
      if (slots <= 0) break;
      if (t.status == DownloadStatus.queued) {
        _run(t);
        slots--;
      }
    }
  }

  Future<void> _run(DownloadTask task) async {
    _update(task.id, (t) => t.copyWith(status: DownloadStatus.downloading, progress: 0));
    final handle = _source.start(task.request, (progress, converting) {
      _update(
        task.id,
        (t) => t.isActive
            ? t.copyWith(
                progress: progress,
                status: converting ? DownloadStatus.converting : DownloadStatus.downloading,
              )
            : t,
      );
    });
    _handles[task.id] = handle;

    try {
      final path = await handle.result;
      final done = _update(
        task.id,
        (t) => t.copyWith(status: DownloadStatus.completed, progress: 1, outputPath: path),
      );
      if (done != null) _completedController.add(done);
    } on ProcessCancelledException {
      _update(task.id, (t) => t.copyWith(status: DownloadStatus.cancelled));
    } on ToolNotFoundException catch (e) {
      _update(task.id, (t) => t.copyWith(status: DownloadStatus.failed, error: e.toString()));
    } on ProcessException catch (e) {
      _update(task.id, (t) => t.copyWith(status: DownloadStatus.failed, error: _friendly(e.message)));
    } catch (e) {
      _update(task.id, (t) => t.copyWith(status: DownloadStatus.failed, error: e.toString()));
    } finally {
      _handles.remove(task.id);
      _pump();
    }
  }

  DownloadTask? _update(String id, DownloadTask Function(DownloadTask) change) {
    final i = _tasks.indexWhere((t) => t.id == id);
    if (i < 0) return null;
    _tasks[i] = change(_tasks[i]);
    _emit();
    return _tasks[i];
  }

  void _emit() => _queueController.add(tasks);

  static String _friendly(String raw) {
    final known = YtDlpClient.friendlyError(raw);
    if (known != raw) return known;
    final l = raw.toLowerCase();
    if (l.contains('private video') || l.contains('sign in') || l.contains('blocked')) {
      return 'video riêng tư hoặc bị chặn';
    }
    if (l.contains('unavailable')) return 'video không khả dụng';
    if (l.contains('network') || l.contains('timed out') || l.contains('resolve')) {
      return 'lỗi mạng, hãy thử lại';
    }
    return raw;
  }
}
