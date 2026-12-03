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
    this.format = AudioFormat.mp3,
    this.embedMetadata = true,
    this.clip,
  });

  final String url;
  final String title;
  final String artist;

  /// Tên file không gồm phần mở rộng.
  final String fileName;
  final String outputDirectory;
  final int bitrateKbps;
  final AudioFormat format;
  final bool embedMetadata;
  final ClipRange? clip;

  String get displayName => '$fileName.${format.extension}';
}
