import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/process/process_runner.dart';
import '../../../../core/process/tool_paths.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/managed_tool.dart';
import '../../domain/repositories/tools_repository.dart';
import '../datasources/tool_installer_data_source.dart';

class ToolsRepositoryImpl implements ToolsRepository {
  const ToolsRepositoryImpl(this._installer, this._runner, this._paths);

  final ToolInstallerDataSource _installer;
  final ProcessRunner _runner;
  final ToolPaths _paths;

  @override
  Future<Set<ManagedTool>> missingTools() async {
    final missing = <ManagedTool>{};
    if (!await _works(_paths.ytDlp, ['--version'])) missing.add(ManagedTool.ytDlp);
    if (!await _works(_paths.ffmpeg, ['-version'])) missing.add(ManagedTool.ffmpeg);
    return missing;
  }

  Future<bool> _works(String executable, List<String> args) async {
    try {
      return (await _runner.run(executable, args)).exitCode == 0;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Result<Unit>> install(
    Set<ManagedTool> tools, {
    required void Function(ToolInstallProgress progress) onProgress,
  }) async {
    try {
      for (final tool in ManagedTool.values.where(tools.contains)) {
        await _installer.install(tool, onProgress);
      }
      return const Success(unit);
    } on ProcessException catch (e) {
      return Error(ProcessFailure(e.message));
    } catch (e) {
      return Error(UnexpectedFailure(e.toString()));
    }
  }
}
