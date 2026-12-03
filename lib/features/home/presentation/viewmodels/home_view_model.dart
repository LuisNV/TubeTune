import 'dart:async';

import '../../../../core/presentation/base_view_model.dart';
import '../../../download/domain/entities/audio_quality.dart';
import '../../../download/domain/entities/clip_range.dart';
import '../../../download/domain/entities/download_request.dart';
import '../../../download/domain/usecases/enqueue_downloads.dart';
import '../../../download/presentation/viewmodels/download_options_view_model.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../../trim/domain/entities/export_format.dart';
import '../../../trim/domain/entities/export_request.dart';
import '../../../trim/domain/entities/trim_source.dart';
import '../../../video_info/domain/entities/video_info.dart';
import '../../../video_info/domain/usecases/fetch_video_info.dart';
import '../../../video_info/presentation/viewmodels/video_info_view_model.dart';

/// Điều phối màn hình chính: ghép feature video_info, download, trim và settings.
/// Đây là nơi duy nhất ánh xạ entity giữa các feature.
class HomeViewModel extends BaseViewModel {
  HomeViewModel({
    required this.video,
    required this.options,
    required EnqueueDownloads enqueue,
    required AppSettings Function() settings,
  }) : _enqueue = enqueue,
       _settings = settings {
    video.addListener(_onVideoChanged);
    final s = _settings();
    options.applyDefaults(bitrateKbps: s.defaultBitrateKbps, embedMetadata: s.embedMetadata);
  }

  final VideoInfoViewModel video;
  final DownloadOptionsViewModel options;
  final EnqueueDownloads _enqueue;
  final AppSettings Function() _settings;

  VideoInfo? _lastInfo;
  Timer? _debounce;

  bool _submitting = false;
  bool get submitting => _submitting;

  String? _message;
  String? get message => _message;
  void consumeMessage() => _message = null;

  void _onVideoChanged() {
    final info = video.info;
    if (info != null && !identical(info, _lastInfo)) {
      _lastInfo = info;
      options.resetFileName(info.title);
    }
    notify();
  }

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

  /// "Tải MP3": thêm video (hoặc mọi video trong playlist) vào hàng đợi.
  Future<void> submit() async {
    if (_submitting) return;
    _debounce?.cancel();
    _submitting = true;
    notify();
    try {
      final info = await _ensureInfo();
      if (info == null) return;
      final s = _settings();
      final items = info.isPlaylist ? info.entries : [info];
      final requests = [
        for (final v in items)
          DownloadRequest(
            url: v.url,
            title: v.title,
            artist: v.channel,
            fileName: info.isPlaylist || options.fileName.trim().isEmpty ? v.title : options.fileName,
            outputDirectory: s.saveDirectory,
            bitrateKbps: options.quality.kbps,
            format: options.format,
            videoHeight: options.videoQuality.maxHeight,
            embedMetadata: options.embedMetadata,
          ),
      ];
      final r = await _enqueue(requests);
      _message = r.fold(
        (f) => f.message,
        (ids) => ids.length == 1 ? 'Đã thêm vào hàng đợi' : 'Đã thêm ${ids.length} bài vào hàng đợi',
      );
    } finally {
      _submitting = false;
      notify();
    }
  }

  /// Tạo tham số cho màn hình Cắt đoạn; `null` nếu chưa có video.
  Future<TrimSource?> trimSource() async {
    final info = await _ensureInfo();
    if (info == null) return null;
    if (info.isPlaylist) {
      _message = 'Cắt đoạn chỉ áp dụng cho một video, không phải playlist';
      notify();
      return null;
    }
    return TrimSource(
      url: info.url,
      title: info.title,
      channel: info.channel,
      suggestedFileName: options.fileName.trim().isEmpty ? info.title : options.fileName,
      saveDirectory: _settings().saveDirectory,
      durationSeconds: info.durationSeconds,
      bitrateKbps: options.quality.kbps,
      preferVideo: options.isVideo,
      videoHeight: options.videoQuality.maxHeight,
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
        embedMetadata: options.embedMetadata,
        clip: ClipRange(
          startSeconds: outcome.selection.start,
          endSeconds: outcome.selection.end,
          fadeIn: outcome.selection.fadeIn,
          fadeOut: outcome.selection.fadeOut,
        ),
      ),
    ]);
    _message = r.fold((f) => f.message, (_) => 'Đã thêm đoạn cắt vào hàng đợi');
    notify();
  }

  Future<VideoInfo?> _ensureInfo() async {
    final current = video.info;
    if (current != null && video.status == VideoInfoStatus.loaded) return current;
    return video.load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    video.removeListener(_onVideoChanged);
    super.dispose();
  }
}
