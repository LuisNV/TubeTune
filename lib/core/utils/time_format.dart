/// Định dạng giây thành `m:ss` hoặc `h:mm:ss`.
String formatSeconds(int totalSeconds) {
  final s = totalSeconds < 0 ? 0 : totalSeconds;
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = (s % 60).toString().padLeft(2, '0');
  if (h > 0) return '$h:${m.toString().padLeft(2, '0')}:$sec';
  return '$m:$sec';
}

String formatMegabytes(double bytes) {
  final mb = bytes / (1024 * 1024);
  return '${mb.toStringAsFixed(1)} MB';
}

/// Đọc thời gian người dùng gõ: `45`, `1:05`, `01:02:05`. Trả `null` nếu sai.
int? parseTimecode(String input) {
  final text = input.trim();
  if (text.isEmpty) return null;
  final parts = text.split(':');
  if (parts.length > 3) return null;
  final values = <int>[];
  for (final p in parts) {
    final v = int.tryParse(p.trim());
    if (v == null || v < 0) return null;
    values.add(v);
  }
  // Các phần sau phần đầu phải < 60 (vd. 1:75 là sai).
  for (var i = 1; i < values.length; i++) {
    if (values[i] >= 60) return null;
  }
  return values.fold<int>(0, (acc, v) => acc * 60 + v);
}
