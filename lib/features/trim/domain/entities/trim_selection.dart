/// Đoạn được chọn, luôn thoả 0 <= start < end <= total.
class TrimSelection {
  const TrimSelection({
    required this.start,
    required this.end,
    required this.total,
    this.fadeIn = true,
    this.fadeOut = true,
  });

  factory TrimSelection.full(int total) =>
      TrimSelection(start: 0, end: total < 1 ? 1 : total, total: total < 1 ? 1 : total);

  static const minLength = 1;
  static const fadeSeconds = 2;

  final int start;
  final int end;
  final int total;
  final bool fadeIn;
  final bool fadeOut;

  int get length => end - start;
  double get startFraction => start / total;
  double get lengthFraction => length / total;

  TrimSelection withStart(int value) => TrimSelection(
    start: value.clamp(0, end - minLength),
    end: end,
    total: total,
    fadeIn: fadeIn,
    fadeOut: fadeOut,
  );

  TrimSelection withEnd(int value) => TrimSelection(
    start: start,
    end: value.clamp(start + minLength, total),
    total: total,
    fadeIn: fadeIn,
    fadeOut: fadeOut,
  );

  /// Dời cả đoạn sao cho bắt đầu tại [value], giữ nguyên độ dài
  /// (kéo cả khung như Instagram).
  TrimSelection moveTo(int value) {
    final len = length;
    final s = value.clamp(0, total - len);
    return TrimSelection(start: s, end: s + len, total: total, fadeIn: fadeIn, fadeOut: fadeOut);
  }

  /// Đặt độ dài [seconds] tính từ điểm bắt đầu, dời lùi nếu vượt cuối bài.
  TrimSelection withLength(int seconds) {
    final len = seconds.clamp(minLength, total);
    final s = start.clamp(0, total - len);
    return TrimSelection(start: s, end: s + len, total: total, fadeIn: fadeIn, fadeOut: fadeOut);
  }

  TrimSelection withFades({bool? fadeIn, bool? fadeOut}) => TrimSelection(
    start: start,
    end: end,
    total: total,
    fadeIn: fadeIn ?? this.fadeIn,
    fadeOut: fadeOut ?? this.fadeOut,
  );

  TrimSelection reset() =>
      TrimSelection(start: 0, end: total, total: total, fadeIn: fadeIn, fadeOut: fadeOut);
}
