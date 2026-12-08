import 'package:material_ui/material_ui.dart';

/// Gain / loss colours shared by every price cell.
@immutable
class MarketColors extends ThemeExtension<MarketColors> {
  const MarketColors({required this.up, required this.down, required this.muted});

  final Color up;
  final Color down;
  final Color muted;

  /// Colour for a signed quantity: positive → [up], negative → [down].
  Color forSign(int sign) => sign > 0 ? up : (sign < 0 ? down : muted);

  static MarketColors of(BuildContext context) => Theme.of(context).extension<MarketColors>()!;

  @override
  MarketColors copyWith({Color? up, Color? down, Color? muted}) =>
      MarketColors(up: up ?? this.up, down: down ?? this.down, muted: muted ?? this.muted);

  @override
  MarketColors lerp(MarketColors? other, double t) {
    if (other == null) return this;
    return MarketColors(
      up: Color.lerp(up, other.up, t)!,
      down: Color.lerp(down, other.down, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
    );
  }
}

/// Tabular figures keep digits a fixed width, so a ticking price doesn't make
/// its neighbours shuffle sideways.
const TextStyle tabularFigures = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);

abstract final class AppTheme {
  static const Color _background = Color(0xFF0D1117);
  static const Color _surface = Color(0xFF161B22);
  static const Color _outline = Color(0xFF2A313C);

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF3B82F6),
      brightness: Brightness.dark,
    ).copyWith(
      surface: _background,
      surfaceContainerLow: _surface,
      surfaceContainer: _surface,
      surfaceContainerHigh: const Color(0xFF1C222B),
      outlineVariant: _outline,
    );

    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: _background,
      dividerTheme: const DividerThemeData(color: _outline, space: 1, thickness: 1),
      appBarTheme: const AppBarTheme(
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
      ),
      cardTheme: const CardThemeData(
        color: _surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          side: BorderSide(color: _outline),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: _surface,
        height: 64,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      extensions: const [
        MarketColors(
          up: Color(0xFF22C55E),
          down: Color(0xFFEF4444),
          muted: Color(0xFF8B949E),
        ),
      ],
    );
  }
}
