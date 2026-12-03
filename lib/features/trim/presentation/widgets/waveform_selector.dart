import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/trim_selection.dart';
import '../../domain/entities/waveform.dart';

/// Waveform với khung chọn đoạn; kéo hai tay cầm để đổi điểm đầu/cuối.
class WaveformSelector extends StatefulWidget {
  const WaveformSelector({
    super.key,
    required this.waveform,
    required this.selection,
    required this.onStartChanged,
    required this.onEndChanged,
    this.playhead,
    this.enabled = true,
  });

  final Waveform waveform;
  final TrimSelection selection;
  final ValueChanged<double> onStartChanged;
  final ValueChanged<double> onEndChanged;
  final double? playhead;
  final bool enabled;

  @override
  State<WaveformSelector> createState() => _WaveformSelectorState();
}

enum _Handle { start, end }

class _WaveformSelectorState extends State<WaveformSelector> {
  static const _pad = 8.0;
  _Handle? _dragging;

  double _fraction(double dx, double width) => ((dx - _pad) / (width - 2 * _pad)).clamp(0.0, 1.0);

  void _begin(double dx, double width) {
    final f = _fraction(dx, width);
    final s = widget.selection.startFraction;
    final e = s + widget.selection.lengthFraction;
    _dragging = (f - s).abs() <= (f - e).abs() ? _Handle.start : _Handle.end;
    _apply(f);
  }

  void _apply(double f) {
    if (_dragging == _Handle.start) {
      widget.onStartChanged(f);
    } else if (_dragging == _Handle.end) {
      widget.onEndChanged(f);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final width = c.maxWidth;
      final inner = width - 2 * _pad;
      final left = _pad + inner * widget.selection.startFraction;
      final selWidth = inner * widget.selection.lengthFraction;

      return MouseRegion(
        cursor: widget.enabled ? SystemMouseCursors.resizeLeftRight : MouseCursor.defer,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: widget.enabled ? (d) => _begin(d.localPosition.dx, width) : null,
          onHorizontalDragUpdate:
              widget.enabled ? (d) => _apply(_fraction(d.localPosition.dx, width)) : null,
          onHorizontalDragEnd: (_) => _dragging = null,
          onTapDown: widget.enabled ? (d) => _begin(d.localPosition.dx, width) : null,
          onTapUp: (_) => _dragging = null,
          child: Container(
            height: 140,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _BarsPainter(
                    peaks: widget.waveform.peaks,
                    start: widget.selection.startFraction,
                    end: widget.selection.startFraction + widget.selection.lengthFraction,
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
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: .06),
                      border: Border.all(color: AppColors.accent, width: 2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
              _handle(left - 8),
              _handle(left + selWidth - 8),
            ]),
          ),
        ),
      );
    });
  }

  Widget _handle(double x) => Positioned(
        left: x,
        top: 47,
        child: IgnorePointer(
          child: Container(
            width: 16,
            height: 44,
            decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(6)),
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
