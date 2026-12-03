import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/navigation/routes.dart';
import '../../../../core/widgets/page_scaffold.dart';
import '../../../download/presentation/viewmodels/download_options_view_model.dart';
import '../../../download/presentation/widgets/download_queue_panel.dart';
import '../../../settings/presentation/views/settings_dialog.dart';
import '../../../tools/presentation/widgets/tools_install_panel.dart';
import '../../../tools/presentation/widgets/tools_setup_banner.dart';
import '../../../trim/domain/entities/export_request.dart';
import '../../../video_info/presentation/viewmodels/video_info_view_model.dart';
import '../../../video_info/presentation/widgets/url_input_card.dart';
import '../viewmodels/home_view_model.dart';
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
    final vm = context.read<HomeViewModel>();
    final source = await vm.trimSource();
    if (source == null || !mounted) return;
    final outcome = await Navigator.of(context).pushNamed(Routes.trim, arguments: source);
    if (outcome is TrimOutcome) await vm.enqueueTrim(source, outcome);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final video = context.watch<VideoInfoViewModel>();
    final options = context.watch<DownloadOptionsViewModel>();

    final message = vm.message;
    if (message != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        vm.consumeMessage();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      });
    }

    return PageScaffold(
      children: [
        HomeHeader(
          onHistory: () => Navigator.of(context).pushNamed(Routes.history),
          onSettings: () => SettingsDialog.show(
            context,
            toolsPanel: (onChanged) => ToolsInstallPanel(onChanged: onChanged),
          ),
        ),
        const ToolsSetupBanner(),
        UrlInputCard(
          controller: _url,
          busy: vm.submitting || video.status == VideoInfoStatus.loading,
          error: video.status == VideoInfoStatus.error ? video.error : null,
          onPasted: vm.onUrlPasted,
          onSubmit: vm.submit,
          onChanged: vm.onUrlChanged,
          actionLabel: options.actionLabel,
        ),
        TwoPane(
          breakpoint: 940,
          sideWidth: 360,
          main: DownloadSetupCard(onTrim: _openTrim),
          side: const DownloadQueuePanel(),
        ),
      ],
    );
  }
}
