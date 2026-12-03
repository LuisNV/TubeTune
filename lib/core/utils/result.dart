import '../error/failures.dart';

/// Kết quả của một use case: hoặc [Success] hoặc [Error].
sealed class Result<T> {
  const Result();

  R fold<R>(R Function(Failure failure) onError, R Function(T value) onSuccess) =>
      switch (this) {
        Success<T>(:final value) => onSuccess(value),
        Error<T>(:final failure) => onError(failure),
      };

  bool get isSuccess => this is Success<T>;
  T? get valueOrNull => switch (this) {
        Success<T>(:final value) => value,
        Error<T>() => null,
      };
  Failure? get failureOrNull => switch (this) {
        Success<T>() => null,
        Error<T>(:final failure) => failure,
      };
}

final class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

final class Error<T> extends Result<T> {
  const Error(this.failure);
  final Failure failure;
}

/// Đơn vị rỗng cho các use case không trả về giá trị.
class Unit {
  const Unit._();
}

const unit = Unit._();
