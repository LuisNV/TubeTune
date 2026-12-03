import 'dart:async';
import 'dart:io';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/process/tool_paths.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/tool_status.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/app_info_data_source.dart';
import '../datasources/browser_detection_data_source.dart';
import '../datasources/directory_picker_data_source.dart';
import '../datasources/settings_local_data_source.dart';
import '../datasources/tool_check_data_source.dart';
import '../models/app_settings_model.dart';

/// Repository cài đặt. Đồng thời cung cấp [ToolPaths] cho core,
/// nên các client yt-dlp/ffmpeg luôn dùng đường dẫn mới nhất.
class SettingsRepositoryImpl implements SettingsRepository, ToolPaths {
  SettingsRepositoryImpl(this._local, this._picker, this._toolCheck, this._browsers, this._appInfo);

  final SettingsLocalDataSource _local;
  final DirectoryPickerDataSource _picker;
  final ToolCheckDataSource _toolCheck;
  final BrowserDetectionDataSource _browsers;
  final AppInfoDataSource _appInfo;

  final _controller = StreamController<AppSettings>.broadcast();
  AppSettings _current =
      AppSettings(saveDirectory: SettingsLocalDataSourceImpl.defaultSaveDirectory());

  @override
  AppSettings get current => _current;

  @override
  String get ytDlp => _current.ytDlpPath;

  @override
  String get ffmpeg => _current.ffmpegPath;

  @override
  String get cookiesFromBrowser => _current.cookiesFromBrowser;

  @override
  Future<Result<AppSettings>> load() async {
    try {
      _current = (await _local.read()).entity;
      _controller.add(_current);
      return Success(_current);
    } catch (e) {
      return Error(StorageFailure(e.toString()));
    }
  }

  @override
  Stream<AppSettings> watch() => _controller.stream;

  @override
  Future<Result<AppSettings>> save(AppSettings settings) async {
    try {
      await _local.write(AppSettingsModel(settings));
      _current = settings;
      _controller.add(settings);
      return Success(settings);
    } on StorageException catch (e) {
      return Error(StorageFailure(e.message));
    }
  }

  @override
  Future<Result<String?>> pickDirectory({String? initial}) async {
    try {
      final exists = initial != null && Directory(initial).existsSync();
      return Success(await _picker.pick(initial: exists ? initial : null));
    } catch (e) {
      return Error(UnexpectedFailure('Không mở được hộp thoại chọn thư mục: $e'));
    }
  }

  @override
  Future<Result<String?>> pickExecutable() async {
    try {
      const candidates = ['/opt/homebrew/bin', '/usr/local/bin'];
      final start = candidates.firstWhere((d) => Directory(d).existsSync(), orElse: () => '');
      return Success(await _picker.pickFile(initialDirectory: start.isEmpty ? null : start));
    } catch (e) {
      return Error(UnexpectedFailure('Không mở được hộp thoại chọn file: $e'));
    }
  }

  @override
  Future<List<ToolStatus>> checkTools() => Future.wait([
        _toolCheck.check('yt-dlp', _current.ytDlpPath, ['--version']),
        _toolCheck.check('ffmpeg', _current.ffmpegPath, ['-version']),
      ]);

  @override
  Future<String> appVersion() async {
    try {
      return await _appInfo.version();
    } catch (_) {
      return '';
    }
  }

  @override
  Set<String> installedBrowsers() {
    try {
      return _browsers.detect();
    } catch (_) {
      return const {};
    }
  }
}
