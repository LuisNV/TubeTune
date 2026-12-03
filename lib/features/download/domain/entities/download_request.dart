import 'audio_quality.dart';
import 'clip_range.dart';

/// Mọi thứ cần để tải một file audio.
class DownloadRequest {
  const DownloadRequest({
    required this.url,
    required this.title,
    required this.fileName,
    required this.outputDirectory,
    this.artist = '',
    this.bitrateKbps = 320,
    this.format = MediaFormat.mp3,
    this.embedMetadata = true,
    this.clip,
    this.videoHeight = 720,
  });

  final String url;
  final String title;
  final String artist;

  /// Tên file không gồm phần mở rộng.
  final String fileName;
  final String outputDirectory;
  final int bitrateKbps;
  final MediaFormat format;
  final bool embedMetadata;
  final ClipRange? clip;

  /// Chỉ dùng cho MP4: chiều cao tối đa, `null` = tốt nhất.
  final int? videoHeight;

  bool get isVideo => format.isVideo;

  /// vd. "320 kbps", "MP4 · 720p", "MP4 · tốt nhất".
  String get qualityLabel =>
      isVideo ? 'MP4 · ${videoHeight == null ? 'tốt nhất' : '${videoHeight}p'}' : '$bitrateKbps kbps';

  String get displayName => '$fileName.${format.extension}';
}
