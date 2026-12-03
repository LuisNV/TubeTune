import 'package:file_selector/file_selector.dart';

abstract interface class DirectoryPickerDataSource {
  Future<String?> pick({String? initial});
}

class DirectoryPickerDataSourceImpl implements DirectoryPickerDataSource {
  const DirectoryPickerDataSourceImpl();

  @override
  Future<String?> pick({String? initial}) =>
      getDirectoryPath(initialDirectory: initial, confirmButtonText: 'Chọn thư mục');
}
