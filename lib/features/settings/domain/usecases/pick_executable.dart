import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/settings_repository.dart';

/// Chọn file chạy của công cụ ngoài (yt-dlp, ffmpeg).
class PickExecutable implements UseCase<String?, NoParams> {
  const PickExecutable(this._repo);
  final SettingsRepository _repo;

  @override
  Future<Result<String?>> call(NoParams params) => _repo.pickExecutable();
}
