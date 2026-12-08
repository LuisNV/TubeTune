part of 'video_info_cubit.dart';

enum VideoInfoStatus { idle, loading, loaded, error }

/// Trạng thái ô nhập link + thẻ "Xem trước".
class VideoInfoState {
  const VideoInfoState({this.status = VideoInfoStatus.idle, this.info, this.error, this.url = ''});

  final VideoInfoStatus status;
  final VideoInfo? info;
  final String? error;
  final String url;

  bool get loading => status == VideoInfoStatus.loading;
}
