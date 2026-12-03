import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../viewmodels/tools_view_model.dart';

/// Khối trong Cài đặt: tải hoặc cập nhật yt-dlp/ffmpeg do app quản lý.
class ToolsInstallPanel extends StatelessWidget {
  const ToolsInstallPanel({super.key, this.onChanged});

  /// Gọi sau khi cài xong để nơi chứa kiểm tra lại công cụ.
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ToolsViewModel>();
    final missing = vm.missing.isNotEmpty;

    Future<void> run(Future<bool> Function() action) async {
      await action();
      onChanged?.call();
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_fix_high, size: 20, color: AppColors.accent),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Tự tải và cập nhật',
                  style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                ),
              ),
              if (!vm.installing) ...[
                OutlinedButton(onPressed: () => run(vm.updateYtDlp), child: const Text('Cập nhật yt-dlp')),
                if (missing) ...[
                  const SizedBox(width: 8),
                  FilledButton(onPressed: () => run(vm.installMissing), child: const Text('Cài còn thiếu')),
                ],
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            vm.installing
                ? vm.progressLabel
                : 'Không cần Homebrew hay cài tay: app tải bản chính thức về thư mục riêng của nó '
                      'và ưu tiên dùng bản đó. Khi YouTube lỗi, hãy thử "Cập nhật yt-dlp" trước.',
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          if (vm.installing) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: vm.progress?.fraction,
              minHeight: 4,
              backgroundColor: AppColors.track,
              color: AppColors.accent,
            ),
          ],
          if (!vm.installing && (vm.error ?? vm.notice) != null) ...[
            const SizedBox(height: 8),
            Text(
              vm.error ?? vm.notice!,
              style: TextStyle(fontSize: 13, color: vm.error != null ? AppColors.danger : AppColors.success),
            ),
          ],
        ],
      ),
    );
  }
}
