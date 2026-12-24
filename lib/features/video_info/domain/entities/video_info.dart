import 'video_chapter.dart';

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
    this.chapters = const [],
  });

  final String id;
  final String url;
  final String title;
  final String channel;
  final int? durationSeconds;
  final String? thumbnailUrl;

  /// Không rỗng khi link là playlist.
  final List<VideoInfo> entries;

  /// Các phân cảnh của video (rỗng nếu video không chia phân cảnh).
  final List<VideoChapter> chapters;

  bool get isPlaylist => entries.isNotEmpty;
  bool get hasChapters => chapters.length > 1;
}
