import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tubetune/core/process/process_runner.dart';
import 'package:tubetune/core/utils/result.dart';
import 'package:tubetune/features/tools/data/datasources/tool_sources.dart';
import 'package:tubetune/features/tools/domain/entities/managed_tool.dart';
import 'package:tubetune/features/tools/domain/repositories/tools_repository.dart';
import 'package:tubetune/features/tools/domain/usecases/tools_usecases.dart';
import 'package:tubetune/features/tools/presentation/cubit/tools_cubit.dart';

class _FakeRepo implements ToolsRepository {
  Set<ManagedTool> missing = {ManagedTool.ffmpeg};
  final installed = <ManagedTool>[];

  @override
  Future<Set<ManagedTool>> missingTools() async => missing;

  @override
  Future<Result<Unit>> install(
    Set<ManagedTool> tools, {
    required void Function(ToolInstallProgress) onProgress,
  }) async {
    for (final t in tools) {
      onProgress(ToolInstallProgress(tool: t, phase: InstallPhase.downloading, received: 50, total: 100));
      installed.add(t);
    }
    missing = missing.difference(tools);
    return const Success(unit);
  }
}

void main() {
  test('resolve ưu tiên thư mục công cụ của app', () {
    final dir = Directory.systemTemp.createTempSync('tt-bin');
    addTearDown(() {
      ProcessRunner.managedBinDir = null;
      dir.deleteSync(recursive: true);
    });
    final name = Platform.isWindows ? 'ffmpeg.exe' : 'ffmpeg';
    File('${dir.path}${Platform.pathSeparator}$name').writeAsStringSync('');
    ProcessRunner.managedBinDir = dir.path;
    expect(ProcessRunner.resolve('ffmpeg'), '${dir.path}${Platform.pathSeparator}$name');
    // Đường dẫn tự chọn đã mất thì dùng bản của app.
    expect(ProcessRunner.resolve('/khong-ton-tai/ffmpeg'), '${dir.path}${Platform.pathSeparator}$name');
  });

  test('mỗi công cụ có nguồn tải cho máy hiện tại', () {
    for (final tool in ManagedTool.values) {
      final options = ToolSources.forTool(tool, arch: 'x86_64');
      expect(options, isNotEmpty);
      expect(options.first.first.url, startsWith('https://'));
      expect(options.first.where((a) => !a.optional), isNotEmpty);
    }
  });

  test('tiến độ tính phần trăm', () {
    const p = ToolInstallProgress(
      tool: ManagedTool.ytDlp,
      phase: InstallPhase.downloading,
      received: 25,
      total: 100,
    );
    expect(p.fraction, 0.25);
    expect(
      const ToolInstallProgress(tool: ManagedTool.ytDlp, phase: InstallPhase.downloading).fraction,
      isNull,
    );
  });

  test('ensureInstalled tự cài công cụ còn thiếu', () async {
    final repo = _FakeRepo();
    final cubit = ToolsCubit(getMissing: GetMissingTools(repo), install: InstallTools(repo));
    await cubit.ensureInstalled();
    expect(repo.installed, [ManagedTool.ffmpeg]);
    expect(cubit.state.ready, isTrue);
    expect(cubit.state.notice, contains('ffmpeg'));
  });

  test('không thiếu thì không tải gì', () async {
    final repo = _FakeRepo()..missing = {};
    final cubit = ToolsCubit(getMissing: GetMissingTools(repo), install: InstallTools(repo));
    await cubit.ensureInstalled();
    expect(repo.installed, isEmpty);
    expect(cubit.state.ready, isTrue);
  });
}
