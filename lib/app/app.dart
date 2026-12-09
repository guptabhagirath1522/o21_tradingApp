import 'package:material_ui/material_ui.dart';

import 'app_dependencies.dart';
import 'app_scope.dart';
import 'home_shell.dart';
import 'theme.dart';

class TradingApp extends StatelessWidget {
  const TradingApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      dependencies: dependencies,
      child: ListenableBuilder(
        listenable: Listenable.merge([dependencies.showPerformanceOverlay, dependencies.themeMode]),
        builder: (context, _) => MaterialApp(
          title: 'O21 Trader',
          debugShowCheckedModeBanner: false,
          showPerformanceOverlay: dependencies.showPerformanceOverlay.value,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: dependencies.themeMode.value,
          home: const HomeShell(),
        ),
      ),
    );
  }
}
