import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Nút chọn dạng viên thuốc: nền trắng, viền đỏ hồng 2px khi được chọn.
class SelectChip extends StatelessWidget {
  const SelectChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.muted = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Hiện chữ mờ (vd. lựa chọn không còn khả dụng).
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.white,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? AppColors.accent : AppColors.border, width: selected ? 2 : 1),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            height: 36,
            padding: EdgeInsets.symmetric(horizontal: selected ? 13 : 14),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: muted
                      ? AppColors.textHint
                      : selected
                      ? AppColors.textPrimary
                      : AppColors.textBody,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
