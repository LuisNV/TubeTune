import '../../domain/entities/video_info.dart';

/// Ánh xạ JSON của `yt-dlp --dump-single-json` sang entity.
class VideoInfoModel {
  const VideoInfoModel._();

  static VideoInfo fromJson(Map<String, dynamic> json) {
    final isPlaylist = json['_type'] == 'playlist';
    final entries = isPlaylist
        ? ((json['entries'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(fromJson)
            .toList()
        : const <VideoInfo>[];
    final id = '${json['id'] ?? ''}';
    final url = (json['webpage_url'] ?? json['url'] ?? 'https://www.youtube.com/watch?v=$id') as String;

    return VideoInfo(
      id: id,
      url: url,
      title: (json['title'] as String?)?.trim().isNotEmpty == true ? json['title'] as String : 'Không có tiêu đề',
      channel: (json['channel'] ?? json['uploader'] ?? json['playlist_uploader'] ?? '') as String,
      durationSeconds: (json['duration'] as num?)?.round(),
      thumbnailUrl: _thumbnail(json),
      entries: entries,
    );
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
