import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/folder_field.dart';
import '../../../../core/widgets/labeled_checkbox.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/select_chip.dart';
import '../../../download/domain/entities/audio_quality.dart';
import '../../../download/presentation/cubit/download_options_cubit.dart';
import '../../../download/presentation/widgets/quality_selector.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../video_info/presentation/cubit/video_info_cubit.dart';
import '../../../video_info/presentation/widgets/video_thumbnail.dart';

/// Thẻ lớn bên trái: Xem trước + Chất lượng + Lưu vào.
class DownloadSetupCard extends StatefulWidget {
  const DownloadSetupCard({super.key, required this.onTrim});

  final VoidCallback onTrim;

  @override
  State<DownloadSetupCard> createState() => _DownloadSetupCardState();
}

class _DownloadSetupCardState extends State<DownloadSetupCard> {
  final _fileName = TextEditingController();
  int _syncedVersion = -1;

  @override
  void dispose() {
    _fileName.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final video = context.watch<VideoInfoCubit>().state;
    final optionsCubit = context.read<DownloadOptionsCubit>();
    final options = context.watch<DownloadOptionsCubit>().state;
    final settingsCubit = context.read<SettingsCubit>();
    final saveDirectory = context.select((SettingsCubit c) => c.state.settings.saveDirectory);

    if (_syncedVersion != options.fileNameVersion) {
      _syncedVersion = options.fileNameVersion;
      _fileName.text = options.fileName;
    }

    final info = video.info;
    final loading = video.status == VideoInfoStatus.loading;
    final title = info?.title ?? (loading ? 'Đang lấy thông tin…' : 'Tên video sẽ hiện ở đây');
    final channel = info == null
        ? (loading ? '' : 'Dán link ở trên để xem trước')
        : info.isPlaylist
        ? 'Playlist · ${info.entries.length} video${info.channel.isNotEmpty ? ' · ${info.channel}' : ''}'
        : info.channel;

    final preview = LayoutBuilder(
      builder: (context, c) {
        final thumb = VideoThumbnail(
          url: info?.thumbnailUrl ?? (info?.isPlaylist == true ? info?.entries.first.thumbnailUrl : null),
          durationSeconds: info?.durationSeconds,
          badge: info?.isPlaylist == true ? '${info!.entries.length} video' : null,
          loading: loading,
        );
        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'XEM TRƯỚC',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
                letterSpacing: .7,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.display(
                size: 20,
                color: info == null ? AppColors.textHint : AppColors.textPrimary,
              ).copyWith(height: 1.3),
            ),
            if (channel.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(channel, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
            ],
            const SizedBox(height: 12),
            const SectionLabel('Tên file', size: 13),
            const SizedBox(height: 6),
            TextField(
              controller: _fileName,
              enabled: info != null && !info.isPlaylist,
              onChanged: optionsCubit.editFileName,
              decoration: InputDecoration(
                suffixText: '.${options.format.extension}',
                hintText: info?.isPlaylist == true ? 'Dùng tên từng video' : null,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: info != null && !info.isPlaylist ? widget.onTrim : null,
              icon: const Icon(Icons.content_cut, size: 18),
              label: const Text('Cắt đoạn trước khi tải'),
            ),
          ],
        );
        if (c.maxWidth < 520) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [thumb, const SizedBox(height: 16), details],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            thumb,
            const SizedBox(width: 16),
            Expanded(child: details),
          ],
        );
      },
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          preview,
          const SizedBox(height: 18),
          const SectionLabel('Định dạng'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SelectChip(
                label: 'MP3 · chỉ âm thanh',
                selected: !options.isVideo,
                onTap: () => optionsCubit.selectFormat(MediaFormat.mp3),
              ),
              SelectChip(
                label: 'MP4 · video',
                selected: options.isVideo,
                onTap: () => optionsCubit.selectFormat(MediaFormat.mp4),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SectionLabel(options.isVideo ? 'Chất lượng video' : 'Chất lượng âm thanh'),
          const SizedBox(height: 10),
          if (options.isVideo)
            QualitySelector(
              options: [for (final q in DownloadOptionsState.videoQualities) QualityOption(q.label, q.note)],
              selectedIndex: DownloadOptionsState.videoQualities.indexOf(options.videoQuality),
              onSelected: (i) => optionsCubit.selectVideoQuality(DownloadOptionsState.videoQualities[i]),
            )
          else
            QualitySelector(
              options: [for (final q in DownloadOptionsState.qualities) QualityOption(q.label, q.note)],
              selectedIndex: DownloadOptionsState.qualities.indexWhere((q) => q.kbps == options.quality.kbps),
              onSelected: (i) => optionsCubit.selectQuality(DownloadOptionsState.qualities[i]),
            ),
          const SizedBox(height: 18),
          const SectionLabel('Lưu vào'),
          const SizedBox(height: 10),
          FolderField(path: saveDirectory, onChange: settingsCubit.changeSaveDirectory),
          const SizedBox(height: 4),
          LabeledCheckbox(
            value: options.embedMetadata,
            label: 'Gắn ảnh bìa và thông tin (tên, kênh) vào file ${options.format.label}',
            onChanged: optionsCubit.setEmbedMetadata,
          ),
        ],
      ),
    );
  }
}
