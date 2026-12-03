/// Lỗi ở tầng domain. Tầng presentation chỉ làm việc với [Failure],
/// không bao giờ thấy exception thô của tầng data.
sealed class Failure {
  const Failure(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Không tìm thấy hoặc không chạy được công cụ ngoài (yt-dlp / ffmpeg).
class ToolNotFoundFailure extends Failure {
  const ToolNotFoundFailure(super.message);
}

/// Lỗi khi chạy tiến trình (mạng, video riêng tư, bị chặn…).
class ProcessFailure extends Failure {
  const ProcessFailure(super.message);
}

/// Dữ liệu đầu vào không hợp lệ (link sai, khoảng cắt sai…).
class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// Lỗi đọc/ghi bộ nhớ cục bộ.
class StorageFailure extends Failure {
  const StorageFailure(super.message);
}

/// Người dùng huỷ thao tác.
class CancelledFailure extends Failure {
  const CancelledFailure([super.message = 'Đã huỷ']);
}

class UnexpectedFailure extends Failure {
  const UnexpectedFailure(super.message);
}
