/// File audio gốc đã tải về bộ nhớ tạm để nghe thử và cắt.
class PreparedAudio {
  const PreparedAudio({required this.path, required this.durationSeconds});
  final String path;
  final int durationSeconds;
}
