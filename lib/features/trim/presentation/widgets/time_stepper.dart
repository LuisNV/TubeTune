import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Ô thời gian với nút − / + (bước 1 giây).
class TimeStepper extends StatelessWidget {
  const TimeStepper({
    super.key,
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
    required this.minusTooltip,
    required this.plusTooltip,
  });

  final String label;
  final String value;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final String minusTooltip;
  final String plusTooltip;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Row(children: [
          _btn('−', minusTooltip, onMinus),
          const SizedBox(width: 6),
          Expanded(
            child: Container(
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.borderStrong),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          _btn('+', plusTooltip, onPlus),
        ]),
      ],
    );
  }

  Widget _btn(String text, String tooltip, VoidCallback onTap) => Tooltip(
        message: tooltip,
        child: SizedBox.square(
          dimension: 44,
          child: OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(44, 44)),
            child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          ),
        ),
      );
}
