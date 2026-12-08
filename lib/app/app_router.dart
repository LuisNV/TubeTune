import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/navigation/routes.dart';
import '../features/download/presentation/cubit/download_options_cubit.dart';
import '../features/history/presentation/cubit/history_cubit.dart';
import '../features/history/presentation/views/history_page.dart';
import '../features/home/presentation/bloc/home_bloc.dart';
import '../features/home/presentation/views/home_page.dart';
import '../features/trim/domain/entities/trim_source.dart';
import '../features/trim/presentation/bloc/trim_bloc.dart';
import '../features/trim/presentation/views/trim_page.dart';
import '../features/video_info/presentation/bloc/video_info_bloc.dart';
import 'di.dart';

/// Ánh xạ route → màn hình, kèm Bloc/Cubit có vòng đời theo màn hình
/// (BlocProvider tạo khi vào và tự `close` khi rời màn hình).
abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case Routes.trim:
        final source = settings.arguments! as TrimSource;
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => BlocProvider(
            create: (_) => sl<TrimBloc>(param1: source),
            child: const TrimPage(),
          ),
        );
      case Routes.history:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => BlocProvider(create: (_) => sl<HistoryCubit>(), child: const HistoryPage()),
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
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<VideoInfoBloc>()),
        BlocProvider(create: (_) => sl<DownloadOptionsCubit>()),
        BlocProvider(
          create: (c) =>
              sl<HomeBloc>(param1: c.read<VideoInfoBloc>(), param2: c.read<DownloadOptionsCubit>()),
        ),
      ],
      child: const HomePage(),
    );
  }
}
