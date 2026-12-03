/// Công cụ ngoài mà app có thể tự tải và cài.
enum ManagedTool {
  ytDlp('yt-dlp'),
  ffmpeg('ffmpeg');

  const ManagedTool(this.label);

  /// Tên hiển thị và cũng là tên lệnh.
  final String label;
}

enum InstallPhase { downloading, extracting, done }

/// Tiến độ cài một công cụ.
class ToolInstallProgress {
  const ToolInstallProgress({required this.tool, required this.phase, this.received = 0, this.total});

  final ManagedTool tool;
  final InstallPhase phase;
  final int received;

  /// Tổng số byte; `null` nếu máy chủ không báo.
  final int? total;

  double? get fraction => total == null || total == 0 ? null : (received / total!).clamp(0, 1).toDouble();
}
