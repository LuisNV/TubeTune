import 'dart:async';

import '../../../../core/presentation/base_view_model.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/history_entry.dart';
import '../../domain/usecases/history_usecases.dart';

class HistoryViewModel extends BaseViewModel {
  HistoryViewModel({
    required GetHistory getHistory,
    required WatchHistory watchHistory,
    required RemoveHistoryEntry removeEntry,
    required ClearHistory clearHistory,
    required OpenHistoryFile openFile,
    required OpenHistoryFile revealFile,
    required CheckHistoryFileExists fileExists,
  })  : _getHistory = getHistory,
        _remove = removeEntry,
        _clear = clearHistory,
        _open = openFile,
        _reveal = revealFile,
        _exists = fileExists {
    _sub = watchHistory(const NoParams()).listen((list) {
      _entries = list;
      notify();
    });
  }

  final GetHistory _getHistory;
  final RemoveHistoryEntry _remove;
  final ClearHistory _clear;
  final OpenHistoryFile _open;
  final OpenHistoryFile _reveal;
  final CheckHistoryFileExists _exists;
  late final StreamSubscription<List<HistoryEntry>> _sub;

  List<HistoryEntry> _entries = const [];
  String _query = '';

  List<HistoryEntry> get entries {
    if (_query.isEmpty) return _entries;
    final q = _query.toLowerCase();
    return _entries.where((e) => e.title.toLowerCase().contains(q)).toList();
  }

  bool get isEmpty => _entries.isEmpty;

  String? _message;
  String? get message => _message;
  void consumeMessage() => _message = null;

  Future<void> load() async {
    _entries = (await _getHistory(const NoParams())).valueOrNull ?? const [];
    notify();
  }

  void search(String q) {
    _query = q.trim();
    notify();
  }

  bool fileExists(HistoryEntry e) => _exists(e.filePath);

  Future<void> open(HistoryEntry e) => _report(_open(e.filePath));
  Future<void> reveal(HistoryEntry e) => _report(_reveal(e.filePath));
  Future<void> remove(HistoryEntry e) => _report(_remove(e.id));
  Future<void> clear() => _report(_clear(const NoParams()));

  Future<void> _report(Future<Result<Unit>> action) async {
    final r = await action;
    final msg = r.failureOrNull?.message;
    if (msg != null) {
      _message = msg;
      notify();
    }
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
