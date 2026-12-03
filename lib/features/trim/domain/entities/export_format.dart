/// Định dạng xuất ở màn hình Cắt đoạn.
enum ExportFormat {
  mp3('mp3', 'MP3'),
  m4a('m4a', 'M4A'),
  mp4('mp4', 'MP4 video'),
  ringtone('m4r', 'Nhạc chuông (≤ 40s)');

  const ExportFormat(this.extension, this.label);
  final String extension;
  final String label;

  bool get isVideo => this == ExportFormat.mp4;

  /// Độ dài tối đa (giây), `null` = không giới hạn.
  int? get maxSeconds => this == ExportFormat.ringtone ? 40 : null;
}
