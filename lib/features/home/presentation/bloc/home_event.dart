part of 'home_bloc.dart';

sealed class HomeEvent {
  const HomeEvent();
}

/// Gõ link: cập nhật ngay, 600ms sau không gõ nữa thì tải phần xem trước.
class HomeUrlChanged extends HomeEvent {
  const HomeUrlChanged(this.url);
  final String url;

  /// Tải phần xem trước ngay, không chờ.
  bool get immediate => false;
}

/// Bấm "Dán": tải phần xem trước ngay. Là một [HomeUrlChanged] nên đi chung luồng
/// `restartable()`, huỷ lượt chờ của lần gõ trước.
final class HomeUrlPasted extends HomeUrlChanged {
  const HomeUrlPasted(super.url);

  @override
  bool get immediate => true;
}

/// Bấm "Tải MP3/MP4".
final class HomeSubmitted extends HomeEvent {
  const HomeSubmitted();
}

/// Bấm "Cắt đoạn trước khi tải".
final class HomeTrimRequested extends HomeEvent {
  const HomeTrimRequested();
}

/// Màn hình Cắt đoạn trả về kết quả "Thêm vào hàng đợi".
final class HomeTrimFinished extends HomeEvent {
  const HomeTrimFinished(this.source, this.outcome);
  final TrimSource source;
  final TrimOutcome outcome;
}
