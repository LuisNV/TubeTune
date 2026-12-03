import '../../../../core/process/process_runner.dart';
import '../../domain/entities/tool_status.dart';

abstract interface class ToolCheckDataSource {
  Future<ToolStatus> check(String name, String executable, List<String> versionArgs);
}

class ToolCheckDataSourceImpl implements ToolCheckDataSource {
  const ToolCheckDataSourceImpl(this._runner);
  final ProcessRunner _runner;

  @override
  Future<ToolStatus> check(String name, String executable, List<String> versionArgs) async {
    try {
      final out = await _runner.run(executable, versionArgs);
      if (out.exitCode != 0) {
        return ToolStatus(name: name, available: false, error: out.stderr.trim());
      }
      final first = out.stdout.split('\n').first.trim();
      return ToolStatus(name: name, available: true, version: first);
    } catch (e) {
      return ToolStatus(name: name, available: false, error: e.toString());
    }
  }
}
