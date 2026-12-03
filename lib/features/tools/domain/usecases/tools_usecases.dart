import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/managed_tool.dart';
import '../repositories/tools_repository.dart';

class GetMissingTools implements UseCase<Set<ManagedTool>, NoParams> {
  const GetMissingTools(this._repo);
  final ToolsRepository _repo;

  @override
  Future<Result<Set<ManagedTool>>> call(NoParams params) async => Success(await _repo.missingTools());
}

class InstallToolsParams {
  const InstallToolsParams(this.tools, {required this.onProgress});
  final Set<ManagedTool> tools;
  final void Function(ToolInstallProgress progress) onProgress;
}

class InstallTools implements UseCase<Unit, InstallToolsParams> {
  const InstallTools(this._repo);
  final ToolsRepository _repo;

  @override
  Future<Result<Unit>> call(InstallToolsParams params) {
    if (params.tools.isEmpty) return Future.value(const Success(unit));
    return _repo.install(params.tools, onProgress: params.onProgress);
  }
}
