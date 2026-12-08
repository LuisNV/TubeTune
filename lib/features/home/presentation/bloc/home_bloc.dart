import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/ui_message.dart';
import '../../../download/domain/entities/audio_quality.dart';
import '../../../download/domain/entities/clip_range.dart';
import '../../../download/domain/entities/download_request.dart';
import '../../../download/domain/usecases/enqueue_downloads.dart';
import '../../../download/presentation/cubit/download_options_cubit.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../../trim/domain/entities/export_format.dart';
import '../../../trim/domain/entities/export_request.dart';
import '../../../trim/domain/entities/trim_source.dart';
import '../../../video_info/domain/entities/video_info.dart';
import '../../../video_info/domain/usecases/fetch_video_info.dart';
import '../../../video_info/presentation/bloc/video_info_bloc.dart';

part 'home_event.dart';
part 'home_state.dart';

/// Điều phối màn hình chính: ghép feature video_info, download, trim và settings.
/// Đây là nơi duy nhất ánh xạ entity giữa các feature.
///
/// Dùng Bloc vì cần kiểm soát thứ tự event:
/// - [HomeUrlChanged] với `restartable()`: gõ tiếp sẽ huỷ lần chờ 600ms trước (debounce).
/// - [HomeSubmitted], [HomeTrimRequested] với `droppable()`: bấm nhiều lần khi đang xử lý bị bỏ qua.
class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc({
    required this.video,
    required this.options,
    required EnqueueDownloads enqueue,
    required AppSettings Function() settings,
  }) : _enqueue = enqueue,
       _settings = settings,
       super(const HomeState()) {
    // Nhận cả HomeUrlPasted (lớp con).
    on<HomeUrlChanged>(_onUrlChanged, transformer: restartable());
    on<HomeSubmitted>(_onSubmitted, transformer: droppable());
    on<HomeTrimRequested>(_onTrimRequested, transformer: droppable());
    on<HomeTrimFinished>(_onTrimFinished);

    _videoSub = video.stream.listen(_syncFileName);
    final s = _settings();
    options.applyDefaults(bitrateKbps: s.defaultBitrateKbps, embedMetadata: s.embedMetadata);
  }

  static const debounce = Duration(milliseconds: 600);

  final VideoInfoBloc video;
  final DownloadOptionsCubit options;
  final EnqueueDownloads _enqueue;
  final AppSettings Function() _settings;
  late final StreamSubscription<VideoInfoState> _videoSub;
  VideoInfo? _lastInfo;

  /// Có thông tin video mới thì điền tên file mặc định.
  void _syncFileName(VideoInfoState s) {
    final info = s.info;
    if (info != null && !identical(info, _lastInfo)) {
      _lastInfo = info;
      options.resetFileName(info.title);
    }
  }

  Future<void> _onUrlChanged(HomeUrlChanged e, Emitter<HomeState> emit) async {
    video.add(VideoUrlChanged(e.url));
    if (!e.immediate) {
      if (!FetchVideoInfo.isYoutubeUrl(e.url)) return;
      await Future<void>.delayed(debounce);
      // Đã có lần gõ mới hơn (restartable huỷ lần này) thì thôi.
      if (emit.isDone) return;
    }
    video.add(VideoInfoRequested(e.url));
  }

  /// "Tải MP3/MP4": thêm video (hoặc mọi video trong playlist) vào hàng đợi.
  Future<void> _onSubmitted(HomeSubmitted e, Emitter<HomeState> emit) async {
    emit(state.copyWith(submitting: true));
    try {
      final info = await video.ensureLoaded();
      if (info == null) return;
      final s = _settings();
      final o = options.state;
      final items = info.isPlaylist ? info.entries : [info];
      final r = await _enqueue([
        for (final v in items)
          DownloadRequest(
            url: v.url,
            title: v.title,
            artist: v.channel,
            fileName: info.isPlaylist || o.fileName.trim().isEmpty ? v.title : o.fileName,
            outputDirectory: s.saveDirectory,
            bitrateKbps: o.quality.kbps,
            format: o.format,
            videoHeight: o.videoQuality.maxHeight,
            embedMetadata: o.embedMetadata,
          ),
      ]);
      emit(
        state.copyWith(
          message: UiMessage(
            r.fold(
              (f) => f.message,
              (ids) => ids.length == 1 ? 'Đã thêm vào hàng đợi' : 'Đã thêm ${ids.length} bài vào hàng đợi',
            ),
          ),
        ),
      );
    } finally {
      if (!emit.isDone) emit(state.copyWith(submitting: false));
    }
  }

  /// Chuẩn bị tham số rồi yêu cầu màn hình mở trang Cắt đoạn.
  Future<void> _onTrimRequested(HomeTrimRequested e, Emitter<HomeState> emit) async {
    final info = await video.ensureLoaded();
    if (info == null || emit.isDone) return;
    if (info.isPlaylist) {
      emit(state.copyWith(message: UiMessage('Cắt đoạn chỉ áp dụng cho một video, không phải playlist')));
      return;
    }
    final o = options.state;
    final source = TrimSource(
      url: info.url,
      title: info.title,
      channel: info.channel,
      suggestedFileName: o.fileName.trim().isEmpty ? info.title : o.fileName,
      saveDirectory: _settings().saveDirectory,
      durationSeconds: info.durationSeconds,
      bitrateKbps: o.quality.kbps,
      preferVideo: o.isVideo,
      videoHeight: o.videoQuality.maxHeight,
    );
    emit(state.copyWith(trimNavigation: TrimNavigation(source)));
  }

  /// Nhận kết quả "Thêm vào hàng đợi" từ màn hình Cắt đoạn.
  Future<void> _onTrimFinished(HomeTrimFinished e, Emitter<HomeState> emit) async {
    final outcome = e.outcome;
    final r = await _enqueue([
      DownloadRequest(
        url: e.source.url,
        title: e.source.title,
        artist: e.source.channel,
        fileName: outcome.fileName,
        outputDirectory: outcome.outputDirectory,
        bitrateKbps: outcome.bitrateKbps,
        // Nhạc chuông đi qua hàng đợi được lưu dạng M4A.
        format: switch (outcome.format) {
          ExportFormat.mp3 => MediaFormat.mp3,
          ExportFormat.mp4 => MediaFormat.mp4,
          ExportFormat.m4a || ExportFormat.ringtone => MediaFormat.m4a,
        },
        videoHeight: outcome.videoHeight,
        embedMetadata: options.state.embedMetadata,
        clip: ClipRange(
          startSeconds: outcome.selection.start,
          endSeconds: outcome.selection.end,
          fadeIn: outcome.selection.fadeIn,
          fadeOut: outcome.selection.fadeOut,
        ),
      ),
    ]);
    emit(
      state.copyWith(message: UiMessage(r.fold((f) => f.message, (_) => 'Đã thêm đoạn cắt vào hàng đợi'))),
    );
  }

  @override
  Future<void> close() {
    _videoSub.cancel();
    return super.close();
  }
}
