part of 'history_cubit.dart';

class HistoryState {
  const HistoryState({this.all = const [], this.query = '', this.message});

  /// Toàn bộ lịch sử (chưa lọc).
  final List<HistoryEntry> all;
  final String query;
  final UiMessage? message;

  /// Danh sách đã lọc theo ô tìm kiếm.
  List<HistoryEntry> get entries {
    if (query.isEmpty) return all;
    final q = query.toLowerCase();
    return all.where((e) => e.title.toLowerCase().contains(q)).toList();
  }

  bool get isEmpty => all.isEmpty;

  HistoryState copyWith({List<HistoryEntry>? all, String? query, UiMessage? message}) =>
      HistoryState(all: all ?? this.all, query: query ?? this.query, message: message ?? this.message);
}
