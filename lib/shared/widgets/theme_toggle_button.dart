import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';

class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final palette = AppPalette.of(context);
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: deps.themeMode,
      builder: (context, mode, _) {
        final isDark = mode == ThemeMode.dark;
        return IconButton(
          tooltip: isDark ? 'Switch to Light Mint' : 'Switch to Dark Mode',
          onPressed: deps.toggleTheme,
          style: IconButton.styleFrom(
            backgroundColor: palette.cardBg,
            side: BorderSide(color: palette.cardBorder),
          ),
          icon: Icon(
            isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            size: 19,
          ),
        );
      },
    );
  }
}
