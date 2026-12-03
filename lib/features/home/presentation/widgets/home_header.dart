import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/logo_mark.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.onHistory, required this.onSettings});

  final VoidCallback onHistory;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 12,
      spacing: 16,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const LogoMark(size: 40),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  const TextSpan(
                    children: [
                      TextSpan(text: 'Tube'),
                      TextSpan(
                        text: 'Tune',
                        style: TextStyle(color: AppColors.accent),
                      ),
                    ],
                  ),
                  style: AppTheme.display(size: 20, weight: FontWeight.w700),
                ),
                const Text(
                  'Tải video YouTube, lưu thành MP3',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ],
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlinedButton(
              onPressed: onHistory,
              style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.border)),
              child: const Text('Lịch sử'),
            ),
            const SizedBox(width: 8),
            Tooltip(
              message: 'Cài đặt',
              child: SizedBox.square(
                dimension: 44,
                child: OutlinedButton(
                  onPressed: onSettings,
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: const Icon(Icons.settings_outlined, size: 18, color: AppColors.textBody),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
