import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/video_info.dart';
import '../repositories/video_info_repository.dart';

/// Kiểm tra link YouTube hợp lệ rồi lấy thông tin video/playlist.
class FetchVideoInfo implements UseCase<VideoInfo, String> {
  const FetchVideoInfo(this._repo);
  final VideoInfoRepository _repo;

  static final _youtube = RegExp(
    r'^(https?://)?((www|m|music)\.)?(youtube\.com|youtu\.be)/',
    caseSensitive: false,
  );

  static bool isYoutubeUrl(String url) => _youtube.hasMatch(url.trim());

  @override
  Future<Result<VideoInfo>> call(String url) async {
    final u = url.trim();
    if (u.isEmpty) return const Error(ValidationFailure('Hãy dán link video hoặc playlist'));
    if (!isYoutubeUrl(u)) {
      return const Error(ValidationFailure('Link không phải YouTube (youtube.com hoặc youtu.be)'));
    }
    return _repo.fetch(u.startsWith('http') ? u : 'https://$u');
  }
}
