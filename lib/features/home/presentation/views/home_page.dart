import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/navigation/routes.dart';
import '../../../../core/widgets/message_listener.dart';
import '../../../../core/widgets/page_scaffold.dart';
import '../../../download/presentation/cubit/download_options_cubit.dart';
import '../../../download/presentation/widgets/download_queue_panel.dart';
import '../../../settings/presentation/views/settings_dialog.dart';
import '../../../tools/presentation/cubit/tools_cubit.dart';
import '../../../tools/presentation/widgets/tools_install_panel.dart';
import '../../../tools/presentation/widgets/tools_setup_banner.dart';
import '../../../trim/domain/entities/export_request.dart';
import '../../../video_info/presentation/cubit/video_info_cubit.dart';
import '../../../video_info/presentation/widgets/url_input_card.dart';
import '../cubit/home_cubit.dart';
import '../widgets/download_setup_card.dart';
import '../widgets/home_header.dart';

/// Màn hình chính.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _url = TextEditingController();

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _openTrim() async {
    final cubit = context.read<HomeCubit>();
    final source = await cubit.trimSource();
    if (source == null || !mounted) return;
    final outcome = await Navigator.of(context).pushNamed(Routes.trim, arguments: source);
    if (outcome is TrimOutcome) await cubit.enqueueTrim(source, outcome);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<HomeCubit>();
    final st = context.watch<HomeCubit>().state;
    final video = context.watch<VideoInfoCubit>().state;
    final actionLabel = context.select((DownloadOptionsCubit c) => c.state.actionLabel);
    final showToolsBanner = context.select((ToolsCubit c) => c.state.showBanner);

    final page = PageScaffold(
      children: [
        HomeHeader(
          onHistory: () => Navigator.of(context).pushNamed(Routes.history),
          onSettings: () => SettingsDialog.show(
            context,
            toolsPanel: (onChanged) => ToolsInstallPanel(onChanged: onChanged),
          ),
        ),
        // Chỉ thêm vào cột khi hiện, để không để lại khoảng trống.
        if (showToolsBanner) const ToolsSetupBanner(),
        UrlInputCard(
          controller: _url,
          busy: st.submitting || video.loading,
          error: video.status == VideoInfoStatus.error ? video.error : null,
          onPasted: cubit.onUrlPasted,
          onSubmit: cubit.submit,
          onChanged: cubit.onUrlChanged,
          actionLabel: actionLabel,
        ),
        TwoPane(
          breakpoint: 940,
          sideWidth: 360,
          main: DownloadSetupCard(onTrim: _openTrim),
          side: const DownloadQueuePanel(),
        ),
      ],
    );
    return MessageListener<HomeCubit, HomeState>(select: (s) => s.message, child: page);
  }
}
