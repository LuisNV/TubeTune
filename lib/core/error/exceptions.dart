/// Exception của tầng data. Repository bắt chúng và đổi sang [Failure].
class ToolNotFoundException implements Exception {
  const ToolNotFoundException(this.tool);
  final String tool;

  @override
  String toString() =>
      'Không tìm thấy "$tool". Hãy cài đặt và thêm vào PATH, hoặc chỉ đường dẫn trong Cài đặt.';
}

class ProcessException implements Exception {
  const ProcessException(this.message, {this.exitCode});
  final String message;
  final int? exitCode;

  @override
  String toString() => message;
}

class ProcessCancelledException implements Exception {
  const ProcessCancelledException();
}

class StorageException implements Exception {
  const StorageException(this.message);
  final String message;

  @override
  String toString() => message;
}
