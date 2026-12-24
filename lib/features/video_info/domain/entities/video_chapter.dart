/// Một phân cảnh (chapter) của video: do người đăng ghi trong mô tả,
/// hoặc YouTube tự tạo ("Khoảnh khắc chính").
class VideoChapter {
  const VideoChapter({required this.title, required this.startSeconds, required this.endSeconds});

  final String title;
  final int startSeconds;
  final int endSeconds;

  int get lengthSeconds => endSeconds - startSeconds;
}
