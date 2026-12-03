import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;

import '../error/exceptions.dart';

/// Kết quả chạy một tiến trình đến khi kết thúc.
class ProcessOutput {
  const ProcessOutput(this.exitCode, this.stdout, this.stderr);
  final int exitCode;
  final String stdout;
  final String stderr;
}

/// Tiến trình đang chạy: đọc từng dòng output và có thể huỷ.
class RunningProcess {
  RunningProcess._(this._process, this.lines, this.done);

  final io.Process _process;

  /// Mọi dòng của stdout và stderr (đã gộp).
  final Stream<String> lines;

  /// Hoàn tất với exit code; ném [ProcessCancelledException] nếu bị huỷ.
  final Future<int> done;

  bool _cancelled = false;
  bool get isCancelled => _cancelled;

  void cancel() {
    _cancelled = true;
    _process.kill();
  }
}

/// Bọc `dart:io Process` để tầng data dễ test và dùng chung.
class ProcessRunner {
  const ProcessRunner();

  /// Thư mục cài đặt phổ biến (Homebrew, MacPorts…). App GUI trên macOS
  /// không nhận PATH của Terminal nên phải tự tìm ở đây.
  static const _extraDirs = ['/opt/homebrew/bin', '/usr/local/bin', '/opt/local/bin', '/usr/bin'];

  /// Thư mục app tự tải công cụ về (đặt khi khởi động). Ưu tiên tìm ở đây
  /// trước để bản do app quản lý luôn được dùng.
  static String? managedBinDir;

  /// Đổi tên lệnh trần (vd. `yt-dlp`) thành đường dẫn đầy đủ nếu tìm thấy.
  static String resolve(String executable) {
    if (executable.contains('/') || executable.contains(r'\')) {
      // Đường dẫn tự chọn không còn tồn tại thì thử bản do app tự tải.
      if (io.File(executable).existsSync() || managedBinDir == null) return executable;
      final fallback = resolve(executable.split(RegExp(r'[/\\]')).last);
      return fallback.contains(io.Platform.pathSeparator) ? fallback : executable;
    }
    final exe = io.Platform.isWindows && !executable.toLowerCase().endsWith('.exe')
        ? '$executable.exe'
        : executable;
    final managed = managedBinDir;
    if (managed != null) {
      final candidate = '$managed${io.Platform.pathSeparator}$exe';
      if (io.File(candidate).existsSync()) return candidate;
    }
    if (io.Platform.isWindows) return executable;
    final home = io.Platform.environment['HOME'];
    final dirs = [
      ...?io.Platform.environment['PATH']?.split(':'),
      ..._extraDirs,
      if (home != null) '$home/.local/bin',
    ];
    for (final dir in dirs) {
      if (dir.isEmpty) continue;
      final candidate = '$dir/$executable';
      if (io.File(candidate).existsSync()) return candidate;
    }
    return executable;
  }

  Future<ProcessOutput> run(String executable, List<String> args) async {
    try {
      final r = await io.Process.run(
        resolve(executable),
        args,
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
        runInShell: false,
      );
      return ProcessOutput(r.exitCode, r.stdout as String, r.stderr as String);
    } on io.ProcessException {
      throw ToolNotFoundException(executable);
    }
  }

  /// Chạy và trả về stdout dạng byte (dùng cho dữ liệu PCM của ffmpeg).
  Future<List<int>> runBytes(String executable, List<String> args) async {
    try {
      final r = await io.Process.run(resolve(executable), args, stdoutEncoding: null, stderrEncoding: utf8);
      if (r.exitCode != 0) {
        throw ProcessException(_lastLines(r.stderr as String), exitCode: r.exitCode);
      }
      return r.stdout as List<int>;
    } on io.ProcessException {
      throw ToolNotFoundException(executable);
    }
  }

  Future<RunningProcess> start(String executable, List<String> args) async {
    final io.Process process;
    try {
      process = await io.Process.start(resolve(executable), args);
    } on io.ProcessException {
      throw ToolNotFoundException(executable);
    }

    final controller = StreamController<String>.broadcast();
    final tail = <String>[];
    void onLine(String line) {
      tail.add(line);
      if (tail.length > 20) tail.removeAt(0);
      controller.add(line);
    }

    final splitter = const LineSplitter();
    final outDone = process.stdout
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(splitter)
        .listen(onLine)
        .asFuture<void>();
    final errDone = process.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(splitter)
        .listen(onLine)
        .asFuture<void>();

    late final RunningProcess running;
    final done = () async {
      final code = await process.exitCode;
      await Future.wait([outDone, errDone]);
      await controller.close();
      if (running.isCancelled) throw const ProcessCancelledException();
      if (code != 0) {
        throw ProcessException(_lastLines(tail.join('\n')), exitCode: code);
      }
      return code;
    }();

    running = RunningProcess._(process, controller.stream, done);
    return running;
  }

  static String _lastLines(String text) {
    final lines = text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    final errors = lines.where((l) => l.startsWith('ERROR')).toList();
    if (errors.isNotEmpty) return errors.last.replaceFirst(RegExp(r'^ERROR:\s*'), '');
    return lines.isEmpty ? 'Tiến trình lỗi' : lines.last;
  }
}
