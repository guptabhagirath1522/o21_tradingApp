import 'package:material_ui/material_ui.dart';

import 'app_dependencies.dart';

/// Makes [AppDependencies] reachable from any widget.
///
/// The services themselves never change identity, so dependents never rebuild
/// because of this widget; they listen to the individual notifiers they need.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.dependencies, required super.child});

  final AppDependencies dependencies;

  static AppDependencies of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope found in context');
    return scope!.dependencies;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => dependencies != oldWidget.dependencies;
}
