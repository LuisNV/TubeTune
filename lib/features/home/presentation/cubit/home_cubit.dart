import 'dart:async';

import '../../../../core/presentation/safe_cubit.dart';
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
import '../../../video_info/presentation/cubit/video_info_cubit.dart';

part 'home_state.dart';

/// Điều phối màn hình chính: ghép feature video_info, download, trim và settings.
/// Đây là nơi duy nhất ánh xạ entity giữa các feature.
class HomeCubit extends SafeCubit<HomeState> {
  HomeCubit({
    required this.video,
    required this.options,
    required EnqueueDownloads enqueue,
    required AppSettings Function() settings,
  }) : _enqueue = enqueue,
       _settings = settings,
       super(const HomeState()) {
    _videoSub = video.stream.listen(_onVideoChanged);
    final s = _settings();
    options.applyDefaults(bitrateKbps: s.defaultBitrateKbps, embedMetadata: s.embedMetadata);
  }

  final VideoInfoCubit video;
  final DownloadOptionsCubit options;
  final EnqueueDownloads _enqueue;
  final AppSettings Function() _settings;
  late final StreamSubscription<VideoInfoState> _videoSub;

  VideoInfo? _lastInfo;
  Timer? _debounce;

  void _onVideoChanged(VideoInfoState s) {
    final info = s.info;
    if (info != null && !identical(info, _lastInfo)) {
      _lastInfo = info;
      options.resetFileName(info.title);
    }
  }

  void _say(String text) => safeEmit(state.copyWith(message: UiMessage(text)));

  /// Gõ link: tự tải phần xem trước sau 600ms nếu là link YouTube.
  void onUrlChanged(String url) {
    video.setUrl(url);
    _debounce?.cancel();
    if (!FetchVideoInfo.isYoutubeUrl(url)) return;
    _debounce = Timer(const Duration(milliseconds: 600), () => video.load(url));
  }

  void onUrlPasted(String url) {
    _debounce?.cancel();
    video.load(url);
  }

  /// "Tải MP3/MP4": thêm video (hoặc mọi video trong playlist) vào hàng đợi.
  Future<void> submit() async {
    if (state.submitting) return;
    _debounce?.cancel();
    safeEmit(state.copyWith(submitting: true));
    try {
      final info = await _ensureInfo();
      if (info == null) return;
      final s = _settings();
      final o = options.state;
      final items = info.isPlaylist ? info.entries : [info];
      final requests = [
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
      ];
      final r = await _enqueue(requests);
      _say(
        r.fold(
          (f) => f.message,
          (ids) => ids.length == 1 ? 'Đã thêm vào hàng đợi' : 'Đã thêm ${ids.length} bài vào hàng đợi',
        ),
      );
    } finally {
      safeEmit(state.copyWith(submitting: false));
    }
  }

  /// Tạo tham số cho màn hình Cắt đoạn; `null` nếu chưa có video.
  Future<TrimSource?> trimSource() async {
    final info = await _ensureInfo();
    if (info == null) return null;
    if (info.isPlaylist) {
      _say('Cắt đoạn chỉ áp dụng cho một video, không phải playlist');
      return null;
    }
    final o = options.state;
    return TrimSource(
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
  }

  /// Nhận kết quả "Thêm vào hàng đợi" từ màn hình Cắt đoạn.
  Future<void> enqueueTrim(TrimSource source, TrimOutcome outcome) async {
    final r = await _enqueue([
      DownloadRequest(
        url: source.url,
        title: source.title,
        artist: source.channel,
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
    _say(r.fold((f) => f.message, (_) => 'Đã thêm đoạn cắt vào hàng đợi'));
  }

  Future<VideoInfo?> _ensureInfo() async {
    final s = video.state;
    if (s.info != null && s.status == VideoInfoStatus.loaded) return s.info;
    return video.load();
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    _videoSub.cancel();
    return super.close();
  }
}
