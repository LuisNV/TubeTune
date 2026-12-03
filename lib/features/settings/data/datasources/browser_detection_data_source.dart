import 'dart:io';

import 'package:path/path.dart' as p;

/// Tìm trình duyệt có dữ liệu (profile) trên máy để yt-dlp đọc cookies.
abstract interface class BrowserDetectionDataSource {
  Set<String> detect();
}

class BrowserDetectionDataSourceImpl implements BrowserDetectionDataSource {
  const BrowserDetectionDataSourceImpl();

  @override
  Set<String> detect() {
    final env = Platform.environment;
    final home = env['HOME'] ?? env['USERPROFILE'] ?? '';
    final Map<String, List<String>> dirs;

    if (Platform.isMacOS) {
      final support = p.join(home, 'Library', 'Application Support');
      dirs = {
        'chrome': [p.join(support, 'Google', 'Chrome')],
        'edge': [p.join(support, 'Microsoft Edge')],
        'brave': [p.join(support, 'BraveSoftware', 'Brave-Browser')],
        'opera': [p.join(support, 'com.operasoftware.Opera')],
        'vivaldi': [p.join(support, 'Vivaldi')],
        'chromium': [p.join(support, 'Chromium')],
        'firefox': [p.join(support, 'Firefox', 'Profiles')],
        'safari': [
          p.join(home, 'Library', 'Containers', 'com.apple.Safari', 'Data', 'Library', 'Cookies'),
          p.join(home, 'Library', 'Cookies'),
        ],
      };
    } else if (Platform.isWindows) {
      final local = env['LOCALAPPDATA'] ?? '';
      final roaming = env['APPDATA'] ?? '';
      dirs = {
        'chrome': [p.join(local, 'Google', 'Chrome', 'User Data')],
        'edge': [p.join(local, 'Microsoft', 'Edge', 'User Data')],
        'brave': [p.join(local, 'BraveSoftware', 'Brave-Browser', 'User Data')],
        'opera': [p.join(roaming, 'Opera Software', 'Opera Stable')],
        'vivaldi': [p.join(local, 'Vivaldi', 'User Data')],
        'chromium': [p.join(local, 'Chromium', 'User Data')],
        'firefox': [p.join(roaming, 'Mozilla', 'Firefox', 'Profiles')],
      };
    } else {
      final config = env['XDG_CONFIG_HOME'] ?? p.join(home, '.config');
      dirs = {
        'chrome': [p.join(config, 'google-chrome')],
        'edge': [p.join(config, 'microsoft-edge')],
        'brave': [p.join(config, 'BraveSoftware', 'Brave-Browser')],
        'opera': [p.join(config, 'opera')],
        'vivaldi': [p.join(config, 'vivaldi')],
        'chromium': [p.join(config, 'chromium')],
        'firefox': [
          p.join(home, '.mozilla', 'firefox'),
          p.join(home, 'snap', 'firefox', 'common', '.mozilla', 'firefox'),
        ],
      };
    }

    return {
      for (final e in dirs.entries)
        if (e.value.any((d) => d.isNotEmpty && Directory(d).existsSync())) e.key,
    };
  }
}
