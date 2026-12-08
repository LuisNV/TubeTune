import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../cubit/tools_cubit.dart';

/// Khối trong Cài đặt: tải hoặc cập nhật yt-dlp/ffmpeg do app quản lý.
class ToolsInstallPanel extends StatelessWidget {
  const ToolsInstallPanel({super.key, this.onChanged});

  /// Gọi sau khi cài xong để nơi chứa kiểm tra lại công cụ.
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ToolsCubit>();
    final st = context.watch<ToolsCubit>().state;
    final missing = st.missing.isNotEmpty;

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
              if (!st.installing) ...[
                OutlinedButton(onPressed: () => run(cubit.updateYtDlp), child: const Text('Cập nhật yt-dlp')),
                if (missing) ...[
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => run(cubit.installMissing),
                    child: const Text('Cài còn thiếu'),
                  ),
                ],
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            st.installing
                ? st.progressLabel
                : 'Không cần Homebrew hay cài tay: app tải bản chính thức về thư mục riêng của nó '
                      'và ưu tiên dùng bản đó. Khi YouTube lỗi, hãy thử "Cập nhật yt-dlp" trước.',
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          if (st.installing) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: st.progress?.fraction,
              minHeight: 4,
              backgroundColor: AppColors.track,
              color: AppColors.accent,
            ),
          ],
          if (!st.installing && (st.error ?? st.notice) != null) ...[
            const SizedBox(height: 8),
            Text(
              st.error ?? st.notice!,
              style: TextStyle(fontSize: 13, color: st.error != null ? AppColors.danger : AppColors.success),
            ),
          ],
        ],
      ),
    );
  }
}
