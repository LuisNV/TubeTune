import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../../core/error/exceptions.dart';
import '../../../../core/process/process_runner.dart';
import '../../domain/entities/managed_tool.dart';
import 'tool_sources.dart';

abstract interface class ToolInstallerDataSource {
  /// Tải [tool] về [ProcessRunner.managedBinDir]. Ném [ProcessException] nếu lỗi.
  Future<void> install(ManagedTool tool, void Function(ToolInstallProgress progress) onProgress);
}

class ToolInstallerDataSourceImpl implements ToolInstallerDataSource {
  ToolInstallerDataSourceImpl(this._runner);
  final ProcessRunner _runner;

  String? _arch;

  Future<String> _cpuArch() async {
    if (_arch != null) return _arch!;
    if (Platform.isWindows) {
      return _arch = (Platform.environment['PROCESSOR_ARCHITECTURE'] ?? 'AMD64').toLowerCase();
    }
    try {
      return _arch = (await _runner.run('uname', ['-m'])).stdout.trim().toLowerCase();
    } catch (_) {
      return _arch = 'x86_64';
    }
  }

  @override
  Future<void> install(ManagedTool tool, void Function(ToolInstallProgress progress) onProgress) async {
    final binDir = ProcessRunner.managedBinDir;
    if (binDir == null) throw const ProcessException('Chưa có thư mục cài công cụ');
    await Directory(binDir).create(recursive: true);

    final options = ToolSources.forTool(tool, arch: await _cpuArch());
    Object? lastError;
    for (final assets in options) {
      final work = await Directory(binDir).createTemp('.install-');
      try {
        await _installAssets(tool, assets, binDir, work, onProgress);
        await _verify(tool);
        onProgress(ToolInstallProgress(tool: tool, phase: InstallPhase.done));
        return;
      } catch (e) {
        lastError = e;
      } finally {
        await work.delete(recursive: true).catchError((_) => work);
      }
    }
    throw ProcessException('Không cài được ${tool.label}: $lastError');
  }

  Future<void> _installAssets(
    ManagedTool tool,
    List<ToolAsset> assets,
    String binDir,
    Directory work,
    void Function(ToolInstallProgress) onProgress,
  ) async {
    // Nhiều file có thể nằm chung một gói (ffmpeg + ffprobe): tải và giải nén một lần.
    final extracted = <String, Directory>{};
    for (final asset in assets) {
      try {
        final File source;
        if (asset.archive == ArchiveKind.none) {
          source = File(p.join(work.path, asset.entry));
          await _download(asset.url, source, (r, t) {
            onProgress(
              ToolInstallProgress(tool: tool, phase: InstallPhase.downloading, received: r, total: t),
            );
          });
        } else {
          final dir = extracted[asset.url] ??= await _downloadAndExtract(tool, asset, work, onProgress);
          final found = _findFile(dir, asset.entry);
          if (found == null) throw ProcessException('Không thấy ${asset.entry} trong gói tải về');
          source = found;
        }
        await _place(source, p.join(binDir, asset.entry));
      } catch (e) {
        if (!asset.optional) rethrow;
      }
    }
  }

  Future<Directory> _downloadAndExtract(
    ManagedTool tool,
    ToolAsset asset,
    Directory work,
    void Function(ToolInstallProgress) onProgress,
  ) async {
    final ext = asset.archive == ArchiveKind.zip ? 'zip' : 'tar.xz';
    final archive = File(p.join(work.path, 'pkg-${work.listSync().length}.$ext'));
    await _download(asset.url, archive, (r, t) {
      onProgress(ToolInstallProgress(tool: tool, phase: InstallPhase.downloading, received: r, total: t));
    });
    onProgress(ToolInstallProgress(tool: tool, phase: InstallPhase.extracting));
    final out = await Directory(p.join(work.path, '${p.basename(archive.path)}.d')).create();
    // `tar` có sẵn trên macOS, Linux và Windows 10+ (bsdtar đọc được cả zip).
    var r = await _runner.run('tar', ['-xf', archive.path, '-C', out.path]);
    if (r.exitCode != 0 && asset.archive == ArchiveKind.zip && !Platform.isWindows) {
      r = await _runner.run('unzip', ['-o', '-q', archive.path, '-d', out.path]);
    }
    if (r.exitCode != 0) throw ProcessException('Giải nén lỗi: ${r.stderr.trim()}');
    return out;
  }

  File? _findFile(Directory dir, String name) {
    for (final e in dir.listSync(recursive: true, followLinks: false)) {
      if (e is File && p.basename(e.path) == name) return e;
    }
    return null;
  }

  /// Chép vào chỗ cuối cùng qua file tạm rồi đổi tên, để không để lại file hỏng.
  Future<void> _place(File source, String target) async {
    final temp = '$target.new';
    await source.copy(temp);
    if (!Platform.isWindows) {
      await _runner.run('chmod', ['755', temp]);
    }
    final old = File(target);
    if (old.existsSync()) await old.delete();
    await File(temp).rename(target);
  }

  Future<void> _verify(ManagedTool tool) async {
    final args = tool == ManagedTool.ffmpeg ? ['-version'] : ['--version'];
    final r = await _runner.run(tool.label, args);
    if (r.exitCode != 0) {
      throw ProcessException('${tool.label} tải về nhưng không chạy được: ${r.stderr.trim()}');
    }
  }

  Future<void> _download(String url, File target, void Function(int received, int? total) onBytes) async {
    final client = HttpClient()
      ..findProxy = HttpClient.findProxyFromEnvironment
      ..connectionTimeout = const Duration(seconds: 30)
      ..userAgent = 'TubeTune';
    try {
      final request = await client.getUrl(Uri.parse(url));
      request.maxRedirects = 10;
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        throw ProcessException('Tải $url lỗi (HTTP ${response.statusCode})');
      }
      final total = response.contentLength > 0 ? response.contentLength : null;
      final sink = target.openWrite();
      var received = 0;
      var lastReport = 0;
      try {
        await for (final chunk in response) {
          sink.add(chunk);
          received += chunk.length;
          // Báo tiến độ khoảng mỗi 256KB để UI không vẽ lại quá dày.
          if (received - lastReport > 256 * 1024) {
            lastReport = received;
            onBytes(received, total);
          }
        }
      } finally {
        await sink.close();
      }
      onBytes(received, total);
    } on SocketException catch (e) {
      throw ProcessException('Không kết nối được mạng: ${e.message}');
    } on HttpException catch (e) {
      throw ProcessException('Tải lỗi: ${e.message}');
    } finally {
      client.close(force: true);
    }
  }
}
