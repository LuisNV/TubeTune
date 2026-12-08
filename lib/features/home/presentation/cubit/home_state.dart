part of 'home_cubit.dart';

class HomeState {
  const HomeState({this.submitting = false, this.message});

  final bool submitting;
  final UiMessage? message;

  HomeState copyWith({bool? submitting, UiMessage? message}) =>
      HomeState(submitting: submitting ?? this.submitting, message: message ?? this.message);
}
