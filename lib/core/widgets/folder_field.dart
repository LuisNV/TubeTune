import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Ô hiển thị thư mục lưu + nút đổi thư mục.
class FolderField extends StatelessWidget {
  const FolderField({super.key, required this.path, required this.onChange, this.compact = false});

  final String path;
  final VoidCallback onChange;

  /// `true`: nút "Đổi" nằm bên trong ô (màn hình Cắt đoạn).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.folder_outlined, size: 18, color: AppColors.textHint),
          const SizedBox(width: 10),
          Expanded(
            child: Tooltip(
              message: path,
              child: Text(
                path,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, color: AppColors.textBody),
              ),
            ),
          ),
          if (compact)
            OutlinedButton(
              onPressed: onChange,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                side: const BorderSide(color: AppColors.border),
              ),
              child: const Text('Đổi', style: TextStyle(fontSize: 13)),
            ),
        ],
      ),
    );
    if (compact) return box;
    return LayoutBuilder(
      builder: (context, c) {
        final button = OutlinedButton(onPressed: onChange, child: const Text('Đổi thư mục'));
        if (c.maxWidth < 420) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [box, const SizedBox(height: 10), button],
          );
        }
        return Row(
          children: [
            Expanded(child: box),
            const SizedBox(width: 10),
            SizedBox(width: 140, child: button),
          ],
        );
      },
    );
  }
}
