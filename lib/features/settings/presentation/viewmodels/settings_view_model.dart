import 'dart:async';

import '../../../../core/presentation/base_view_model.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/tool_status.dart';
import '../../domain/usecases/check_tools.dart';
import '../../domain/usecases/detect_browsers.dart';
import '../../domain/usecases/get_app_version.dart';
import '../../domain/usecases/pick_executable.dart';
import '../../domain/usecases/get_settings.dart';
import '../../domain/usecases/pick_save_directory.dart';
import '../../domain/usecases/update_settings.dart';
import '../../domain/usecases/watch_settings.dart';

class SettingsViewModel extends BaseViewModel {
  SettingsViewModel({
    required GetSettings getSettings,
    required WatchSettings watchSettings,
    required UpdateSettings updateSettings,
    required PickSaveDirectory pickSaveDirectory,
    required CheckTools checkTools,
    required DetectBrowsers detectBrowsers,
    required GetAppVersion getAppVersion,
    required PickExecutable pickExecutable,
    required AppSettings initial,
  })  : _getSettings = getSettings,
        _updateSettings = updateSettings,
        _pickSaveDirectory = pickSaveDirectory,
        _checkTools = checkTools,
        _detectBrowsers = detectBrowsers,
        _getAppVersion = getAppVersion,
        _pickExecutable = pickExecutable,
        _settings = initial {
    _sub = watchSettings(const NoParams()).listen((s) {
      _settings = s;
      notify();
    });
  }

  final GetSettings _getSettings;
  final UpdateSettings _updateSettings;
  final PickSaveDirectory _pickSaveDirectory;
  final CheckTools _checkTools;
  final DetectBrowsers _detectBrowsers;
  final GetAppVersion _getAppVersion;
  final PickExecutable _pickExecutable;

  /// Trạng thái kiểm tra của một công cụ theo tên (`yt-dlp`, `ffmpeg`).
  ToolStatus? toolStatus(String name) {
    for (final t in _tools) {
      if (t.name == name) return t;
    }
    return null;
  }

  /// Chọn file chạy; trả về đường dẫn hoặc `null` nếu huỷ.
  Future<String?> pickExecutable() async {
    final r = await _pickExecutable(const NoParams());
    if (r.failureOrNull != null) {
      _error = r.failureOrNull!.message;
      notify();
    }
    return r.valueOrNull;
  }

  String _version = '';
  String get version => _version;

  Future<void> loadVersion() async {
    _version = await _getAppVersion();
    notify();
  }
  late final StreamSubscription<AppSettings> _sub;

  AppSettings _settings;
  AppSettings get settings => _settings;

  String? _error;
  String? get error => _error;

  List<ToolStatus> _tools = const [];
  List<ToolStatus> get tools => _tools;

  bool _checking = false;
  bool get checking => _checking;

  Future<void> load() async {
    final r = await _getSettings(const NoParams());
    r.fold((f) => _error = f.message, (s) => _settings = s);
    notify();
  }

  Future<void> changeSaveDirectory() async {
    final r = await _pickSaveDirectory(const NoParams());
    _error = r.failureOrNull?.message;
    notify();
  }

  Future<void> setEmbedMetadata(bool value) => _save(_settings.copyWith(embedMetadata: value));

  Set<String> _installedBrowsers = const {};

  /// Trình duyệt hiển thị để chọn: có trên máy, cộng "Không dùng" và lựa chọn hiện tại.
  List<MapEntry<String, String>> get browserOptions => AppSettings.supportedBrowsers.entries
      .where((e) =>
          e.key.isEmpty || _installedBrowsers.contains(e.key) || e.key == _settings.cookiesFromBrowser)
      .toList();

  bool isBrowserInstalled(String key) => key.isEmpty || _installedBrowsers.contains(key);

  void detectBrowsers() {
    _installedBrowsers = _detectBrowsers();
    notify();
  }

  Future<void> setCookiesBrowser(String browser) =>
      _save(_settings.copyWith(cookiesFromBrowser: browser));

  Future<void> setDefaultBitrate(int kbps) => _save(_settings.copyWith(defaultBitrateKbps: kbps));

  Future<bool> saveToolPaths({required String ytDlp, required String ffmpeg}) async {
    final ok = await _save(_settings.copyWith(ytDlpPath: ytDlp, ffmpegPath: ffmpeg));
    if (ok) await checkTools();
    return ok;
  }

  Future<void> checkTools() async {
    _checking = true;
    notify();
    final r = await _checkTools(const NoParams());
    _tools = r.valueOrNull ?? const [];
    _checking = false;
    notify();
  }

  Future<bool> _save(AppSettings next) async {
    final r = await _updateSettings(next);
    _error = r.failureOrNull?.message;
    notify();
    return r.isSuccess;
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
