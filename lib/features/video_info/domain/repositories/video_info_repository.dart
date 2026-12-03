import '../../../../core/utils/result.dart';
import '../entities/video_info.dart';

abstract interface class VideoInfoRepository {
  Future<Result<VideoInfo>> fetch(String url);
}
