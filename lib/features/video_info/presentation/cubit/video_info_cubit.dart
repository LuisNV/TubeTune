import '../../../../core/presentation/safe_cubit.dart';
import '../../domain/entities/video_info.dart';
import '../../domain/usecases/fetch_video_info.dart';

part 'video_info_state.dart';

class VideoInfoCubit extends SafeCubit<VideoInfoState> {
  VideoInfoCubit(this._fetch) : super(const VideoInfoState());
  final FetchVideoInfo _fetch;

  int _requestId = 0;
  String? _loadedFor;

  /// Cập nhật link; xoá phần xem trước nếu link đã khác link đang hiển thị.
  void setUrl(String value) {
    if (state.status != VideoInfoStatus.idle && value.trim() != _loadedFor) {
      _requestId++;
      safeEmit(VideoInfoState(url: value));
    } else {
      safeEmit(VideoInfoState(status: state.status, info: state.info, error: state.error, url: value));
    }
  }

  /// Lấy thông tin video cho [url] (hoặc link hiện tại).
  Future<VideoInfo?> load([String? url]) async {
    final target = url ?? state.url;
    final id = ++_requestId;
    safeEmit(VideoInfoState(status: VideoInfoStatus.loading, info: state.info, url: target));

    final r = await _fetch(target);
    if (id != _requestId) return null; // đã có yêu cầu mới hơn
    _loadedFor = target.trim();
    return r.fold(
      (f) {
        safeEmit(VideoInfoState(status: VideoInfoStatus.error, error: f.message, url: target));
        return null;
      },
      (v) {
        safeEmit(VideoInfoState(status: VideoInfoStatus.loaded, info: v, url: target));
        return v;
      },
    );
  }

  void clear() {
    _requestId++;
    _loadedFor = null;
    safeEmit(const VideoInfoState());
  }
}
