import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Một ô trong bộ chọn chất lượng.
class QualityOption {
  const QualityOption(this.label, this.note);
  final String label;
  final String note;
}

/// Hàng ô chọn chất lượng (âm thanh hoặc video).
class QualitySelector extends StatelessWidget {
  const QualitySelector({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<QualityOption> options;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        // Màn hẹp: 2 cột để chữ không bị cắt.
        final perRow = c.maxWidth < 520 && options.length > 3 ? 2 : options.length;
        final rows = <List<int>>[];
        for (var i = 0; i < options.length; i += perRow) {
          rows.add([for (var j = i; j < (i + perRow).clamp(0, options.length); j++) j]);
        }
        return Column(
          children: [
            for (var r = 0; r < rows.length; r++) ...[
              if (r > 0) const SizedBox(height: 10),
              Row(
                children: [
                  for (var k = 0; k < perRow; k++) ...[
                    if (k > 0) const SizedBox(width: 10),
                    Expanded(child: k < rows[r].length ? _tile(rows[r][k]) : const SizedBox.shrink()),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _tile(int index) {
    final q = options[index];
    final on = index == selectedIndex;
    return Semantics(
      selected: on,
      button: true,
      child: Material(
        color: on ? Colors.white : AppColors.surfaceMuted,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: on ? AppColors.accent : AppColors.border, width: on ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => onSelected(index),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    q.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.display(size: 18),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    q.note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
