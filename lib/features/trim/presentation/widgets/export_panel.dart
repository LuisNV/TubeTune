import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/folder_field.dart';
import '../../domain/entities/export_format.dart';
import '../viewmodels/trim_view_model.dart';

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
    _name = TextEditingController(text: context.read<TrimViewModel>().fileName);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TrimViewModel>();
    final ext = vm.format.extension;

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
            onChanged: vm.editFileName,
            decoration: InputDecoration(suffixText: '.$ext'),
          ),
          const SizedBox(height: 16),
          const Text('Định dạng', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final f in ExportFormat.values)
              _FormatChip(
                label: vm.labelFor(f),
                selected: vm.format == f,
                onTap: () => vm.setFormat(f),
              ),
          ]),
          const SizedBox(height: 16),
          const Text('Lưu vào', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          FolderField(path: vm.saveDirectory, onChange: vm.changeDirectory, compact: true),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(children: [
              _summary('Đoạn', '${vm.startLabel} – ${vm.endLabel}'),
              _summary('Độ dài', vm.lengthLabel),
              _summary('Dung lượng ước tính', '~${vm.sizeLabel}'),
            ]),
          ),
          if (vm.validationError != null) ...[
            const SizedBox(height: 8),
            Text(vm.validationError!, style: const TextStyle(fontSize: 13, color: AppColors.danger)),
          ],
          const SizedBox(height: 16),
          if (vm.exporting) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: vm.exportProgress,
                minHeight: 6,
                backgroundColor: AppColors.track,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 10),
          ],
          FilledButton.icon(
            onPressed: vm.isReady && !vm.exporting && vm.validationError == null ? vm.exportNow : null,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text(vm.exporting ? 'Đang cắt…' : 'Cắt & tải về máy'),
          ),
          if (vm.lastExportPath != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: vm.openLastExport,
              icon: const Icon(Icons.play_circle_outline, size: 18),
              label: const Text('Mở file vừa xuất'),
            ),
          ],
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: vm.exporting ? null : widget.onAddToQueue,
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
        child: Row(children: [
          Expanded(child: Text(k, style: const TextStyle(fontSize: 13, color: AppColors.textBody))),
          Text(
            v,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ]),
      );
}

class _FormatChip extends StatelessWidget {
  const _FormatChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.accent : AppColors.border,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected ? AppColors.textPrimary : AppColors.textBody,
            ),
          ),
        ),
      ),
    );
  }
}
