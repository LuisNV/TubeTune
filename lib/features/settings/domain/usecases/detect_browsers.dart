import '../repositories/settings_repository.dart';

/// Trả về các trình duyệt có thể đọc cookies trên máy này.
class DetectBrowsers {
  const DetectBrowsers(this._repo);
  final SettingsRepository _repo;

  Set<String> call() => _repo.installedBrowsers();
}
