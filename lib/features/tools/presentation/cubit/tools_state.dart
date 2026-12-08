part of 'tools_cubit.dart';

class ToolsState {
  const ToolsState({
    this.missing = const {},
    this.checked = false,
    this.installing = false,
    this.progress,
    this.error,
    this.notice,
  });

  final Set<ManagedTool> missing;
  final bool checked;
  final bool installing;
  final ToolInstallProgress? progress;
  final String? error;
  final String? notice;

  bool get ready => checked && missing.isEmpty;

  /// Thanh báo ở màn hình chính chỉ hiện khi đang cài, lỗi, hoặc thiếu công cụ.
  bool get showBanner => installing || error != null || (checked && missing.isNotEmpty);

  /// Dòng mô tả việc đang làm, vd. "Đang tải ffmpeg… 42%".
  String get progressLabel {
    final pr = progress;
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

  ToolsState copyWith({
    Set<ManagedTool>? missing,
    bool? checked,
    bool? installing,
    Object? progress = keep,
    Object? error = keep,
    Object? notice = keep,
  }) => ToolsState(
    missing: missing ?? this.missing,
    checked: checked ?? this.checked,
    installing: installing ?? this.installing,
    progress: progress == keep ? this.progress : progress as ToolInstallProgress?,
    error: error == keep ? this.error : error as String?,
    notice: notice == keep ? this.notice : notice as String?,
  );
}
