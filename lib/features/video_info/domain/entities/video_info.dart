/// Thông tin video (hoặc playlist) lấy từ link.
class VideoInfo {
  const VideoInfo({
    required this.id,
    required this.url,
    required this.title,
    required this.channel,
    this.durationSeconds,
    this.thumbnailUrl,
    this.entries = const [],
  });

  final String id;
  final String url;
  final String title;
  final String channel;
  final int? durationSeconds;
  final String? thumbnailUrl;

  /// Không rỗng khi link là playlist.
  final List<VideoInfo> entries;

  bool get isPlaylist => entries.isNotEmpty;
}
