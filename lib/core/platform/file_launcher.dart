import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';

/// Mở file / thư mục bằng ứng dụng mặc định của hệ điều hành.
class FileLauncher {
  const FileLauncher();

  Future<bool> openFile(String path) async {
    if (!File(path).existsSync()) return false;
    return launchUrl(Uri.file(path));
  }

  Future<bool> revealInFolder(String path) async {
    if (Platform.isWindows && File(path).existsSync()) {
      await Process.start('explorer.exe', ['/select,', path]);
      return true;
    }
    if (Platform.isMacOS && File(path).existsSync()) {
      await Process.start('open', ['-R', path]);
      return true;
    }
    final dir = FileSystemEntity.isDirectorySync(path) ? path : p.dirname(path);
    if (!Directory(dir).existsSync()) return false;
    return launchUrl(Uri.directory(dir));
  }
}
