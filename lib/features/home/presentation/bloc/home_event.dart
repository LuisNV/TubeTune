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

/// Bấm "Cắt đoạn trước khi tải", hoặc "Cắt" ở một phân cảnh ([chapter]).
final class HomeTrimRequested extends HomeEvent {
  const HomeTrimRequested({this.chapter});
  final int? chapter;
}

/// Tick/bỏ tick một phân cảnh.
final class HomeChapterToggled extends HomeEvent {
  const HomeChapterToggled(this.index);
  final int index;
}

/// "Chọn tất cả" / "Bỏ chọn".
final class HomeAllChaptersToggled extends HomeEvent {
  const HomeAllChaptersToggled({required this.selected});
  final bool selected;
}

/// "Tải N phân cảnh": mỗi phân cảnh đã chọn thành một file.
final class HomeChaptersSubmitted extends HomeEvent {
  const HomeChaptersSubmitted();
}

/// Có thông tin video mới (nội bộ, từ VideoInfoBloc).
final class _VideoLoaded extends HomeEvent {
  const _VideoLoaded(this.info);
  final VideoInfo info;
}

/// Màn hình Cắt đoạn trả về kết quả "Thêm vào hàng đợi".
final class HomeTrimFinished extends HomeEvent {
  const HomeTrimFinished(this.source, this.outcome);
  final TrimSource source;
  final TrimOutcome outcome;
}
