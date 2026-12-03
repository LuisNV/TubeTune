import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/navigation/routes.dart';
import '../core/theme/app_theme.dart';
import '../features/download/presentation/viewmodels/download_queue_view_model.dart';
import '../features/settings/presentation/viewmodels/settings_view_model.dart';
import '../features/tools/presentation/viewmodels/tools_view_model.dart';
import 'app_router.dart';
import 'di.dart';

class TubeTuneApp extends StatelessWidget {
  const TubeTuneApp({super.key});

  @override
  Widget build(BuildContext context) {
    // ViewModel sống suốt vòng đời ứng dụng (dùng ở nhiều màn hình).
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: sl<SettingsViewModel>()),
        ChangeNotifierProvider.value(value: sl<DownloadQueueViewModel>()),
        ChangeNotifierProvider.value(value: sl<ToolsViewModel>()),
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
