/// Đoạn cắt (giây) đi kèm một yêu cầu tải.
class ClipRange {
  const ClipRange({
    required this.startSeconds,
    required this.endSeconds,
    this.fadeIn = false,
    this.fadeOut = false,
    this.fadeSeconds = 2,
  });

  final int startSeconds;
  final int endSeconds;
  final bool fadeIn;
  final bool fadeOut;
  final int fadeSeconds;

  int get lengthSeconds => endSeconds - startSeconds;
}
