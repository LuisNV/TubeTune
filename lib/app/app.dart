import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/navigation/routes.dart';
import '../core/theme/app_theme.dart';
import '../features/download/presentation/cubit/download_queue_cubit.dart';
import '../features/settings/presentation/cubit/settings_cubit.dart';
import '../features/tools/presentation/cubit/tools_cubit.dart';
import 'app_router.dart';
import 'di.dart';

class TubeTuneApp extends StatelessWidget {
  const TubeTuneApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Cubit sống suốt vòng đời ứng dụng (dùng ở nhiều màn hình). Dùng `.value`
    // vì get_it giữ chúng; BlocProvider sẽ không tự đóng.
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: sl<SettingsCubit>()),
        BlocProvider.value(value: sl<DownloadQueueCubit>()),
        BlocProvider.value(value: sl<ToolsCubit>()),
      ],
      child: MaterialApp(
        title: 'TubeTune',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        initialRoute: Routes.home,
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    );
  }
}
