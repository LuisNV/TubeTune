import '../../domain/entities/app_settings.dart';

/// Model tầng data: biết cách (de)serialize [AppSettings].
class AppSettingsModel {
  const AppSettingsModel(this.entity);
  final AppSettings entity;

  static const kSaveDir = 'settings.saveDirectory';
  static const kBitrate = 'settings.bitrate';
  static const kEmbed = 'settings.embedMetadata';
  static const kYtDlp = 'settings.ytDlpPath';
  static const kFfmpeg = 'settings.ffmpegPath';
  static const kCookies = 'settings.cookiesFromBrowser';

  factory AppSettingsModel.fromMap(Map<String, Object?> map, {required String fallbackDir}) =>
      AppSettingsModel(
        AppSettings(
          saveDirectory: (map[kSaveDir] as String?) ?? fallbackDir,
          defaultBitrateKbps: (map[kBitrate] as int?) ?? 320,
          embedMetadata: (map[kEmbed] as bool?) ?? true,
          ytDlpPath: (map[kYtDlp] as String?) ?? 'yt-dlp',
          ffmpegPath: (map[kFfmpeg] as String?) ?? 'ffmpeg',
          cookiesFromBrowser: (map[kCookies] as String?) ?? '',
        ),
      );

  Map<String, Object> toMap() => {
    kSaveDir: entity.saveDirectory,
    kBitrate: entity.defaultBitrateKbps,
    kEmbed: entity.embedMetadata,
    kYtDlp: entity.ytDlpPath,
    kFfmpeg: entity.ffmpegPath,
    kCookies: entity.cookiesFromBrowser,
  };
}
