import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../presentation/ui_message.dart';

/// Hiện SnackBar mỗi khi Cubit [C] phát ra [UiMessage] mới.
class MessageListener<C extends StateStreamable<S>, S> extends StatelessWidget {
  const MessageListener({super.key, required this.select, required this.child});

  final UiMessage? Function(S state) select;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<C, S>(
      listenWhen: (a, b) => select(b) != null && !identical(select(a), select(b)),
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(select(state)!.text)));
      },
      child: child,
    );
  }
}
