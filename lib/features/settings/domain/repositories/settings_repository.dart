import '../../../../core/utils/result.dart';
import '../entities/app_settings.dart';
import '../entities/tool_status.dart';

abstract interface class SettingsRepository {
  Future<Result<AppSettings>> load();
  Stream<AppSettings> watch();
  AppSettings get current;
  Future<Result<AppSettings>> save(AppSettings settings);

  /// Mở hộp thoại chọn thư mục; `null` nếu người dùng huỷ.
  Future<Result<String?>> pickDirectory({String? initial});

  /// Mở hộp thoại chọn file chạy; `null` nếu huỷ.
  Future<Result<String?>> pickExecutable();

  Future<List<ToolStatus>> checkTools();

  /// Các trình duyệt có dữ liệu trên máy (khoá trong [AppSettings.supportedBrowsers]).
  Set<String> installedBrowsers();

  /// Phiên bản ứng dụng, vd. `1.0.1 (2)`.
  Future<String> appVersion();
}
