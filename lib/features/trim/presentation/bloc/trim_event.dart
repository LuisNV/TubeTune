part of 'trim_bloc.dart';

sealed class TrimEvent {
  const TrimEvent();
}

// ---- tải audio & nghe thử -------------------------------------------------

/// Mở màn hình hoặc bấm "Thử lại": tải audio gốc và vẽ waveform.
final class TrimStarted extends TrimEvent {
  const TrimStarted();
}

final class TrimPlayToggled extends TrimEvent {
  const TrimPlayToggled();
}

/// Trình phát báo đang phát/dừng (nội bộ, từ stream của use case).
final class _PlayingChanged extends TrimEvent {
  const _PlayingChanged(this.playing);
  final bool playing;
}

/// Trình phát báo vị trí đầu phát (nội bộ).
final class _PositionChanged extends TrimEvent {
  const _PositionChanged(this.ms);
  final int ms;
}

// ---- chọn đoạn ----------------------------------------------------------

/// Mọi thao tác đổi khoảng chọn: cùng một luồng xử lý (giới hạn độ dài, cập nhật trình phát).
sealed class TrimSelectionEvent extends TrimEvent {
  const TrimSelectionEvent();

  /// Khoảng chọn mới tính từ khoảng chọn hiện tại.
  TrimSelection apply(TrimState state);
}

final class TrimStartNudged extends TrimSelectionEvent {
  const TrimStartNudged(this.delta);
  final int delta;
  @override
  TrimSelection apply(TrimState s) => s.selection.withStart(s.selection.start + delta);
}

final class TrimEndNudged extends TrimSelectionEvent {
  const TrimEndNudged(this.delta);
  final int delta;
  @override
  TrimSelection apply(TrimState s) => s.selection.withEnd(s.selection.end + delta);
}

/// Kéo tay cầm đầu tới vị trí [fraction] (0..1).
final class TrimStartDragged extends TrimSelectionEvent {
  const TrimStartDragged(this.fraction);
  final double fraction;
  @override
  TrimSelection apply(TrimState s) => s.selection.withStart((fraction * s.selection.total).round());
}

final class TrimEndDragged extends TrimSelectionEvent {
  const TrimEndDragged(this.fraction);
  final double fraction;
  @override
  TrimSelection apply(TrimState s) => s.selection.withEnd((fraction * s.selection.total).round());
}

/// Kéo cả khung (giữ nguyên độ dài) để bắt đầu tại [fraction].
final class TrimWindowMoved extends TrimSelectionEvent {
  const TrimWindowMoved(this.fraction);
  final double fraction;
  @override
  TrimSelection apply(TrimState s) => s.selection.moveTo((fraction * s.selection.total).round());
}

/// Gõ thời điểm bắt đầu. Kiểm tra trước bằng [TrimState.checkStartText].
final class TrimStartTyped extends TrimSelectionEvent {
  const TrimStartTyped(this.text);
  final String text;
  @override
  TrimSelection apply(TrimState s) => s.selectionForStartText(text) ?? s.selection;
}

/// Gõ thời điểm kết thúc. Kiểm tra trước bằng [TrimState.checkEndText].
final class TrimEndTyped extends TrimSelectionEvent {
  const TrimEndTyped(this.text);
  final String text;
  @override
  TrimSelection apply(TrimState s) => s.selectionForEndText(text) ?? s.selection;
}

/// Bấm một phân cảnh: chọn đúng đoạn đó.
final class TrimChapterSelected extends TrimSelectionEvent {
  const TrimChapterSelected(this.index);
  final int index;
  @override
  TrimSelection apply(TrimState s) => chapterSelection(s.selection, s.chapters[index]);
}

/// Khoảng chọn bằng đúng phân cảnh [c], giữ lựa chọn fade.
TrimSelection chapterSelection(TrimSelection current, TrimChapter c) {
  final end = c.end.clamp(1, current.total);
  return TrimSelection(
    start: c.start.clamp(0, end - TrimSelection.minLength),
    end: end,
    total: current.total,
    fadeIn: current.fadeIn,
    fadeOut: current.fadeOut,
  );
}

final class TrimFadeInChanged extends TrimSelectionEvent {
  const TrimFadeInChanged(this.value);
  final bool value;
  @override
  TrimSelection apply(TrimState s) => s.selection.withFades(fadeIn: value);
}

final class TrimFadeOutChanged extends TrimSelectionEvent {
  const TrimFadeOutChanged(this.value);
  final bool value;
  @override
  TrimSelection apply(TrimState s) => s.selection.withFades(fadeOut: value);
}

final class TrimSelectionReset extends TrimSelectionEvent {
  const TrimSelectionReset();
  @override
  TrimSelection apply(TrimState s) => s.selection.reset();
}

// ---- xuất file ----------------------------------------------------------

final class TrimFormatChanged extends TrimEvent {
  const TrimFormatChanged(this.format);
  final ExportFormat format;
}

final class TrimVideoHeightChanged extends TrimEvent {
  const TrimVideoHeightChanged(this.height);
  final int? height;
}

final class TrimFileNameChanged extends TrimEvent {
  const TrimFileNameChanged(this.name);
  final String name;
}

final class TrimDirectoryChangeRequested extends TrimEvent {
  const TrimDirectoryChangeRequested();
}

/// "Cắt & tải về máy".
final class TrimExportRequested extends TrimEvent {
  const TrimExportRequested();
}

/// "Thêm vào hàng đợi": nếu hợp lệ, state có [TrimState.outcome] để màn hình đóng lại.
final class TrimQueueRequested extends TrimEvent {
  const TrimQueueRequested();
}

final class TrimOpenLastExportRequested extends TrimEvent {
  const TrimOpenLastExportRequested();
}
