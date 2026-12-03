import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/audio_quality.dart';

/// Lưới 3 ô chọn chất lượng âm thanh.
class QualitySelector extends StatelessWidget {
  const QualitySelector({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<AudioQuality> options;
  final AudioQuality selected;
  final ValueChanged<AudioQuality> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: _tile(options[i])),
        ],
      ],
    );
  }

  Widget _tile(AudioQuality q) {
    final on = q.kbps == selected.kbps;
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
          onTap: () => onSelected(q),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(q.label, style: AppTheme.display(size: 18)),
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
