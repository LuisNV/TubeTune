import '../../domain/entities/video_chapter.dart';
import '../../domain/entities/video_info.dart';

/// Ánh xạ JSON của `yt-dlp --dump-single-json` sang entity.
class VideoInfoModel {
  const VideoInfoModel._();

  static VideoInfo fromJson(Map<String, dynamic> json) {
    final isPlaylist = json['_type'] == 'playlist';
    final entries = isPlaylist
        ? ((json['entries'] as List?) ?? const []).whereType<Map<String, dynamic>>().map(fromJson).toList()
        : const <VideoInfo>[];
    final id = '${json['id'] ?? ''}';
    final url = (json['webpage_url'] ?? json['url'] ?? 'https://www.youtube.com/watch?v=$id') as String;
    final duration = (json['duration'] as num?)?.round();

    return VideoInfo(
      id: id,
      url: url,
      title: (json['title'] as String?)?.trim().isNotEmpty == true
          ? json['title'] as String
          : 'Không có tiêu đề',
      channel: (json['channel'] ?? json['uploader'] ?? json['playlist_uploader'] ?? '') as String,
      durationSeconds: duration,
      thumbnailUrl: _thumbnail(json),
      entries: entries,
      chapters: chapters(json['chapters'], duration),
    );
  }

  /// `chapters` của yt-dlp: `[{start_time, end_time, title}]` (giây, có thể lẻ).
  static List<VideoChapter> chapters(Object? raw, int? duration) {
    if (raw is! List) return const [];
    final result = <VideoChapter>[];
    for (final (i, c) in raw.indexed) {
      if (c is! Map) continue;
      final start = (c['start_time'] as num?)?.round();
      if (start == null) continue;
      var end = (c['end_time'] as num?)?.round() ?? duration;
      // Thiếu end_time: lấy điểm bắt đầu của phân cảnh sau.
      if (end == null && i + 1 < raw.length && raw[i + 1] is Map) {
        end = ((raw[i + 1] as Map)['start_time'] as num?)?.round();
      }
      if (end == null || end <= start) continue;
      final title = '${c['title'] ?? ''}'.trim();
      result.add(
        VideoChapter(
          title: title.isEmpty ? 'Phân cảnh ${result.length + 1}' : title,
          startSeconds: start,
          endSeconds: end,
        ),
      );
    }
    return result;
  }

  static String? _thumbnail(Map<String, dynamic> json) {
    final t = json['thumbnail'];
    if (t is String) return t;
    final list = json['thumbnails'];
    if (list is List && list.isNotEmpty) {
      final last = list.last;
      if (last is Map && last['url'] is String) return last['url'] as String;
    }
    return null;
  }
}
