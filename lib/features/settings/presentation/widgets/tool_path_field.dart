import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/tool_status.dart';

/// Ô nhập đường dẫn công cụ: nhãn phía trên, ô nhập + nút "Chọn…",
/// và dòng trạng thái kiểm tra ngay bên dưới.
class ToolPathField extends StatelessWidget {
  const ToolPathField({
    super.key,
    required this.label,
    required this.controller,
    required this.hint,
    required this.onBrowse,
    this.status,
    this.checking = false,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final VoidCallback onBrowse;
  final ToolStatus? status;
  final bool checking;

  @override
  Widget build(BuildContext context) {
    final s = status;
    final ok = s?.available ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                style: const TextStyle(
                  fontSize: 14,
                  fontFamily: 'Menlo',
                  fontFamilyFallback: ['Consolas', 'DejaVu Sans Mono', 'monospace'],
                ),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: const TextStyle(fontSize: 14, color: AppColors.textHint, fontFamily: 'Inter'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  prefixIcon: const Icon(Icons.terminal_rounded, size: 18),
                  prefixIconConstraints: const BoxConstraints(minWidth: 40),
                  suffixIcon: checking || s == null
                      ? null
                      : Tooltip(
                          message: ok ? 'Đã tìm thấy' : 'Không tìm thấy',
                          child: Icon(
                            ok ? Icons.check_circle_rounded : Icons.error_rounded,
                            size: 18,
                            color: ok ? AppColors.success : AppColors.accentDark,
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(onPressed: onBrowse, child: const Text('Chọn…')),
          ],
        ),
        if (s != null && !checking) ...[
          const SizedBox(height: 6),
          Text(
            ok
                ? _shortVersion(s)
                : (s.error?.isNotEmpty == true ? 'Không chạy được: ${s.error}' : 'Không tìm thấy'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: ok ? AppColors.textSecondary : AppColors.danger),
          ),
        ],
      ],
    );
  }

  /// "ffmpeg version 9.1 Copyright (c) …" → "Phiên bản 9.1".
  static String _shortVersion(ToolStatus s) {
    final v = s.version ?? '';
    final m = RegExp(r'version\s+(\S+)').firstMatch(v);
    return 'Phiên bản ${m?.group(1) ?? v}';
  }
}
