part of 'video_info_bloc.dart';

sealed class VideoInfoEvent {
  const VideoInfoEvent();
}

/// Người dùng sửa link (chưa tải gì).
final class VideoUrlChanged extends VideoInfoEvent {
  const VideoUrlChanged(this.url);
  final String url;
}

/// Lấy thông tin video cho [url] (hoặc link hiện tại nếu `null`).
final class VideoInfoRequested extends VideoInfoEvent {
  const VideoInfoRequested([this.url]);
  final String? url;
}

final class VideoInfoCleared extends VideoInfoEvent {
  const VideoInfoCleared();
}
