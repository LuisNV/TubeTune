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
  });

  final String url;
  final String title;
  final String channel;
  final String suggestedFileName;
  final String saveDirectory;
  final int? durationSeconds;
  final int bitrateKbps;
}
