import '../../../../core/process/yt_dlp_client.dart';
import '../../domain/entities/video_info.dart';
import '../models/video_info_model.dart';

abstract interface class VideoInfoRemoteDataSource {
  Future<VideoInfo> fetch(String url);
}

class VideoInfoRemoteDataSourceImpl implements VideoInfoRemoteDataSource {
  const VideoInfoRemoteDataSourceImpl(this._ytDlp);
  final YtDlpClient _ytDlp;

  @override
  Future<VideoInfo> fetch(String url) async =>
      VideoInfoModel.fromJson(await _ytDlp.fetchJson(url));
}
