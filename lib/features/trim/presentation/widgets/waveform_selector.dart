import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/trim_selection.dart';
import '../../domain/entities/waveform.dart';

/// Waveform với khung chọn đoạn.
/// - Kéo tay cầm hai bên: đổi điểm đầu / cuối.
/// - Kéo phần giữa khung: dời cả đoạn, giữ nguyên độ dài (như Instagram).
/// - [fixedWindow] (nhạc chuông): bấm/kéo ở bất kỳ đâu đều dời cả khung.
class WaveformSelector extends StatefulWidget {
  const WaveformSelector({
    super.key,
    required this.waveform,
    required this.selection,
    required this.onStartChanged,
    required this.onEndChanged,
    required this.onMoved,
    this.playhead,
    this.enabled = true,
    this.fixedWindow = false,
  });

  final Waveform waveform;
  final TrimSelection selection;
  final ValueChanged<double> onStartChanged;
  final ValueChanged<double> onEndChanged;

  /// Nhận vị trí bắt đầu mới (0..1) khi dời cả khung.
  final ValueChanged<double> onMoved;
  final double? playhead;
  final bool enabled;
  final bool fixedWindow;

  @override
  State<WaveformSelector> createState() => _WaveformSelectorState();
}

enum _Mode { start, end, move }

class _WaveformSelectorState extends State<WaveformSelector> {
  static const _pad = 8.0;
  static const _handleHit = 14.0; // vùng bắt tay cầm (px)

  _Mode? _dragging;
  _Mode? _hover;

  /// Khoảng cách (tỉ lệ) từ điểm bấm tới đầu khung khi dời cả khung.
  double _grabOffset = 0;

  double _inner(double width) => width - 2 * _pad;
  double _fraction(double dx, double width) => ((dx - _pad) / _inner(width)).clamp(0.0, 1.0);
  double get _startF => widget.selection.startFraction;
  double get _endF => widget.selection.startFraction + widget.selection.lengthFraction;

  _Mode _modeAt(double dx, double width) {
    final inner = _inner(width);
    final startX = _pad + inner * _startF;
    final endX = _pad + inner * _endF;
    if ((dx - startX).abs() <= _handleHit) return _Mode.start;
    if ((dx - endX).abs() <= _handleHit) return _Mode.end;
    if (dx > startX && dx < endX) return _Mode.move;
    if (widget.fixedWindow) return _Mode.move;
    return dx < startX ? _Mode.start : _Mode.end;
  }

  void _begin(double dx, double width) {
    final f = _fraction(dx, width);
    final mode = _modeAt(dx, width);
    setState(() => _dragging = mode);
    if (mode == _Mode.move) {
      final inside = f >= _startF && f <= _endF;
      // Bấm ngoài khung (chế độ nhạc chuông): đặt khung giữa điểm bấm.
      _grabOffset = inside ? f - _startF : widget.selection.lengthFraction / 2;
    }
    _apply(f);
  }

  void _apply(double f) {
    switch (_dragging) {
      case _Mode.start:
        widget.onStartChanged(f);
      case _Mode.end:
        widget.onEndChanged(f);
      case _Mode.move:
        widget.onMoved((f - _grabOffset).clamp(0.0, 1.0));
      case null:
        break;
    }
  }

  void _end() => setState(() => _dragging = null);

  MouseCursor get _cursor {
    if (!widget.enabled) return MouseCursor.defer;
    return switch (_dragging ?? _hover) {
      _Mode.move => _dragging == _Mode.move ? SystemMouseCursors.grabbing : SystemMouseCursors.grab,
      _Mode.start || _Mode.end => SystemMouseCursors.resizeLeftRight,
      null => SystemMouseCursors.basic,
    };
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth;
        final inner = _inner(width);
        final left = _pad + inner * _startF;
        final selWidth = inner * widget.selection.lengthFraction;
        final moving = _dragging == _Mode.move;

        return MouseRegion(
          cursor: _cursor,
          onHover: (e) {
            final m = _modeAt(e.localPosition.dx, width);
            if (m != _hover) setState(() => _hover = m);
          },
          onExit: (_) => setState(() => _hover = null),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: widget.enabled ? (d) => _begin(d.localPosition.dx, width) : null,
            onHorizontalDragUpdate: widget.enabled
                ? (d) => _apply(_fraction(d.localPosition.dx, width))
                : null,
            onHorizontalDragEnd: (_) => _end(),
            onHorizontalDragCancel: _end,
            onTapDown: widget.enabled ? (d) => _begin(d.localPosition.dx, width) : null,
            onTapUp: (_) => _end(),
            onTapCancel: _end,
            child: Container(
              height: 140,
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _BarsPainter(
                        peaks: widget.waveform.peaks,
                        start: _startF,
                        end: _endF,
                        playhead: widget.playhead,
                      ),
                    ),
                  ),
                  Positioned(
                    left: left,
                    top: 0,
                    bottom: 0,
                    width: selWidth,
                    child: IgnorePointer(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: moving ? .12 : .06),
                          border: Border.all(color: AppColors.accent, width: moving ? 3 : 2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ),
                  _handle(left - 8),
                  _handle(left + selWidth - 8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _handle(double x) => Positioned(
    left: x,
    top: 47,
    child: IgnorePointer(
      child: Container(
        width: 16,
        height: 44,
        decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(6)),
        child: Center(
          child: Container(
            width: 2,
            height: 16,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .85),
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ),
      ),
    ),
  );
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({required this.peaks, required this.start, required this.end, this.playhead});

  final List<double> peaks;
  final double start;
  final double end;
  final double? playhead;

  @override
  void paint(Canvas canvas, Size size) {
    if (peaks.isEmpty) return;
    const pad = 8.0;
    const gap = 2.0;
    final inner = size.width - 2 * pad;
    final barW = ((inner - gap * (peaks.length - 1)) / peaks.length).clamp(1.0, 20.0);
    final on = Paint()..color = AppColors.accent;
    final off = Paint()..color = AppColors.borderStrong;
    final maxH = size.height - 36;

    for (var i = 0; i < peaks.length; i++) {
      final t = (i + 0.5) / peaks.length;
      final h = (24 + (maxH - 24) * peaks[i]).clamp(4.0, maxH);
      final x = pad + i * (barW + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, (size.height - h) / 2, barW, h),
        const Radius.circular(2),
      );
      canvas.drawRRect(rect, t >= start && t <= end ? on : off);
    }

    final ph = playhead;
    if (ph != null) {
      final x = pad + inner * ph;
      canvas.drawLine(
        Offset(x, 6),
        Offset(x, size.height - 6),
        Paint()
          ..color = AppColors.textPrimary
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.peaks != peaks || old.start != start || old.end != end || old.playhead != playhead;
}
