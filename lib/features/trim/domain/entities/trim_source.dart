/// Đầu vào của màn hình Cắt đoạn (do feature gọi tới truyền vào).
class TrimSource {
  const TrimSource({
    required this.url,
    required this.title,
    required this.channel,
    required this.suggestedFileName,
    required this.saveDirectory,
    this.durationSeconds,
    this.bitrateKbps = 320,
    this.preferVideo = false,
    this.videoHeight = 720,
  });

  final String url;
  final String title;
  final String channel;
  final String suggestedFileName;
  final String saveDirectory;
  final int? durationSeconds;
  final int bitrateKbps;

  /// Mở màn Cắt đoạn với định dạng MP4 được chọn sẵn.
  final bool preferVideo;

  /// Chiều cao video tối đa khi xuất MP4, `null` = tốt nhất.
  final int? videoHeight;
}
