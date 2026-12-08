part of 'settings_cubit.dart';

class SettingsState {
  const SettingsState({
    required this.settings,
    this.error,
    this.tools = const [],
    this.checking = false,
    this.version = '',
    this.installedBrowsers = const {},
  });

  final AppSettings settings;
  final String? error;
  final List<ToolStatus> tools;
  final bool checking;
  final String version;
  final Set<String> installedBrowsers;

  /// Trạng thái kiểm tra của một công cụ theo tên (`yt-dlp`, `ffmpeg`).
  ToolStatus? toolStatus(String name) {
    for (final t in tools) {
      if (t.name == name) return t;
    }
    return null;
  }

  /// Trình duyệt hiển thị để chọn: có trên máy, cộng "Không dùng" và lựa chọn hiện tại.
  List<MapEntry<String, String>> get browserOptions => AppSettings.supportedBrowsers.entries
      .where(
        (e) => e.key.isEmpty || installedBrowsers.contains(e.key) || e.key == settings.cookiesFromBrowser,
      )
      .toList();

  bool isBrowserInstalled(String key) => key.isEmpty || installedBrowsers.contains(key);

  SettingsState copyWith({
    AppSettings? settings,
    Object? error = keep,
    List<ToolStatus>? tools,
    bool? checking,
    String? version,
    Set<String>? installedBrowsers,
  }) => SettingsState(
    settings: settings ?? this.settings,
    error: error == keep ? this.error : error as String?,
    tools: tools ?? this.tools,
    checking: checking ?? this.checking,
    version: version ?? this.version,
    installedBrowsers: installedBrowsers ?? this.installedBrowsers,
  );
}
