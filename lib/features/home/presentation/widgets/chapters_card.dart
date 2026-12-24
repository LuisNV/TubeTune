import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/file_name.dart';
import '../../../../core/utils/time_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../download/presentation/cubit/download_options_cubit.dart';
import '../../../video_info/domain/entities/video_info.dart';
import '../bloc/home_bloc.dart';

/// Danh sách phân cảnh của video: tick chọn rồi tải mỗi phân cảnh thành một file,
/// hoặc bấm kéo để mở màn hình Cắt đoạn với đúng phân cảnh đó.
class ChaptersCard extends StatelessWidget {
  const ChaptersCard({super.key, required this.info});

  final VideoInfo info;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<HomeBloc>();
    final st = context.watch<HomeBloc>().state;
    final ext = context.select((DownloadOptionsCubit c) => c.state.format.label);
    final chapters = info.chapters;
    final selected = st.selectedChapters;
    final allSelected = selected.length == chapters.length;
    const tabular = [FontFeature.tabularFigures()];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Phân cảnh · ${chapters.length}', style: AppTheme.display(size: 18))),
              TextButton(
                onPressed: () => bloc.add(HomeAllChaptersToggled(selected: !allSelected)),
                child: Text(allSelected ? 'Bỏ chọn tất cả' : 'Chọn tất cả'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Video này chia sẵn phân cảnh. Chọn các phân cảnh muốn tách: mỗi phân cảnh thành một file, '
            'video gốc chỉ tải một lần.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          for (final (i, c) in chapters.indexed)
            InkWell(
              onTap: () => bloc.add(HomeChapterToggled(i)),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Checkbox(value: selected.contains(i), onChanged: (_) => bloc.add(HomeChapterToggled(i))),
                    SizedBox(
                      width: 104,
                      child: Text(
                        '${formatSeconds(c.startSeconds)} – ${formatSeconds(c.endSeconds)}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          fontFeatures: tabular,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        c.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
                      ),
                    ),
                    Text(
                      formatSeconds(c.lengthSeconds),
                      style: const TextStyle(fontSize: 12, color: AppColors.textHint, fontFeatures: tabular),
                    ),
                    IconButton(
                      tooltip: 'Cắt tinh chỉnh phân cảnh này',
                      onPressed: () => bloc.add(HomeTrimRequested(chapter: i)),
                      icon: const Icon(Icons.content_cut, size: 18),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: selected.isEmpty || st.submitting
                ? null
                : () => bloc.add(const HomeChaptersSubmitted()),
            icon: const Icon(Icons.call_split_rounded, size: 18),
            label: Text(
              selected.isEmpty ? 'Chọn phân cảnh để tải' : 'Tải ${selected.length} phân cảnh ($ext)',
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Lưu trong thư mục "${sanitizeFileName(info.title)}", tên file dạng '
            '"${HomeBloc.chapterFileName(0, chapters.length, chapters.first)}".',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
