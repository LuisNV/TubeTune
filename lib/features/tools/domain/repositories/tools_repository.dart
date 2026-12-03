import '../../../../core/utils/result.dart';
import '../entities/managed_tool.dart';

abstract interface class ToolsRepository {
  /// Công cụ chưa chạy được (không có trong máy lẫn trong thư mục của app).
  Future<Set<ManagedTool>> missingTools();

  /// Tải bản mới nhất của [tools] về thư mục của app.
  Future<Result<Unit>> install(
    Set<ManagedTool> tools, {
    required void Function(ToolInstallProgress progress) onProgress,
  });
}
