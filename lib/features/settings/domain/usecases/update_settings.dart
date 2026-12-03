import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/app_settings.dart';
import '../repositories/settings_repository.dart';

class UpdateSettings implements UseCase<AppSettings, AppSettings> {
  const UpdateSettings(this._repo);
  final SettingsRepository _repo;

  static const allowedBitrates = {128, 192, 256, 320};

  @override
  Future<Result<AppSettings>> call(AppSettings params) async {
    if (params.saveDirectory.trim().isEmpty) {
      return const Error(ValidationFailure('Thư mục lưu không được để trống'));
    }
    if (!allowedBitrates.contains(params.defaultBitrateKbps)) {
      return const Error(ValidationFailure('Bitrate không hợp lệ'));
    }
    if (!AppSettings.supportedBrowsers.containsKey(params.cookiesFromBrowser)) {
      return const Error(ValidationFailure('Trình duyệt không được hỗ trợ'));
    }
    return _repo.save(
      params.copyWith(
        ytDlpPath: params.ytDlpPath.trim().isEmpty ? 'yt-dlp' : params.ytDlpPath.trim(),
        ffmpegPath: params.ffmpegPath.trim().isEmpty ? 'ffmpeg' : params.ffmpegPath.trim(),
      ),
    );
  }
}
