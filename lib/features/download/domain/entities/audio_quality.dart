/// Mức chất lượng âm thanh hiển thị trong bộ chọn.
class AudioQuality {
  const AudioQuality(this.kbps, this.note);
  final int kbps;
  final String note;

  String get label => '$kbps kbps';

  static const presets = [
    AudioQuality(128, 'Nhẹ, nghe podcast'),
    AudioQuality(192, 'Cân bằng'),
    AudioQuality(320, 'Chất lượng cao nhất'),
  ];

  static AudioQuality of(int kbps) => presets.firstWhere((q) => q.kbps == kbps, orElse: () => presets.last);
}

/// Định dạng file tải về.
enum MediaFormat {
  mp3('mp3', 'MP3'),
  m4a('m4a', 'M4A'),
  mp4('mp4', 'MP4');

  const MediaFormat(this.extension, this.label);
  final String extension;
  final String label;

  bool get isVideo => this == MediaFormat.mp4;
}

/// Chất lượng video (chiều cao tối đa). `maxHeight == null` = cao nhất có thể.
class VideoQuality {
  const VideoQuality(this.maxHeight, this.label, this.note);
  final int? maxHeight;
  final String label;
  final String note;

  static const presets = [
    VideoQuality(480, '480p', 'Nhẹ, tiết kiệm dung lượng'),
    VideoQuality(720, '720p HD', 'Cân bằng'),
    VideoQuality(1080, '1080p', 'Full HD'),
    VideoQuality(null, 'Tốt nhất', 'Cao nhất video hỗ trợ'),
  ];

  static VideoQuality of(int? maxHeight) =>
      presets.firstWhere((q) => q.maxHeight == maxHeight, orElse: () => presets[1]);
}
