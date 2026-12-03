import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Logo TubeTune: chữ T ghép từ các thanh sóng âm trên nền bo góc.
/// Vẽ bằng code (cùng hình học với `assets/logo/tubetune.svg`) nên nét ở mọi cỡ.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 40, this.color = AppColors.accent});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'TubeTune',
      image: true,
      child: CustomPaint(size: Size.square(size), painter: _LogoPainter(color)),
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.color);
  final Color color;

  static const _bars = [
    Rect.fromLTWH(17, 27, 9, 12),
    Rect.fromLTWH(30, 22, 9, 22),
    Rect.fromLTWH(43, 17, 14, 66),
    Rect.fromLTWH(61, 22, 9, 22),
    Rect.fromLTWH(74, 27, 9, 12),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 100, 100), const Radius.circular(22)),
      Paint()..color = color,
    );
    final white = Paint()..color = Colors.white;
    for (final r in _bars) {
      canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(r.width / 2)), white);
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.color != color;
}
