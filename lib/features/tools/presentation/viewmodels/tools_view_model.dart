import '../../../../core/presentation/base_view_model.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/managed_tool.dart';
import '../../domain/usecases/tools_usecases.dart';

/// Trạng thái công cụ ngoài và việc tự tải chúng. Sống suốt vòng đời app.
class ToolsViewModel extends BaseViewModel {
  ToolsViewModel({required GetMissingTools getMissing, required InstallTools install})
    : _getMissing = getMissing,
      _install = install;

  final GetMissingTools _getMissing;
  final InstallTools _install;

  Set<ManagedTool> _missing = const {};
  Set<ManagedTool> get missing => _missing;

  bool _checked = false;
  bool get checked => _checked;

  bool _installing = false;
  bool get installing => _installing;

  ToolInstallProgress? _progress;
  ToolInstallProgress? get progress => _progress;

  String? _error;
  String? get error => _error;

  String? _notice;
  String? get notice => _notice;

  bool get ready => _checked && _missing.isEmpty;

  /// Dòng mô tả việc đang làm, vd. "Đang tải ffmpeg… 42%".
  String get progressLabel {
    final pr = _progress;
    if (pr == null) return 'Đang chuẩn bị…';
    final name = pr.tool.label;
    switch (pr.phase) {
      case InstallPhase.extracting:
        return 'Đang giải nén $name…';
      case InstallPhase.done:
        return 'Đã cài $name';
      case InstallPhase.downloading:
        final mb = (pr.received / 1024 / 1024).toStringAsFixed(1);
        final f = pr.fraction;
        return f == null ? 'Đang tải $name… $mb MB' : 'Đang tải $name… ${(f * 100).round()}%';
    }
  }

  Future<void> refresh() async {
    final r = await _getMissing(const NoParams());
    _missing = r.valueOrNull ?? const {};
    _checked = true;
    notify();
  }

  /// Gọi khi mở app: kiểm tra, thiếu thì tự tải luôn.
  Future<void> ensureInstalled() async {
    await refresh();
    if (_missing.isNotEmpty) await install(_missing);
  }

  /// Tải (hoặc tải lại để cập nhật) [tools].
  Future<bool> install(Set<ManagedTool> tools) async {
    if (_installing || tools.isEmpty) return false;
    _installing = true;
    _error = null;
    _notice = null;
    _progress = null;
    notify();
    final r = await _install(
      InstallToolsParams(
        tools,
        onProgress: (p) {
          _progress = p;
          notify();
        },
      ),
    );
    _installing = false;
    _progress = null;
    r.fold((f) => _error = f.message, (_) => _notice = 'Đã cài ${tools.map((t) => t.label).join(' và ')}');
    await refresh();
    return r.isSuccess;
  }

  Future<bool> installMissing() => install(_missing);

  /// yt-dlp cần mới để theo kịp các thay đổi của YouTube.
  Future<bool> updateYtDlp() => install({ManagedTool.ytDlp});

  void clearMessages() {
    _error = null;
    _notice = null;
    notify();
  }
}
