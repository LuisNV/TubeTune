import '../../../../core/presentation/base_view_model.dart';
import '../../domain/entities/audio_quality.dart';

/// Tuỳ chọn tải trên màn hình chính: tên file, chất lượng, gắn metadata.
class DownloadOptionsViewModel extends BaseViewModel {
  DownloadOptionsViewModel({int bitrateKbps = 320, bool embedMetadata = true})
    : _quality = AudioQuality.of(bitrateKbps),
      _embedMetadata = embedMetadata;

  AudioQuality _quality;
  AudioQuality get quality => _quality;

  bool _embedMetadata;
  bool get embedMetadata => _embedMetadata;

  String _fileName = '';
  String get fileName => _fileName;

  /// Tăng mỗi khi tên file bị đặt lại từ bên ngoài (để view đồng bộ TextField).
  int _fileNameVersion = 0;
  int get fileNameVersion => _fileNameVersion;

  final List<AudioQuality> qualities = AudioQuality.presets;
  final List<VideoQuality> videoQualities = VideoQuality.presets;

  MediaFormat _format = MediaFormat.mp3;

  /// Màn hình chính chỉ cho chọn MP3 (âm thanh) hoặc MP4 (video).
  MediaFormat get format => _format;
  bool get isVideo => _format.isVideo;

  VideoQuality _videoQuality = VideoQuality.of(720);
  VideoQuality get videoQuality => _videoQuality;

  void selectFormat(MediaFormat f) {
    _format = f;
    notify();
  }

  void selectQuality(AudioQuality q) {
    _quality = q;
    notify();
  }

  void selectVideoQuality(VideoQuality q) {
    _videoQuality = q;
    notify();
  }

  /// Nhãn nút tải chính.
  String get actionLabel => isVideo ? 'Tải MP4' : 'Tải MP3';

  void setEmbedMetadata(bool v) {
    _embedMetadata = v;
    notify();
  }

  /// Người dùng gõ tên file.
  void editFileName(String v) => _fileName = v;

  /// Đặt tên file mặc định (vd. từ tiêu đề video).
  void resetFileName(String v) {
    _fileName = v;
    _fileNameVersion++;
    notify();
  }

  /// Áp dụng giá trị mặc định từ cài đặt.
  void applyDefaults({required int bitrateKbps, required bool embedMetadata}) {
    _quality = AudioQuality.of(bitrateKbps);
    _embedMetadata = embedMetadata;
    notify();
  }
}
