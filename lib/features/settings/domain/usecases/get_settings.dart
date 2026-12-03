import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/app_settings.dart';
import '../repositories/settings_repository.dart';

class GetSettings implements UseCase<AppSettings, NoParams> {
  const GetSettings(this._repo);
  final SettingsRepository _repo;

  @override
  Future<Result<AppSettings>> call(NoParams params) => _repo.load();
}
