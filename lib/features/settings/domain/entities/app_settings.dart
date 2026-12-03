/// Cài đặt người dùng (entity thuần, không phụ thuộc Flutter).
class AppSettings {
  const AppSettings({
    required this.saveDirectory,
    this.defaultBitrateKbps = 320,
    this.embedMetadata = true,
    this.ytDlpPath = 'yt-dlp',
    this.ffmpegPath = 'ffmpeg',
  });

  final String saveDirectory;
  final int defaultBitrateKbps;
  final bool embedMetadata;
  final String ytDlpPath;
  final String ffmpegPath;

  AppSettings copyWith({
    String? saveDirectory,
    int? defaultBitrateKbps,
    bool? embedMetadata,
    String? ytDlpPath,
    String? ffmpegPath,
  }) =>
      AppSettings(
        saveDirectory: saveDirectory ?? this.saveDirectory,
        defaultBitrateKbps: defaultBitrateKbps ?? this.defaultBitrateKbps,
        embedMetadata: embedMetadata ?? this.embedMetadata,
        ytDlpPath: ytDlpPath ?? this.ytDlpPath,
        ffmpegPath: ffmpegPath ?? this.ffmpegPath,
      );
}
