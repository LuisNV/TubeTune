import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';

/// Thẻ "Link video hoặc playlist" với nút Dán và nút hành động chính.
class UrlInputCard extends StatelessWidget {
  const UrlInputCard({
    super.key,
    required this.controller,
    required this.onSubmit,
    required this.onPasted,
    this.onChanged,
    this.busy = false,
    this.error,
    this.actionLabel = 'Tải MP3',
  });

  final TextEditingController controller;
  final VoidCallback onSubmit;
  final ValueChanged<String> onPasted;
  final ValueChanged<String>? onChanged;
  final bool busy;
  final String? error;
  final String actionLabel;

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text == null || text.isEmpty) return;
    controller.text = text;
    onPasted(text);
  }

  @override
  Widget build(BuildContext context) {
    final input = Container(
      height: 52,
      padding: const EdgeInsets.only(left: 14, right: 9),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        border: Border.all(color: error != null ? AppColors.accentDark : AppColors.borderStrong, width: 1.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.link, size: 18, color: AppColors.textHint),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.url,
              onSubmitted: (_) => onSubmit(),
              onChanged: onChanged,
              style: const TextStyle(fontSize: 15),
              decoration: const InputDecoration(
                hintText: 'https://www.youtube.com/watch?v=...',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isCollapsed: true,
              ),
            ),
          ),
          OutlinedButton(
            onPressed: _paste,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Dán', style: TextStyle(fontSize: 13, color: AppColors.textBody)),
          ),
        ],
      ),
    );

    final button = FilledButton.icon(
      onPressed: busy ? null : onSubmit,
      icon: busy
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : const Icon(Icons.download_rounded, size: 18),
      label: Text(actionLabel),
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Link video hoặc playlist', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, c) {
              if (c.maxWidth < 600) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [input, const SizedBox(height: 10), button],
                );
              }
              return Row(
                children: [
                  Expanded(child: input),
                  const SizedBox(width: 10),
                  SizedBox(width: 180, child: button),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Text(
            error ?? 'Hỗ trợ link video, Shorts và playlist. Chỉ tải nội dung bạn có quyền sử dụng.',
            style: TextStyle(fontSize: 13, color: error != null ? AppColors.danger : AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
