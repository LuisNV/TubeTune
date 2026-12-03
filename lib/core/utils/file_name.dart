/// Loại bỏ các ký tự không hợp lệ trong tên file trên Windows/macOS/Linux.
String sanitizeFileName(String input) {
  final cleaned = input
      .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final noTrailingDots = cleaned.replaceAll(RegExp(r'[. ]+$'), '');
  return noTrailingDots.isEmpty ? 'audio' : noTrailingDots;
}

/// Bỏ phần mở rộng (vd. `.mp3`) nếu có.
String stripExtension(String fileName) {
  final i = fileName.lastIndexOf('.');
  if (i <= 0) return fileName;
  final ext = fileName.substring(i + 1).toLowerCase();
  const known = {'mp3', 'm4a', 'm4r', 'opus', 'webm', 'ogg', 'wav', 'aac'};
  return known.contains(ext) ? fileName.substring(0, i) : fileName;
}
