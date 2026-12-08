import 'dart:async';

import '../../../../core/presentation/safe_cubit.dart';
import '../../../../core/presentation/ui_message.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/tool_status.dart';
import '../../domain/usecases/check_tools.dart';
import '../../domain/usecases/detect_browsers.dart';
import '../../domain/usecases/get_app_version.dart';
import '../../domain/usecases/get_settings.dart';
import '../../domain/usecases/pick_executable.dart';
import '../../domain/usecases/pick_save_directory.dart';
import '../../domain/usecases/update_settings.dart';
import '../../domain/usecases/watch_settings.dart';

part 'settings_state.dart';

class SettingsCubit extends SafeCubit<SettingsState> {
  SettingsCubit({
    required GetSettings getSettings,
    required WatchSettings watchSettings,
    required UpdateSettings updateSettings,
    required PickSaveDirectory pickSaveDirectory,
    required CheckTools checkTools,
    required DetectBrowsers detectBrowsers,
    required GetAppVersion getAppVersion,
    required PickExecutable pickExecutable,
    required AppSettings initial,
  }) : _getSettings = getSettings,
       _updateSettings = updateSettings,
       _pickSaveDirectory = pickSaveDirectory,
       _checkTools = checkTools,
       _detectBrowsers = detectBrowsers,
       _getAppVersion = getAppVersion,
       _pickExecutable = pickExecutable,
       super(SettingsState(settings: initial)) {
    _sub = watchSettings(const NoParams()).listen((s) => safeEmit(state.copyWith(settings: s)));
  }

  final GetSettings _getSettings;
  final UpdateSettings _updateSettings;
  final PickSaveDirectory _pickSaveDirectory;
  final CheckTools _checkTools;
  final DetectBrowsers _detectBrowsers;
  final GetAppVersion _getAppVersion;
  final PickExecutable _pickExecutable;
  late final StreamSubscription<AppSettings> _sub;

  Future<void> load() async {
    final r = await _getSettings(const NoParams());
    safeEmit(r.fold((f) => state.copyWith(error: f.message), (s) => state.copyWith(settings: s)));
  }

  Future<void> loadVersion() async {
    // Chờ xong rồi mới đọc `state`, để không ghi đè thay đổi xảy ra trong lúc chờ.
    final version = await _getAppVersion();
    safeEmit(state.copyWith(version: version));
  }

  void detectBrowsers() => safeEmit(state.copyWith(installedBrowsers: _detectBrowsers()));

  /// Chọn file chạy; trả về đường dẫn hoặc `null` nếu huỷ.
  Future<String?> pickExecutable() async {
    final r = await _pickExecutable(const NoParams());
    if (r.failureOrNull != null) safeEmit(state.copyWith(error: r.failureOrNull!.message));
    return r.valueOrNull;
  }

  Future<void> changeSaveDirectory() async {
    final r = await _pickSaveDirectory(const NoParams());
    safeEmit(state.copyWith(error: r.failureOrNull?.message));
  }

  Future<void> setEmbedMetadata(bool value) => _save(state.settings.copyWith(embedMetadata: value));
  Future<void> setCookiesBrowser(String browser) =>
      _save(state.settings.copyWith(cookiesFromBrowser: browser));
  Future<void> setDefaultBitrate(int kbps) => _save(state.settings.copyWith(defaultBitrateKbps: kbps));

  Future<bool> saveToolPaths({required String ytDlp, required String ffmpeg}) async {
    final ok = await _save(state.settings.copyWith(ytDlpPath: ytDlp, ffmpegPath: ffmpeg));
    if (ok) await checkTools();
    return ok;
  }

  Future<void> checkTools() async {
    safeEmit(state.copyWith(checking: true));
    final r = await _checkTools(const NoParams());
    safeEmit(state.copyWith(tools: r.valueOrNull ?? const [], checking: false));
  }

  Future<bool> _save(AppSettings next) async {
    final r = await _updateSettings(next);
    safeEmit(state.copyWith(error: r.failureOrNull?.message));
    return r.isSuccess;
  }

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
