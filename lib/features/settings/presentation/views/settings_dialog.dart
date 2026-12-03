import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/folder_field.dart';
import '../../../../core/widgets/labeled_checkbox.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/select_chip.dart';
import '../viewmodels/settings_view_model.dart';
import '../widgets/tool_path_field.dart';

/// Hộp thoại Cài đặt: thư mục lưu, bitrate mặc định, đường dẫn công cụ.
class SettingsDialog extends StatefulWidget {
  const SettingsDialog({super.key, this.toolsPanel});

  /// Khối do nơi gọi chèn vào mục Công cụ (vd. tự tải yt-dlp/ffmpeg).
  /// Nhận callback để báo dialog kiểm tra lại công cụ. Settings không cần
  /// biết feature nào cung cấp nó.
  final Widget Function(VoidCallback onToolsChanged)? toolsPanel;

  static Future<void> show(BuildContext context, {Widget Function(VoidCallback)? toolsPanel}) =>
      showDialog<void>(
        context: context,
        builder: (_) => ChangeNotifierProvider.value(
          value: context.read<SettingsViewModel>(),
          child: SettingsDialog(toolsPanel: toolsPanel),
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
    // Giá trị mặc định hiển thị dạng gợi ý mờ thay vì chữ trong ô.
    String shown(String v, String def) => v == def ? '' : v;
    _ytDlp = TextEditingController(text: shown(vm.settings.ytDlpPath, 'yt-dlp'));
    _ffmpeg = TextEditingController(text: shown(vm.settings.ffmpegPath, 'ffmpeg'));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      vm.detectBrowsers();
      vm.loadVersion();
      vm.checkTools();
    });
  }

  Future<void> _browse(TextEditingController controller) async {
    final path = await context.read<SettingsViewModel>().pickExecutable();
    if (path != null) controller.text = path;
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
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Cài đặt', style: AppTheme.display(size: 22, weight: FontWeight.w700)),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const SectionLabel('Thư mục lưu mặc định'),
              const SizedBox(height: 8),
              FolderField(path: s.saveDirectory, onChange: vm.changeSaveDirectory),
              const SizedBox(height: 16),
              const SectionLabel('Chất lượng mặc định'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final k in const [128, 192, 256, 320])
                    SelectChip(
                      label: '$k kbps',
                      selected: s.defaultBitrateKbps == k,
                      onTap: () => vm.setDefaultBitrate(k),
                    ),
                ],
              ),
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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final e in vm.browserOptions)
                    SelectChip(
                      label: vm.isBrowserInstalled(e.key) ? e.value : '${e.value} (không thấy trên máy)',
                      selected: s.cookiesFromBrowser == e.key,
                      muted: !vm.isBrowserInstalled(e.key),
                      onTap: () => vm.setCookiesBrowser(e.key),
                    ),
                ],
              ),
              const Divider(height: 32),
              const SectionLabel('Công cụ'),
              const SizedBox(height: 4),
              const Text(
                'TubeTune dùng yt-dlp và ffmpeg. Để trống để app dùng bản tự tải hoặc bản có sẵn trong máy, '
                'hoặc bấm "Chọn…" để chỉ đường dẫn.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              if (widget.toolsPanel != null) ...[
                widget.toolsPanel!(vm.checkTools),
                const SizedBox(height: 14),
              ],
              ToolPathField(
                label: 'yt-dlp',
                controller: _ytDlp,
                hint: 'yt-dlp (tự tìm trong máy)',
                status: vm.toolStatus('yt-dlp'),
                checking: vm.checking,
                onBrowse: () => _browse(_ytDlp),
              ),
              const SizedBox(height: 14),
              ToolPathField(
                label: 'ffmpeg',
                controller: _ffmpeg,
                hint: 'ffmpeg (tự tìm trong máy)',
                status: vm.toolStatus('ffmpeg'),
                checking: vm.checking,
                onBrowse: () => _browse(_ffmpeg),
              ),
              if (vm.checking) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(
                  minHeight: 3,
                  backgroundColor: AppColors.track,
                  color: AppColors.accent,
                ),
              ],
              if (vm.error != null) ...[
                const SizedBox(height: 8),
                Text(vm.error!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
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
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
