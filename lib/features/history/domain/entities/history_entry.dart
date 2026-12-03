/// Một file đã tải/xuất xong.
class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.title,
    required this.filePath,
    required this.bitrateKbps,
    required this.createdAt,
    this.sourceUrl,
    this.isClip = false,
    this.qualityLabel = '',
    this.isVideo = false,
  });

  final String id;
  final String title;
  final String filePath;
  final int bitrateKbps;
  final DateTime createdAt;
  final String? sourceUrl;
  final bool isClip;

  /// vd. "320 kbps", "MP4 · 720p". Rỗng với dữ liệu cũ → dùng [bitrateKbps].
  final String qualityLabel;
  final bool isVideo;

  String get displayQuality => qualityLabel.isNotEmpty ? qualityLabel : '$bitrateKbps kbps';
}
