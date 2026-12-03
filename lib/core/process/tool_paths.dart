/// Đường dẫn tới các công cụ ngoài. Feature `settings` cung cấp cài đặt
/// thực tế; core chỉ biết interface này (dependency rule hướng vào trong).
abstract interface class ToolPaths {
  /// Đường dẫn yt-dlp, mặc định `yt-dlp` (tìm trong PATH).
  String get ytDlp;

  /// Đường dẫn ffmpeg, mặc định `ffmpeg` (tìm trong PATH).
  String get ffmpeg;

  /// Trình duyệt để yt-dlp lấy cookies đăng nhập YouTube
  /// (`chrome`, `safari`, `firefox`…); rỗng = không dùng.
  String get cookiesFromBrowser;
}

class DefaultToolPaths implements ToolPaths {
  const DefaultToolPaths();
  @override
  String get ytDlp => 'yt-dlp';
  @override
  String get ffmpeg => 'ffmpeg';
  @override
  String get cookiesFromBrowser => '';
}
