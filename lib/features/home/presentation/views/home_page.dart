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
import '../../../video_info/presentation/bloc/video_info_bloc.dart';
import '../../../video_info/presentation/widgets/url_input_card.dart';
import '../bloc/home_bloc.dart';
import '../widgets/chapters_card.dart';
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

  /// Bloc yêu cầu mở Cắt đoạn (state.trimNavigation): mở, chờ kết quả, gửi lại cho Bloc.
  Future<void> _openTrim(TrimNavigation nav) async {
    final bloc = context.read<HomeBloc>();
    final outcome = await Navigator.of(context).pushNamed(Routes.trim, arguments: nav.source);
    if (outcome is TrimOutcome) bloc.add(HomeTrimFinished(nav.source, outcome));
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<HomeBloc>();
    final st = context.watch<HomeBloc>().state;
    final video = context.watch<VideoInfoBloc>().state;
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
          onPasted: (url) => bloc.add(HomeUrlPasted(url)),
          onSubmit: () => bloc.add(const HomeSubmitted()),
          onChanged: (url) => bloc.add(HomeUrlChanged(url)),
          actionLabel: actionLabel,
        ),
        TwoPane(
          breakpoint: 940,
          sideWidth: 360,
          main: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DownloadSetupCard(onTrim: () => bloc.add(const HomeTrimRequested())),
              if (video.info case final info? when info.hasChapters) ...[
                const SizedBox(height: 20),
                ChaptersCard(info: info),
              ],
            ],
          ),
          side: const DownloadQueuePanel(),
        ),
      ],
    );
    return BlocListener<HomeBloc, HomeState>(
      listenWhen: (a, b) => b.trimNavigation != null && !identical(a.trimNavigation, b.trimNavigation),
      listener: (_, s) => _openTrim(s.trimNavigation!),
      child: MessageListener<HomeBloc, HomeState>(select: (s) => s.message, child: page),
    );
  }
}
