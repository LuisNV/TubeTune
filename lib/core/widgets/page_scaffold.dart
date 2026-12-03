import 'package:material_ui/material_ui.dart';

/// Nền xám + nội dung căn giữa tối đa 1120px như thiết kế.
class PageScaffold extends StatelessWidget {
  const PageScaffold({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0) const SizedBox(height: 20),
                    children[i],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Hai cột (chính + phụ) trên màn rộng, xếp chồng trên màn hẹp.
class TwoPane extends StatelessWidget {
  const TwoPane({
    super.key,
    required this.main,
    required this.side,
    this.breakpoint = 900,
    this.sideWidth = 360,
  });

  final Widget main;
  final Widget side;
  final double breakpoint;
  final double sideWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < breakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [main, const SizedBox(height: 20), side],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: main),
            const SizedBox(width: 20),
            SizedBox(width: sideWidth, child: side),
          ],
        );
      },
    );
  }
}
