import '../utils/result.dart';

/// Use case bất đồng bộ trả về [Result].
abstract interface class UseCase<T, P> {
  Future<Result<T>> call(P params);
}

/// Use case trả về một luồng dữ liệu.
abstract interface class StreamUseCase<T, P> {
  Stream<T> call(P params);
}

/// Tham số rỗng.
class NoParams {
  const NoParams();
}
