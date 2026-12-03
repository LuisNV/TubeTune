import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/platform/file_launcher.dart';
import '../core/process/ffmpeg_client.dart';
import '../core/process/process_runner.dart';
import '../core/process/tool_paths.dart';
import '../core/process/yt_dlp_client.dart';
// download
import '../features/download/data/datasources/audio_download_data_source.dart';
import '../features/download/data/repositories/download_repository_impl.dart';
import '../features/download/domain/repositories/download_repository.dart';
import '../features/download/domain/usecases/clear_finished_downloads.dart';
import '../features/download/domain/usecases/enqueue_downloads.dart';
import '../features/download/domain/usecases/manage_download.dart';
import '../features/download/domain/usecases/open_downloaded_file.dart';
import '../features/download/domain/usecases/watch_completed_downloads.dart';
import '../features/download/domain/usecases/watch_download_queue.dart';
import '../features/download/presentation/viewmodels/download_options_view_model.dart';
import '../features/download/presentation/viewmodels/download_queue_view_model.dart';
// history
import '../features/history/data/datasources/history_local_data_source.dart';
import '../features/history/data/repositories/history_repository_impl.dart';
import '../features/history/domain/repositories/history_repository.dart';
import '../features/history/domain/usecases/history_usecases.dart';
import '../features/history/presentation/viewmodels/history_view_model.dart';
// home
import '../features/home/presentation/viewmodels/home_view_model.dart';
// settings
import '../features/settings/data/datasources/app_info_data_source.dart';
import '../features/settings/data/datasources/browser_detection_data_source.dart';
import '../features/settings/data/datasources/directory_picker_data_source.dart';
import '../features/settings/data/datasources/settings_local_data_source.dart';
import '../features/settings/data/datasources/tool_check_data_source.dart';
import '../features/settings/data/repositories/settings_repository_impl.dart';
import '../features/settings/domain/repositories/settings_repository.dart';
import '../features/settings/domain/usecases/check_tools.dart';
import '../features/settings/domain/usecases/detect_browsers.dart';
import '../features/settings/domain/usecases/get_app_version.dart';
import '../features/settings/domain/usecases/pick_executable.dart';
import '../features/settings/domain/usecases/get_settings.dart';
import '../features/settings/domain/usecases/pick_save_directory.dart';
import '../features/settings/domain/usecases/update_settings.dart';
import '../features/settings/domain/usecases/watch_settings.dart';
import '../features/settings/presentation/viewmodels/settings_view_model.dart';
// tools
import '../features/tools/data/datasources/tool_installer_data_source.dart';
import '../features/tools/data/repositories/tools_repository_impl.dart';
import '../features/tools/domain/repositories/tools_repository.dart';
import '../features/tools/domain/usecases/tools_usecases.dart';
import '../features/tools/presentation/viewmodels/tools_view_model.dart';
// trim
import '../features/trim/data/datasources/audio_preview_data_source.dart';
import '../features/trim/data/datasources/trim_audio_data_source.dart';
import '../features/trim/data/repositories/trim_repository_impl.dart';
import '../features/trim/domain/entities/trim_source.dart';
import '../features/trim/domain/repositories/trim_repository.dart';
import '../features/trim/domain/usecases/export_clip.dart';
import '../features/trim/domain/usecases/load_waveform.dart';
import '../features/trim/domain/usecases/open_exported_file.dart';
import '../features/trim/domain/usecases/prepare_trim_audio.dart';
import '../features/trim/domain/usecases/preview_playback.dart';
import '../features/trim/presentation/viewmodels/trim_view_model.dart';
// video_info
import '../features/video_info/data/datasources/video_info_remote_data_source.dart';
import '../features/video_info/data/repositories/video_info_repository_impl.dart';
import '../features/video_info/domain/repositories/video_info_repository.dart';
import '../features/video_info/domain/usecases/fetch_video_info.dart';
import '../features/video_info/presentation/viewmodels/video_info_view_model.dart';

final sl = GetIt.instance;

/// Đăng ký phụ thuộc theo từng feature: data → domain → presentation.
Future<void> configureDependencies() async {
  final prefs = await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(prefs);

  _core();
  _settings();
  _tools();
  _videoInfo();
  _download();
  _trim();
  _history();
  _home();
}

void _core() {
  sl
    ..registerLazySingleton(() => const ProcessRunner())
    ..registerLazySingleton(() => const FileLauncher())
    ..registerLazySingleton(() => YtDlpClient(sl(), sl<ToolPaths>()))
    ..registerLazySingleton(() => FfmpegClient(sl(), sl<ToolPaths>()));
}

void _settings() {
  sl
    ..registerLazySingleton<SettingsLocalDataSource>(() => SettingsLocalDataSourceImpl(sl()))
    ..registerLazySingleton<DirectoryPickerDataSource>(() => const DirectoryPickerDataSourceImpl())
    ..registerLazySingleton<ToolCheckDataSource>(() => ToolCheckDataSourceImpl(sl()))
    ..registerLazySingleton<BrowserDetectionDataSource>(() => const BrowserDetectionDataSourceImpl())
    ..registerLazySingleton<AppInfoDataSource>(() => const AppInfoDataSourceImpl())
    ..registerLazySingleton(() => SettingsRepositoryImpl(sl(), sl(), sl(), sl(), sl()))
    ..registerLazySingleton<SettingsRepository>(() => sl<SettingsRepositoryImpl>())
    // Settings cung cấp đường dẫn công cụ cho core.
    ..registerLazySingleton<ToolPaths>(() => sl<SettingsRepositoryImpl>())
    ..registerLazySingleton(() => GetSettings(sl()))
    ..registerLazySingleton(() => WatchSettings(sl()))
    ..registerLazySingleton(() => UpdateSettings(sl()))
    ..registerLazySingleton(() => PickSaveDirectory(sl()))
    ..registerLazySingleton(() => CheckTools(sl()))
    ..registerLazySingleton(() => DetectBrowsers(sl()))
    ..registerLazySingleton(() => GetAppVersion(sl()))
    ..registerLazySingleton(() => PickExecutable(sl()))
    ..registerLazySingleton(
      () => SettingsViewModel(
        getSettings: sl(),
        watchSettings: sl(),
        updateSettings: sl(),
        pickSaveDirectory: sl(),
        checkTools: sl(),
        detectBrowsers: sl(),
        getAppVersion: sl(),
        pickExecutable: sl(),
        initial: sl<SettingsRepository>().current,
      ),
    );
}

void _tools() {
  sl
    ..registerLazySingleton<ToolInstallerDataSource>(() => ToolInstallerDataSourceImpl(sl()))
    ..registerLazySingleton<ToolsRepository>(() => ToolsRepositoryImpl(sl(), sl(), sl()))
    ..registerLazySingleton(() => GetMissingTools(sl()))
    ..registerLazySingleton(() => InstallTools(sl()))
    ..registerLazySingleton(() => ToolsViewModel(getMissing: sl(), install: sl()));
}

void _videoInfo() {
  sl
    ..registerLazySingleton<VideoInfoRemoteDataSource>(() => VideoInfoRemoteDataSourceImpl(sl()))
    ..registerLazySingleton<VideoInfoRepository>(() => VideoInfoRepositoryImpl(sl()))
    ..registerLazySingleton(() => FetchVideoInfo(sl()))
    ..registerFactory(() => VideoInfoViewModel(sl()));
}

void _download() {
  sl
    ..registerLazySingleton<AudioDownloadDataSource>(() => AudioDownloadDataSourceImpl(sl(), sl()))
    ..registerLazySingleton<DownloadRepository>(() => DownloadRepositoryImpl(sl(), sl()))
    ..registerLazySingleton(() => EnqueueDownloads(sl()))
    ..registerLazySingleton(() => WatchDownloadQueue(sl()))
    ..registerLazySingleton(() => WatchCompletedDownloads(sl()))
    ..registerLazySingleton(() => ManageDownload(sl()))
    ..registerLazySingleton(() => ClearFinishedDownloads(sl()))
    ..registerLazySingleton(() => OpenDownloadedFile(sl()))
    ..registerLazySingleton(() => RevealDownloadedFile(sl()))
    ..registerFactory(() => DownloadOptionsViewModel())
    ..registerLazySingleton(
      () => DownloadQueueViewModel(
        watchQueue: sl(),
        manageDownload: sl(),
        clearFinished: sl(),
        openFile: sl(),
        revealFile: sl(),
      ),
    );
}

void _trim() {
  sl
    ..registerLazySingleton<TrimAudioDataSource>(() => TrimAudioDataSourceImpl(sl(), sl()))
    ..registerLazySingleton<TrimRepository>(() => TrimRepositoryImpl(sl(), sl()))
    // Mỗi màn hình Cắt đoạn có trình phát riêng.
    ..registerFactory<AudioPreviewRepository>(() => AudioPreviewDataSource())
    ..registerLazySingleton(() => PrepareTrimAudio(sl()))
    ..registerLazySingleton(() => LoadWaveform(sl()))
    ..registerLazySingleton(() => ExportClip(sl()))
    ..registerLazySingleton(() => OpenExportedFile(sl()))
    ..registerFactory(() => PreviewPlayback(sl()))
    ..registerFactoryParam<TrimViewModel, TrimSource, void>(
      (source, _) => TrimViewModel(
        source: source,
        prepare: sl(),
        loadWaveform: sl(),
        exportClip: sl(),
        playback: sl(),
        openFile: sl(),
        // Cầu nối sang feature settings, chỉ ở composition root.
        pickDirectory: (initial) async =>
            (await sl<SettingsRepository>().pickDirectory(initial: initial)).valueOrNull,
      ),
    );
}

void _history() {
  sl
    ..registerLazySingleton<HistoryLocalDataSource>(() => HistoryLocalDataSourceImpl(sl()))
    ..registerLazySingleton<HistoryRepository>(() => HistoryRepositoryImpl(sl(), sl()))
    ..registerLazySingleton(() => GetHistory(sl()))
    ..registerLazySingleton(() => WatchHistory(sl()))
    ..registerLazySingleton(() => AddHistoryEntry(sl()))
    ..registerLazySingleton(() => RemoveHistoryEntry(sl()))
    ..registerLazySingleton(() => ClearHistory(sl()))
    ..registerLazySingleton(() => CheckHistoryFileExists(sl()))
    ..registerFactory(
      () => HistoryViewModel(
        getHistory: sl(),
        watchHistory: sl(),
        removeEntry: sl(),
        clearHistory: sl(),
        openFile: OpenHistoryFile(sl()),
        revealFile: OpenHistoryFile(sl(), reveal: true),
        fileExists: sl(),
      ),
    );
}

void _home() {
  sl.registerFactoryParam<HomeViewModel, VideoInfoViewModel, DownloadOptionsViewModel>(
    (video, options) => HomeViewModel(
      video: video,
      options: options,
      enqueue: sl(),
      settings: () => sl<SettingsRepository>().current,
    ),
  );
}
