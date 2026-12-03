import 'package:package_info_plus/package_info_plus.dart';

abstract interface class AppInfoDataSource {
  Future<String> version();
}

class AppInfoDataSourceImpl implements AppInfoDataSource {
  const AppInfoDataSourceImpl();

  @override
  Future<String> version() async {
    final info = await PackageInfo.fromPlatform();
    return info.buildNumber.isEmpty ? info.version : '${info.version} (${info.buildNumber})';
  }
}
