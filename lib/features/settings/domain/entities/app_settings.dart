/// Cài đặt người dùng (entity thuần, không phụ thuộc Flutter).
class AppSettings {
  const AppSettings({
    required this.saveDirectory,
    this.defaultBitrateKbps = 320,
    this.embedMetadata = true,
    this.ytDlpPath = 'yt-dlp',
    this.ffmpegPath = 'ffmpeg',
    this.cookiesFromBrowser = '',
  });

  final String saveDirectory;
  final int defaultBitrateKbps;
  final bool embedMetadata;
  final String ytDlpPath;
  final String ffmpegPath;

  /// Trình duyệt lấy cookies YouTube; rỗng = không dùng.
  final String cookiesFromBrowser;

  static const supportedBrowsers = {
    '': 'Không dùng',
    'chrome': 'Chrome',
    'safari': 'Safari',
    'firefox': 'Firefox',
    'edge': 'Edge',
    'brave': 'Brave',
    'opera': 'Opera',
    'vivaldi': 'Vivaldi',
    'chromium': 'Chromium',
  };

  AppSettings copyWith({
    String? saveDirectory,
    int? defaultBitrateKbps,
    bool? embedMetadata,
    String? ytDlpPath,
    String? ffmpegPath,
    String? cookiesFromBrowser,
  }) =>
      AppSettings(
        saveDirectory: saveDirectory ?? this.saveDirectory,
        defaultBitrateKbps: defaultBitrateKbps ?? this.defaultBitrateKbps,
        embedMetadata: embedMetadata ?? this.embedMetadata,
        ytDlpPath: ytDlpPath ?? this.ytDlpPath,
        ffmpegPath: ffmpegPath ?? this.ffmpegPath,
        cookiesFromBrowser: cookiesFromBrowser ?? this.cookiesFromBrowser,
      );
}
