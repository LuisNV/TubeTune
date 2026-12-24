part of 'home_bloc.dart';

/// Yêu cầu mở màn hình Cắt đoạn (hiệu ứng một lần, màn hình nghe rồi điều hướng).
class TrimNavigation {
  TrimNavigation(this.source);
  final TrimSource source;
}

class HomeState {
  const HomeState({
    this.submitting = false,
    this.message,
    this.trimNavigation,
    this.selectedChapters = const {},
  });

  final bool submitting;
  final UiMessage? message;
  final TrimNavigation? trimNavigation;

  /// Chỉ số các phân cảnh đang được tick (của video đang xem trước).
  final Set<int> selectedChapters;

  HomeState copyWith({
    bool? submitting,
    UiMessage? message,
    TrimNavigation? trimNavigation,
    Set<int>? selectedChapters,
  }) => HomeState(
    submitting: submitting ?? this.submitting,
    message: message ?? this.message,
    trimNavigation: trimNavigation ?? this.trimNavigation,
    selectedChapters: selectedChapters ?? this.selectedChapters,
  );
}
