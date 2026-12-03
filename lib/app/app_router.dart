import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/navigation/routes.dart';
import '../features/download/presentation/viewmodels/download_options_view_model.dart';
import '../features/history/presentation/viewmodels/history_view_model.dart';
import '../features/history/presentation/views/history_page.dart';
import '../features/home/presentation/viewmodels/home_view_model.dart';
import '../features/home/presentation/views/home_page.dart';
import '../features/trim/domain/entities/trim_source.dart';
import '../features/trim/presentation/viewmodels/trim_view_model.dart';
import '../features/trim/presentation/views/trim_page.dart';
import '../features/video_info/presentation/viewmodels/video_info_view_model.dart';
import 'di.dart';

/// Ánh xạ route → màn hình, kèm ViewModel có vòng đời theo màn hình.
abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case Routes.trim:
        final source = settings.arguments! as TrimSource;
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider(
            create: (_) => sl<TrimViewModel>(param1: source),
            child: const TrimPage(),
          ),
        );
      case Routes.history:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider(
            create: (_) => sl<HistoryViewModel>(),
            child: const HistoryPage(),
          ),
        );
      case Routes.home:
      default:
        return MaterialPageRoute(settings: settings, builder: (_) => const _HomeRoute());
    }
  }
}

class _HomeRoute extends StatelessWidget {
  const _HomeRoute();

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => sl<VideoInfoViewModel>()),
        ChangeNotifierProvider(create: (_) => sl<DownloadOptionsViewModel>()),
        ChangeNotifierProvider(
          create: (c) => sl<HomeViewModel>(
            param1: c.read<VideoInfoViewModel>(),
            param2: c.read<DownloadOptionsViewModel>(),
          ),
        ),
      ],
      child: const HomePage(),
    );
  }
}
