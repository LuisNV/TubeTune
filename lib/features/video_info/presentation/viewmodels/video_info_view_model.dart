import '../../../../core/presentation/base_view_model.dart';
import '../../domain/entities/video_info.dart';
import '../../domain/usecases/fetch_video_info.dart';

enum VideoInfoStatus { idle, loading, loaded, error }

/// Trạng thái ô nhập link + thẻ "Xem trước".
class VideoInfoViewModel extends BaseViewModel {
  VideoInfoViewModel(this._fetch);
  final FetchVideoInfo _fetch;

  VideoInfoStatus _status = VideoInfoStatus.idle;
  VideoInfoStatus get status => _status;

  VideoInfo? _info;
  VideoInfo? get info => _info;

  String? _error;
  String? get error => _error;

  String _url = '';
  String get url => _url;

  int _requestId = 0;
  String? _loadedFor;

  /// Cập nhật link; xoá phần xem trước nếu link đã khác link đang hiển thị.
  void setUrl(String value) {
    _url = value;
    if (_status != VideoInfoStatus.idle && value.trim() != _loadedFor) {
      _requestId++;
      _status = VideoInfoStatus.idle;
      _info = null;
      _error = null;
      notify();
    }
  }

  /// Lấy thông tin video cho [url] (hoặc link hiện tại).
  Future<VideoInfo?> load([String? url]) async {
    if (url != null) _url = url;
    final id = ++_requestId;
    _status = VideoInfoStatus.loading;
    _error = null;
    notify();

    final r = await _fetch(_url);
    if (id != _requestId) return null; // đã có yêu cầu mới hơn
    return r.fold(
      (f) {
        _loadedFor = _url.trim();
        _status = VideoInfoStatus.error;
        _error = f.message;
        _info = null;
        notify();
        return null;
      },
      (v) {
        _loadedFor = _url.trim();
        _status = VideoInfoStatus.loaded;
        _info = v;
        notify();
        return v;
      },
    );
  }

  void clear() {
    _requestId++;
    _status = VideoInfoStatus.idle;
    _info = null;
    _error = null;
    _url = '';
    _loadedFor = null;
    notify();
  }
}
