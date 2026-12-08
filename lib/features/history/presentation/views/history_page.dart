import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/message_listener.dart';
import '../../../../core/widgets/page_scaffold.dart';
import '../../domain/entities/history_entry.dart';
import '../cubit/history_cubit.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<HistoryCubit>().load());
  }

  Future<void> _confirmClear(HistoryCubit cubit) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Xoá toàn bộ lịch sử?'),
        content: const Text('Chỉ xoá danh sách, các file đã tải vẫn được giữ nguyên.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Huỷ')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Xoá')),
        ],
      ),
    );
    if (ok == true) await cubit.clear();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<HistoryCubit>();
    final st = context.watch<HistoryCubit>().state;

    final page = PageScaffold(
      children: [
        Row(
          children: [
            Tooltip(
              message: 'Quay lại',
              child: SizedBox.square(
                dimension: 44,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: const Icon(Icons.chevron_left, size: 22),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Lịch sử', style: AppTheme.display(size: 22, weight: FontWeight.w700)),
            ),
            TextButton(
              onPressed: st.isEmpty ? null : () => _confirmClear(cubit),
              child: const Text('Xoá lịch sử'),
            ),
          ],
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                onChanged: cubit.search,
                decoration: const InputDecoration(
                  hintText: 'Tìm theo tên…',
                  prefixIcon: Icon(Icons.search, size: 18),
                ),
              ),
              const SizedBox(height: 14),
              if (st.entries.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Text(
                    'Chưa có file nào.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              for (final e in st.entries) _tile(cubit, e),
            ],
          ),
        ),
      ],
    );
    return MessageListener<HistoryCubit, HistoryState>(select: (s) => s.message, child: page);
  }

  Widget _tile(HistoryCubit cubit, HistoryEntry e) {
    final exists = cubit.fileExists(e);
    final d = e.createdAt;
    final date =
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            e.isClip ? Icons.content_cut : (e.isVideo ? Icons.movie_outlined : Icons.music_note_outlined),
            size: 20,
            color: exists ? AppColors.textBody : AppColors.textHint,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
                Text(
                  exists
                      ? '$date · ${e.displayQuality} · ${e.filePath}'
                      : '$date · File đã bị xoá hoặc di chuyển',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          if (exists) ...[
            IconButton(
              tooltip: 'Mở thư mục chứa file',
              onPressed: () => cubit.reveal(e),
              icon: const Icon(Icons.folder_open_outlined, size: 18),
            ),
            OutlinedButton(
              onPressed: () => cubit.open(e),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36)),
              child: const Text('Mở', style: TextStyle(fontSize: 13)),
            ),
          ],
          IconButton(
            tooltip: 'Xoá khỏi lịch sử',
            onPressed: () => cubit.remove(e),
            icon: const Icon(Icons.close, size: 18),
          ),
        ],
      ),
    );
  }
}
