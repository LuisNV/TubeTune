import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/video_info.dart';
import '../../domain/usecases/fetch_video_info.dart';

part 'video_info_event.dart';
part 'video_info_state.dart';

/// Ô nhập link + thẻ "Xem trước".
///
/// Dùng Bloc vì có tác vụ bất đồng bộ chồng nhau: [VideoInfoRequested] chạy với
/// `restartable()`, link mới sẽ huỷ yêu cầu cũ đang chờ, không hiện nhầm kết quả cũ.
class VideoInfoBloc extends Bloc<VideoInfoEvent, VideoInfoState> {
  VideoInfoBloc(this._fetch) : super(const VideoInfoState()) {
    on<VideoUrlChanged>(_onUrlChanged);
    on<VideoInfoRequested>(_onRequested, transformer: restartable());
    on<VideoInfoCleared>(_onCleared);
  }

  final FetchVideoInfo _fetch;

  /// Link của kết quả đang hiển thị.
  String? _loadedFor;

  /// Tăng khi phần xem trước bị bỏ (đổi link, xoá), để yêu cầu đang chạy không ghi đè.
  int _generation = 0;

  void _onUrlChanged(VideoUrlChanged e, Emitter<VideoInfoState> emit) {
    if (state.status != VideoInfoStatus.idle && e.url.trim() != _loadedFor) {
      // Link khác link đang hiển thị: xoá phần xem trước.
      _generation++;
      emit(VideoInfoState(url: e.url));
    } else {
      emit(VideoInfoState(status: state.status, info: state.info, error: state.error, url: e.url));
    }
  }

  Future<void> _onRequested(VideoInfoRequested e, Emitter<VideoInfoState> emit) async {
    final target = e.url ?? state.url;
    final generation = _generation;
    emit(VideoInfoState(status: VideoInfoStatus.loading, info: state.info, url: target));

    final r = await _fetch(target);
    // Bị huỷ bởi yêu cầu mới (restartable) hoặc link đã đổi trong lúc chờ.
    if (emit.isDone || generation != _generation) return;
    _loadedFor = target.trim();
    emit(
      r.fold(
        (f) => VideoInfoState(status: VideoInfoStatus.error, error: f.message, url: target),
        (v) => VideoInfoState(status: VideoInfoStatus.loaded, info: v, url: target),
      ),
    );
  }

  void _onCleared(VideoInfoCleared e, Emitter<VideoInfoState> emit) {
    _generation++;
    _loadedFor = null;
    emit(const VideoInfoState());
  }

  /// Thông tin video đã có, hoặc gửi [VideoInfoRequested] rồi chờ kết quả.
  /// Dùng cho bloc khác cần thông tin video để làm tiếp (vd. Home khi bấm Tải).
  Future<VideoInfo?> ensureLoaded() async {
    if (state.status == VideoInfoStatus.loaded && state.info != null) return state.info;
    // Kết thúc khi hết "loading": có kết quả, lỗi, hoặc bị bỏ vì đổi link (idle).
    final result = stream.skip(1).firstWhere((s) => s.status != VideoInfoStatus.loading);
    add(const VideoInfoRequested());
    try {
      final s = await result;
      return s.status == VideoInfoStatus.loaded ? s.info : null;
    } on StateError {
      return null; // bloc đã đóng
    }
  }
}
