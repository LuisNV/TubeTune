/// Trạng thái một công cụ ngoài (yt-dlp / ffmpeg).
class ToolStatus {
  const ToolStatus({required this.name, required this.available, this.version, this.error});
  final String name;
  final bool available;
  final String? version;
  final String? error;
}
