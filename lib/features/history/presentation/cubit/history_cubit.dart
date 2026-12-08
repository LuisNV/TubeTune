import 'dart:async';

import '../../../../core/presentation/safe_cubit.dart';
import '../../../../core/presentation/ui_message.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/history_entry.dart';
import '../../domain/usecases/history_usecases.dart';

part 'history_state.dart';

class HistoryCubit extends SafeCubit<HistoryState> {
  HistoryCubit({
    required GetHistory getHistory,
    required WatchHistory watchHistory,
    required RemoveHistoryEntry removeEntry,
    required ClearHistory clearHistory,
    required OpenHistoryFile openFile,
    required OpenHistoryFile revealFile,
    required CheckHistoryFileExists fileExists,
  }) : _getHistory = getHistory,
       _remove = removeEntry,
       _clear = clearHistory,
       _open = openFile,
       _reveal = revealFile,
       _exists = fileExists,
       super(const HistoryState()) {
    _sub = watchHistory(const NoParams()).listen((list) => safeEmit(state.copyWith(all: list)));
  }

  final GetHistory _getHistory;
  final RemoveHistoryEntry _remove;
  final ClearHistory _clear;
  final OpenHistoryFile _open;
  final OpenHistoryFile _reveal;
  final CheckHistoryFileExists _exists;
  late final StreamSubscription<List<HistoryEntry>> _sub;

  Future<void> load() async {
    final list = (await _getHistory(const NoParams())).valueOrNull ?? const <HistoryEntry>[];
    safeEmit(state.copyWith(all: list));
  }

  void search(String q) => safeEmit(state.copyWith(query: q.trim()));

  bool fileExists(HistoryEntry e) => _exists(e.filePath);

  Future<void> open(HistoryEntry e) => _report(_open(e.filePath));
  Future<void> reveal(HistoryEntry e) => _report(_reveal(e.filePath));
  Future<void> remove(HistoryEntry e) => _report(_remove(e.id));
  Future<void> clear() => _report(_clear(const NoParams()));

  Future<void> _report(Future<Result<Unit>> action) async {
    final msg = (await action).failureOrNull?.message;
    if (msg != null) safeEmit(state.copyWith(message: UiMessage(msg)));
  }

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
