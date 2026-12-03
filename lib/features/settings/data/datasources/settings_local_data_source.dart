import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/error/exceptions.dart';
import '../models/app_settings_model.dart';

abstract interface class SettingsLocalDataSource {
  Future<AppSettingsModel> read();
  Future<void> write(AppSettingsModel model);
}

class SettingsLocalDataSourceImpl implements SettingsLocalDataSource {
  SettingsLocalDataSourceImpl(this._prefs);
  final SharedPreferences _prefs;

  static String defaultSaveDirectory() {
    final home = Platform.environment['HOME'] ??
        Platform.environment['USERPROFILE'] ??
        Directory.current.path;
    return p.join(home, 'Music', 'TubeTune');
  }

  @override
  Future<AppSettingsModel> read() async {
    final keys = [
      AppSettingsModel.kSaveDir,
      AppSettingsModel.kBitrate,
      AppSettingsModel.kEmbed,
      AppSettingsModel.kYtDlp,
      AppSettingsModel.kFfmpeg,
      AppSettingsModel.kCookies,
    ];
    return AppSettingsModel.fromMap(
      {for (final k in keys) k: _prefs.get(k)},
      fallbackDir: defaultSaveDirectory(),
    );
  }

  @override
  Future<void> write(AppSettingsModel model) async {
    try {
      for (final e in model.toMap().entries) {
        final v = e.value;
        if (v is String) await _prefs.setString(e.key, v);
        if (v is int) await _prefs.setInt(e.key, v);
        if (v is bool) await _prefs.setBool(e.key, v);
      }
    } catch (e) {
      throw StorageException('Không lưu được cài đặt: $e');
    }
  }
}
