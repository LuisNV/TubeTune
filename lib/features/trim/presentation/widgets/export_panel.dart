import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/folder_field.dart';
import '../../../../core/widgets/select_chip.dart';
import '../../domain/entities/export_format.dart';
import '../bloc/trim_bloc.dart';

/// Panel "Xuất file" bên phải màn hình Cắt đoạn.
class ExportPanel extends StatefulWidget {
  const ExportPanel({super.key, required this.onAddToQueue});

  final VoidCallback onAddToQueue;

  @override
  State<ExportPanel> createState() => _ExportPanelState();
}

class _ExportPanelState extends State<ExportPanel> {
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: context.read<TrimBloc>().state.fileName);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<TrimBloc>();
    final st = context.watch<TrimBloc>().state;
    final ext = st.format.extension;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Xuất file', style: AppTheme.display(size: 18)),
          const SizedBox(height: 16),
          const Text('Tên file', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: _name,
            onChanged: (v) => bloc.add(TrimFileNameChanged(v)),
            decoration: InputDecoration(suffixText: '.$ext'),
          ),
          const SizedBox(height: 16),
          const Text('Định dạng', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in ExportFormat.values)
                SelectChip(
                  label: st.labelFor(f),
                  selected: st.format == f,
                  onTap: () => bloc.add(TrimFormatChanged(f)),
                ),
            ],
          ),
          if (st.format.isVideo) ...[
            const SizedBox(height: 16),
            const Text('Chất lượng video', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final h in TrimState.videoHeights)
                  SelectChip(
                    label: TrimState.videoHeightLabel(h),
                    selected: st.videoHeight == h,
                    onTap: () => bloc.add(TrimVideoHeightChanged(h)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          const Text('Lưu vào', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          FolderField(
            path: st.saveDirectory,
            onChange: () => bloc.add(const TrimDirectoryChangeRequested()),
            compact: true,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                _summary('Đoạn', '${st.startLabel} – ${st.endLabel}'),
                _summary('Độ dài', st.lengthLabel),
                _summary('Dung lượng ước tính', '~${st.sizeLabel}'),
              ],
            ),
          ),
          if (st.validationError != null) ...[
            const SizedBox(height: 8),
            Text(st.validationError!, style: const TextStyle(fontSize: 13, color: AppColors.danger)),
          ],
          const SizedBox(height: 16),
          if (st.exporting) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: st.exportProgress,
                minHeight: 6,
                backgroundColor: AppColors.track,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (st.format.isVideo && !st.exporting) ...[
            const Text(
              'Video sẽ được tải về rồi cắt, có thể mất vài phút tuỳ độ dài và chất lượng.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
          ],
          FilledButton.icon(
            onPressed: st.isReady && !st.exporting && st.validationError == null
                ? () => bloc.add(const TrimExportRequested())
                : null,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text(
              st.exporting ? (st.format.isVideo ? 'Đang tải & cắt video…' : 'Đang cắt…') : 'Cắt & tải về máy',
            ),
          ),
          if (st.lastExportPath != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => bloc.add(const TrimOpenLastExportRequested()),
              icon: const Icon(Icons.play_circle_outline, size: 18),
              label: const Text('Mở file vừa xuất'),
            ),
          ],
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: st.exporting ? null : widget.onAddToQueue,
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Thêm vào hàng đợi'),
          ),
        ],
      ),
    );
  }

  Widget _summary(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Expanded(
          child: Text(k, style: const TextStyle(fontSize: 13, color: AppColors.textBody)),
        ),
        Text(
          v,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}
