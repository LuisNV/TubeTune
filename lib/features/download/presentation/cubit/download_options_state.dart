part of 'download_options_cubit.dart';

/// Tuỳ chọn tải trên màn hình chính: định dạng, chất lượng, tên file, metadata.
class DownloadOptionsState {
  const DownloadOptionsState({
    required this.quality,
    required this.videoQuality,
    this.format = MediaFormat.mp3,
    this.embedMetadata = true,
    this.fileName = '',
    this.fileNameVersion = 0,
  });

  final AudioQuality quality;
  final VideoQuality videoQuality;

  /// Màn hình chính chỉ cho chọn MP3 (âm thanh) hoặc MP4 (video).
  final MediaFormat format;
  final bool embedMetadata;
  final String fileName;

  /// Tăng mỗi khi tên file bị đặt lại từ bên ngoài (để view đồng bộ TextField).
  final int fileNameVersion;

  static List<AudioQuality> get qualities => AudioQuality.presets;
  static List<VideoQuality> get videoQualities => VideoQuality.presets;

  bool get isVideo => format.isVideo;

  /// Nhãn nút tải chính.
  String get actionLabel => isVideo ? 'Tải MP4' : 'Tải MP3';

  DownloadOptionsState copyWith({
    AudioQuality? quality,
    VideoQuality? videoQuality,
    MediaFormat? format,
    bool? embedMetadata,
    String? fileName,
    int? fileNameVersion,
  }) => DownloadOptionsState(
    quality: quality ?? this.quality,
    videoQuality: videoQuality ?? this.videoQuality,
    format: format ?? this.format,
    embedMetadata: embedMetadata ?? this.embedMetadata,
    fileName: fileName ?? this.fileName,
    fileNameVersion: fileNameVersion ?? this.fileNameVersion,
  );
}
