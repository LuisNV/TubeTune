import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/message_listener.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/entities/download_task.dart';
import '../cubit/download_queue_cubit.dart';

/// Panel "Hàng đợi" bên phải màn hình chính.
class DownloadQueuePanel extends StatelessWidget {
  const DownloadQueuePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DownloadQueueCubit>();
    final st = context.watch<DownloadQueueCubit>().state;

    final card = AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Hàng đợi', style: AppTheme.display(size: 18))),
              TextButton(
                onPressed: st.hasFinished ? cubit.clearFinished : null,
                child: const Text('Xoá đã xong'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (st.tasks.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Chưa có gì trong hàng đợi.\nDán link và bấm nút Tải để bắt đầu.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ),
          for (final t in st.tasks) ...[QueueItemTile(task: t, cubit: cubit), const SizedBox(height: 14)],
        ],
      ),
    );
    return MessageListener<DownloadQueueCubit, DownloadQueueState>(select: (s) => s.message, child: card);
  }
}

class QueueItemTile extends StatelessWidget {
  const QueueItemTile({super.key, required this.task, required this.cubit});

  final DownloadTask task;
  final DownloadQueueCubit cubit;

  String get _quality => task.request.qualityLabel;

  @override
  Widget build(BuildContext context) {
    return switch (task.status) {
      DownloadStatus.completed => _resultRow(
        icon: Icons.check_circle_outline,
        iconColor: AppColors.success,
        title: task.request.displayName,
        subtitle: 'Xong · $_quality',
        action: _smallButton('Mở', () => cubit.open(task)),
        secondary: IconButton(
          tooltip: 'Mở thư mục chứa file',
          onPressed: () => cubit.reveal(task),
          icon: const Icon(Icons.folder_open_outlined, size: 18),
        ),
      ),
      DownloadStatus.failed => _resultRow(
        icon: Icons.error_outline,
        iconColor: AppColors.accentDark,
        title: task.request.title,
        subtitle: 'Lỗi: ${task.error ?? 'không rõ'}',
        subtitleColor: AppColors.danger,
        danger: true,
        action: _smallButton('Thử lại', () => cubit.retry(task.id), danger: true),
        secondary: IconButton(
          tooltip: 'Xoá khỏi hàng đợi',
          onPressed: () => cubit.remove(task.id),
          icon: const Icon(Icons.close, size: 18, color: AppColors.danger),
        ),
      ),
      DownloadStatus.cancelled => _resultRow(
        icon: Icons.block,
        iconColor: AppColors.textHint,
        title: task.request.displayName,
        subtitle: 'Đã huỷ',
        action: _smallButton('Thử lại', () => cubit.retry(task.id)),
      ),
      _ => _progressCard(),
    };
  }

  Widget _progressCard() {
    final pct = (task.progress * 100).round();
    final label = switch (task.status) {
      DownloadStatus.queued => 'Đang chờ',
      DownloadStatus.converting => 'Đang chuyển đổi',
      _ => 'Đang tải',
    };
    final clip = task.request.clip != null ? ' · cắt đoạn' : '';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  task.request.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
              Text('$pct%', style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: task.status == DownloadStatus.queued ? 0 : task.progress,
              minHeight: 6,
              backgroundColor: AppColors.track,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$label · $_quality$clip',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ),
              InkWell(
                onTap: () => cubit.cancel(task.id),
                borderRadius: BorderRadius.circular(6),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text('Huỷ', style: TextStyle(fontSize: 12, color: AppColors.accentDark)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _resultRow({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Widget action,
    Widget? secondary,
    Color subtitleColor = AppColors.textSecondary,
    bool danger = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: danger ? AppColors.dangerBg : null,
        border: Border.all(color: danger ? AppColors.dangerBorder : AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: subtitleColor),
                ),
              ],
            ),
          ),
          if (secondary != null) secondary,
          action,
        ],
      ),
    );
  }

  Widget _smallButton(String text, VoidCallback onTap, {bool danger = false}) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        foregroundColor: danger ? AppColors.danger : AppColors.textPrimary,
        side: BorderSide(color: danger ? AppColors.dangerBorder : AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(text, style: const TextStyle(fontSize: 13)),
    );
  }
}
