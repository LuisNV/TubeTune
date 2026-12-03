import '../repositories/settings_repository.dart';

class GetAppVersion {
  const GetAppVersion(this._repo);
  final SettingsRepository _repo;

  Future<String> call() => _repo.appVersion();
}
