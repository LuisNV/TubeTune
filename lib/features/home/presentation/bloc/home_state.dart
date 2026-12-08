part of 'home_bloc.dart';

/// Yêu cầu mở màn hình Cắt đoạn (hiệu ứng một lần, màn hình nghe rồi điều hướng).
class TrimNavigation {
  TrimNavigation(this.source);
  final TrimSource source;
}

class HomeState {
  const HomeState({this.submitting = false, this.message, this.trimNavigation});

  final bool submitting;
  final UiMessage? message;
  final TrimNavigation? trimNavigation;

  HomeState copyWith({bool? submitting, UiMessage? message, TrimNavigation? trimNavigation}) => HomeState(
    submitting: submitting ?? this.submitting,
    message: message ?? this.message,
    trimNavigation: trimNavigation ?? this.trimNavigation,
  );
}
