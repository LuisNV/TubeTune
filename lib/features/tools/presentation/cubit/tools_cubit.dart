import '../../../../core/presentation/safe_cubit.dart';
import '../../../../core/presentation/ui_message.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/managed_tool.dart';
import '../../domain/usecases/tools_usecases.dart';

part 'tools_state.dart';

/// Trạng thái công cụ ngoài và việc tự tải chúng. Sống suốt vòng đời app.
class ToolsCubit extends SafeCubit<ToolsState> {
  ToolsCubit({required GetMissingTools getMissing, required InstallTools install})
    : _getMissing = getMissing,
      _install = install,
      super(const ToolsState());

  final GetMissingTools _getMissing;
  final InstallTools _install;

  Future<void> refresh() async {
    final r = await _getMissing(const NoParams());
    safeEmit(state.copyWith(missing: r.valueOrNull ?? const {}, checked: true));
  }

  /// Gọi khi mở app: kiểm tra, thiếu thì tự tải luôn.
  Future<void> ensureInstalled() async {
    await refresh();
    if (state.missing.isNotEmpty) await install(state.missing);
  }

  /// Tải (hoặc tải lại để cập nhật) [tools].
  Future<bool> install(Set<ManagedTool> tools) async {
    if (state.installing || tools.isEmpty) return false;
    safeEmit(state.copyWith(installing: true, error: null, notice: null, progress: null));
    final r = await _install(
      InstallToolsParams(tools, onProgress: (p) => safeEmit(state.copyWith(progress: p))),
    );
    safeEmit(
      state.copyWith(
        installing: false,
        progress: null,
        error: r.failureOrNull?.message,
        notice: r.isSuccess ? 'Đã cài ${tools.map((t) => t.label).join(' và ')}' : null,
      ),
    );
    await refresh();
    return r.isSuccess;
  }

  Future<bool> installMissing() => install(state.missing);

  /// yt-dlp cần mới để theo kịp các thay đổi của YouTube.
  Future<bool> updateYtDlp() => install({ManagedTool.ytDlp});

  void clearMessages() => safeEmit(state.copyWith(error: null, notice: null));
}
