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
      child: ValueListenableBuilder<bool>(
        valueListenable: dependencies.showPerformanceOverlay,
        builder: (context, showOverlay, _) => MaterialApp(
          title: 'O21 Trader',
          debugShowCheckedModeBanner: false,
          showPerformanceOverlay: showOverlay,
          theme: AppTheme.dark(),
          home: const HomeShell(),
        ),
      ),
    );
  }
}
