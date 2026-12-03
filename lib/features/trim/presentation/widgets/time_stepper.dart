import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Ô thời gian: gõ trực tiếp (`1:05`, `65`, `1:02:05`) hoặc bấm − / + (bước 1 giây).
class TimeStepper extends StatefulWidget {
  const TimeStepper({
    super.key,
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
    required this.onSubmitted,
    required this.minusTooltip,
    required this.plusTooltip,
  });

  final String label;

  /// Giá trị hiện tại đã định dạng (vd. `1:05`).
  final String value;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  /// Nhận chữ người dùng gõ; trả về thông báo lỗi hoặc `null` nếu hợp lệ.
  final String? Function(String text) onSubmitted;
  final String minusTooltip;
  final String plusTooltip;

  @override
  State<TimeStepper> createState() => _TimeStepperState();
}

class _TimeStepperState extends State<TimeStepper> {
  late final TextEditingController _controller = TextEditingController(text: widget.value);
  final _focus = FocusNode();
  String? _error;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus) {
        _controller.selection = TextSelection(baseOffset: 0, extentOffset: _controller.text.length);
      } else {
        _commit();
      }
    });
  }

  @override
  void didUpdateWidget(TimeStepper old) {
    super.didUpdateWidget(old);
    // Đồng bộ khi giá trị đổi từ nơi khác (kéo waveform, nút − / +).
    if (!_focus.hasFocus && _controller.text != widget.value) _controller.text = widget.value;
  }

  void _commit() {
    final text = _controller.text.trim();
    if (text == widget.value) {
      if (_error != null) setState(() => _error = null);
      return;
    }
    final err = widget.onSubmitted(text);
    setState(() => _error = err);
    if (err != null) _controller.text = widget.value;
  }

  void _step(VoidCallback action) {
    setState(() => _error = null);
    _focus.unfocus();
    action();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = _error != null ? AppColors.accentDark : AppColors.borderStrong;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Row(
          children: [
            _btn('−', widget.minusTooltip, () => _step(widget.onMinus)),
            const SizedBox(width: 6),
            Expanded(
              child: Tooltip(
                message: 'Gõ thời gian, vd. 1:05 rồi nhấn Enter',
                waitDuration: const Duration(milliseconds: 600),
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.datetime,
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9:]'))],
                  onSubmitted: (_) => _commit(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            _btn('+', widget.plusTooltip, () => _step(widget.onPlus)),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 4),
          Text(_error!, style: const TextStyle(fontSize: 12, color: AppColors.danger)),
        ],
      ],
    );
  }

  Widget _btn(String text, String tooltip, VoidCallback onTap) => Tooltip(
    message: tooltip,
    child: SizedBox.square(
      dimension: 44,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(44, 44)),
        child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
      ),
    ),
  );
}
