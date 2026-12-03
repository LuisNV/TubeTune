import 'package:file_selector/file_selector.dart';

abstract interface class DirectoryPickerDataSource {
  Future<String?> pick({String? initial});

  /// Chọn một file (vd. file chạy yt-dlp / ffmpeg).
  Future<String?> pickFile({String? initialDirectory});
}

class DirectoryPickerDataSourceImpl implements DirectoryPickerDataSource {
  const DirectoryPickerDataSourceImpl();

  @override
  Future<String?> pick({String? initial}) =>
      getDirectoryPath(initialDirectory: initial, confirmButtonText: 'Chọn thư mục');

  @override
  Future<String?> pickFile({String? initialDirectory}) async {
    final file = await openFile(initialDirectory: initialDirectory, confirmButtonText: 'Chọn');
    return file?.path;
  }
}
