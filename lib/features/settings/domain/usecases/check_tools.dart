import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/tool_status.dart';
import '../repositories/settings_repository.dart';

class CheckTools implements UseCase<List<ToolStatus>, NoParams> {
  const CheckTools(this._repo);
  final SettingsRepository _repo;

  @override
  Future<Result<List<ToolStatus>>> call(NoParams params) async =>
      Success(await _repo.checkTools());
}
