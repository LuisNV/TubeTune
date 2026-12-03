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

  static AudioQuality of(int kbps) =>
      presets.firstWhere((q) => q.kbps == kbps, orElse: () => presets.last);
}

enum AudioFormat {
  mp3('mp3', 'MP3'),
  m4a('m4a', 'M4A');

  const AudioFormat(this.extension, this.label);
  final String extension;
  final String label;
}
