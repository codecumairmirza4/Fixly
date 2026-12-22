
import 'package:material_ui/material_ui.dart';

import 'router/app_router.dart';
import 'theme/app_theme.dart';

class FixlyApp extends StatelessWidget {
  final bool hasSeenOnboarding;

  const FixlyApp({
    super.key,
    required this.hasSeenOnboarding,
  });

  @override
  Widget build(BuildContext context) {
    final router = AppRouter.createRouter(
      hasSeenOnboarding: hasSeenOnboarding,
    );

    return MaterialApp.router(
      title: 'Fixly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
