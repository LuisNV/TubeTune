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

  TrimSelection withFades({bool? fadeIn, bool? fadeOut}) => TrimSelection(
        start: start,
        end: end,
        total: total,
        fadeIn: fadeIn ?? this.fadeIn,
        fadeOut: fadeOut ?? this.fadeOut,
      );

  TrimSelection reset() => TrimSelection(start: 0, end: total, total: total, fadeIn: fadeIn, fadeOut: fadeOut);
}
