import '../../../../core/usecase/usecase.dart';
import '../entities/app_settings.dart';
import '../repositories/settings_repository.dart';

class WatchSettings implements StreamUseCase<AppSettings, NoParams> {
  const WatchSettings(this._repo);
  final SettingsRepository _repo;

  @override
  Stream<AppSettings> call(NoParams params) => _repo.watch();
}
