import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/process/yt_dlp_client.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/video_info.dart';
import '../../domain/repositories/video_info_repository.dart';
import '../datasources/video_info_remote_data_source.dart';

class VideoInfoRepositoryImpl implements VideoInfoRepository {
  VideoInfoRepositoryImpl(this._remote);
  final VideoInfoRemoteDataSource _remote;

  final _cache = <String, VideoInfo>{};

  @override
  Future<Result<VideoInfo>> fetch(String url) async {
    final cached = _cache[url];
    if (cached != null) return Success(cached);
    try {
      final info = await _remote.fetch(url);
      _cache[url] = info;
      return Success(info);
    } on ToolNotFoundException catch (e) {
      return Error(ToolNotFoundFailure(e.toString()));
    } on ProcessException catch (e) {
      return Error(ProcessFailure(
          YtDlpClient.isBotCheck(e.message) ? YtDlpClient.botCheckHint : e.message));
    } catch (e) {
      return Error(UnexpectedFailure('Không đọc được thông tin video: $e'));
    }
  }
}
