import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../viewmodels/tools_view_model.dart';

/// Thanh báo ở màn hình chính khi thiếu yt-dlp/ffmpeg hoặc đang tự tải.
class ToolsSetupBanner extends StatelessWidget {
  const ToolsSetupBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ToolsViewModel>();
    if (!vm.installing && vm.error == null && (vm.ready || !vm.checked)) {
      return const SizedBox.shrink();
    }
    final failed = !vm.installing && vm.error != null;
    final names = vm.missing.map((t) => t.label).join(' và ');

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      decoration: BoxDecoration(
        color: failed ? AppColors.dangerBg : AppColors.surface,
        border: Border.all(color: failed ? AppColors.dangerBorder : AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            failed ? Icons.error_outline : Icons.download_for_offline_outlined,
            color: failed ? AppColors.danger : AppColors.accent,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  vm.installing
                      ? 'Đang cài công cụ cần thiết (chỉ một lần)'
                      : failed
                      ? 'Chưa cài được $names'
                      : 'Thiếu $names',
                  style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  vm.installing
                      ? vm.progressLabel
                      : failed
                      ? vm.error!
                      : 'TubeTune cần yt-dlp và ffmpeg để tải và cắt. App có thể tự tải về (khoảng 80 MB).',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                if (vm.installing) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: vm.progress?.fraction,
                      minHeight: 6,
                      backgroundColor: AppColors.track,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!vm.installing) ...[
            const SizedBox(width: 14),
            FilledButton(
              onPressed: vm.missing.isEmpty ? vm.clearMessages : vm.installMissing,
              child: Text(vm.missing.isEmpty ? 'Đóng' : (failed ? 'Thử lại' : 'Cài tự động')),
            ),
          ],
        ],
      ),
    );
  }
}
