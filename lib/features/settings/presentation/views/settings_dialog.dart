import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/folder_field.dart';
import '../../../../core/widgets/labeled_checkbox.dart';
import '../../../../core/widgets/section_label.dart';
import '../viewmodels/settings_view_model.dart';

/// Hộp thoại Cài đặt: thư mục lưu, bitrate mặc định, đường dẫn công cụ.
class SettingsDialog extends StatefulWidget {
  const SettingsDialog({super.key});

  static Future<void> show(BuildContext context) => showDialog<void>(
        context: context,
        builder: (_) => ChangeNotifierProvider.value(
          value: context.read<SettingsViewModel>(),
          child: const SettingsDialog(),
        ),
      );

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late final TextEditingController _ytDlp;
  late final TextEditingController _ffmpeg;

  @override
  void initState() {
    super.initState();
    final vm = context.read<SettingsViewModel>();
    _ytDlp = TextEditingController(text: vm.settings.ytDlpPath);
    _ffmpeg = TextEditingController(text: vm.settings.ffmpegPath);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      vm.detectBrowsers();
      vm.loadVersion();
      vm.checkTools();
    });
  }

  @override
  void dispose() {
    _ytDlp.dispose();
    _ffmpeg.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SettingsViewModel>();
    final s = vm.settings;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(child: Text('Cài đặt', style: AppTheme.display(size: 22, weight: FontWeight.w700))),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ]),
              const SizedBox(height: 16),
              const SectionLabel('Thư mục lưu mặc định'),
              const SizedBox(height: 8),
              FolderField(path: s.saveDirectory, onChange: vm.changeSaveDirectory),
              const SizedBox(height: 16),
              const SectionLabel('Chất lượng mặc định'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in const [128, 192, 256, 320])
                  ChoiceChip(
                    label: Text('$k kbps'),
                    selected: s.defaultBitrateKbps == k,
                    onSelected: (_) => vm.setDefaultBitrate(k),
                  ),
              ]),
              const SizedBox(height: 8),
              LabeledCheckbox(
                value: s.embedMetadata,
                label: 'Gắn ảnh bìa và thông tin bài vào file',
                onChanged: vm.setEmbedMetadata,
              ),
              const Divider(height: 32),
              const SectionLabel('Dùng đăng nhập YouTube từ trình duyệt'),
              const SizedBox(height: 4),
              const Text(
                'Khi YouTube báo "Sign in to confirm you\'re not a bot", chọn trình duyệt bạn đã đăng nhập '
                'YouTube. yt-dlp sẽ đọc cookies của trình duyệt đó (chỉ trên máy bạn). '
                'Safari trên macOS cần cấp quyền Full Disk Access cho app.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final e in vm.browserOptions)
                  ChoiceChip(
                    label: Text(vm.isBrowserInstalled(e.key) ? e.value : '${e.value} (không thấy trên máy)'),
                    selected: s.cookiesFromBrowser == e.key,
                    onSelected: (_) => vm.setCookiesBrowser(e.key),
                  ),
              ]),
              const Divider(height: 32),
              const SectionLabel('Công cụ'),
              const SizedBox(height: 4),
              const Text(
                'TubeTune dùng yt-dlp và ffmpeg. Để trống để dùng bản trong PATH.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(controller: _ytDlp, decoration: const InputDecoration(labelText: 'Đường dẫn yt-dlp')),
              const SizedBox(height: 10),
              TextField(controller: _ffmpeg, decoration: const InputDecoration(labelText: 'Đường dẫn ffmpeg')),
              const SizedBox(height: 12),
              if (vm.checking) const LinearProgressIndicator(),
              for (final t in vm.tools)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(children: [
                    Icon(
                      t.available ? Icons.check_circle_outline : Icons.error_outline,
                      size: 18,
                      color: t.available ? AppColors.success : AppColors.accentDark,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t.available ? '${t.name}: ${t.version}' : '${t.name}: không tìm thấy',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ]),
                ),
              if (vm.error != null) ...[
                const SizedBox(height: 8),
                Text(vm.error!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
              ],
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: Text(
                    vm.version.isEmpty ? '' : 'TubeTune phiên bản ${vm.version}',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(140, 44)),
                  onPressed: () => vm.saveToolPaths(ytDlp: _ytDlp.text, ffmpeg: _ffmpeg.text),
                  child: const Text('Lưu & kiểm tra'),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
