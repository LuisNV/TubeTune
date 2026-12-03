import 'package:material_ui/material_ui.dart';

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.size = 14});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(fontSize: size, fontWeight: FontWeight.w600),
  );
}
