import 'package:material_ui/material_ui.dart';


@immutable
class MarketColors extends ThemeExtension<MarketColors> {
  const MarketColors({required this.up, required this.down, required this.muted});

  final Color up;
  final Color down;
  final Color muted;

  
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

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.isDark,
    required this.pageBg,
    required this.cardBg,
    required this.cardBorder,
    required this.heroBg,
    required this.heroFg,
    required this.heroMuted,
    required this.accent,
    required this.onAccent,
    required this.pillBg,
    required this.navBg,
    required this.navInactive,
    required this.chartGrid,
    required this.tooltipBg,
    required this.tooltipFg,
  });

  final bool isDark;
  final Color pageBg;
  final Color cardBg;
  final Color cardBorder;
  final Color heroBg;
  final Color heroFg;
  final Color heroMuted;
  final Color accent;
  final Color onAccent;
  final Color pillBg;
  final Color navBg;
  final Color navInactive;
  final Color chartGrid;
  final Color tooltipBg;
  final Color tooltipFg;

  static AppPalette of(BuildContext context) => Theme.of(context).extension<AppPalette>()!;

  @override
  AppPalette copyWith({
    bool? isDark,
    Color? pageBg,
    Color? cardBg,
    Color? cardBorder,
    Color? heroBg,
    Color? heroFg,
    Color? heroMuted,
    Color? accent,
    Color? onAccent,
    Color? pillBg,
    Color? navBg,
    Color? navInactive,
    Color? chartGrid,
    Color? tooltipBg,
    Color? tooltipFg,
  }) =>
      AppPalette(
        isDark: isDark ?? this.isDark,
        pageBg: pageBg ?? this.pageBg,
        cardBg: cardBg ?? this.cardBg,
        cardBorder: cardBorder ?? this.cardBorder,
        heroBg: heroBg ?? this.heroBg,
        heroFg: heroFg ?? this.heroFg,
        heroMuted: heroMuted ?? this.heroMuted,
        accent: accent ?? this.accent,
        onAccent: onAccent ?? this.onAccent,
        pillBg: pillBg ?? this.pillBg,
        navBg: navBg ?? this.navBg,
        navInactive: navInactive ?? this.navInactive,
        chartGrid: chartGrid ?? this.chartGrid,
        tooltipBg: tooltipBg ?? this.tooltipBg,
        tooltipFg: tooltipFg ?? this.tooltipFg,
      );

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      pageBg: Color.lerp(pageBg, other.pageBg, t)!,
      cardBg: Color.lerp(cardBg, other.cardBg, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      heroBg: Color.lerp(heroBg, other.heroBg, t)!,
      heroFg: Color.lerp(heroFg, other.heroFg, t)!,
      heroMuted: Color.lerp(heroMuted, other.heroMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      pillBg: Color.lerp(pillBg, other.pillBg, t)!,
      navBg: Color.lerp(navBg, other.navBg, t)!,
      navInactive: Color.lerp(navInactive, other.navInactive, t)!,
      chartGrid: Color.lerp(chartGrid, other.chartGrid, t)!,
      tooltipBg: Color.lerp(tooltipBg, other.tooltipBg, t)!,
      tooltipFg: Color.lerp(tooltipFg, other.tooltipFg, t)!,
    );
  }
}



const TextStyle tabularFigures = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);

abstract final class AppTheme {
  static const Color _mintPage = Color(0xFFE7F5EF);
  static const Color _mintCard = Color(0xFFFFFFFF);
  static const Color _mintBorder = Color(0xFFD2E8DF);
  static const Color _mintHero = Color(0xFF101618);
  static const Color _mintAccent = Color(0xFF16D66B);
  static const Color _mintPill = Color(0xFFD6EDE3);
  static const Color _mintText = Color(0xFF101816);
  static const Color _mintMuted = Color(0xFF5D726B);

  static const Color _darkPage = Color(0xFF0E1016);
  static const Color _darkCard = Color(0xFF171A23);
  static const Color _darkBorder = Color(0xFF262B38);
  static const Color _darkHero = Color(0xFF1C202B);
  static const Color _darkAccent = Color(0xFF1AD973);
  static const Color _darkPill = Color(0xFF212633);
  static const Color _darkMuted = Color(0xFF8C94A6);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: _mintAccent,
      brightness: Brightness.light,
    ).copyWith(
      primary: const Color(0xFF0E9F52),
      onPrimary: Colors.white,
      surface: _mintPage,
      surfaceContainerLowest: _mintCard,
      surfaceContainerLow: _mintCard,
      surfaceContainer: const Color(0xFFF3FAF7),
      surfaceContainerHigh: _mintPill,
      onSurface: _mintText,
      onSurfaceVariant: _mintMuted,
      outlineVariant: _mintBorder,
      error: const Color(0xFFDC2626),
      errorContainer: const Color(0xFFFEE2E2),
      onErrorContainer: const Color(0xFF7F1D1D),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: _mintPage,
      dividerTheme: const DividerThemeData(color: _mintBorder, space: 1, thickness: 1),
      appBarTheme: const AppBarTheme(
        backgroundColor: _mintPage,
        foregroundColor: _mintText,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: _mintText,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: const CardThemeData(
        color: _mintCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          side: BorderSide(color: _mintBorder),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: _mintCard,
        selectedColor: _mintHero,
        labelStyle: const TextStyle(color: _mintText, fontWeight: FontWeight.w600, fontSize: 13),
        secondaryLabelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
        side: const BorderSide(color: _mintBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: _mintHero,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _mintText,
          side: const BorderSide(color: _mintBorder),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: _mintHero,
        foregroundColor: _mintAccent,
        shape: StadiumBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _mintHero,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: _mintCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: _mintCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      extensions: const [
        MarketColors(
          up: Color(0xFF0E9F52),
          down: Color(0xFFE11D48),
          muted: _mintMuted,
        ),
        AppPalette(
          isDark: false,
          pageBg: _mintPage,
          cardBg: _mintCard,
          cardBorder: _mintBorder,
          heroBg: _mintHero,
          heroFg: Colors.white,
          heroMuted: Color(0xFF9EB0AA),
          accent: _mintAccent,
          onAccent: _mintHero,
          pillBg: _mintPill,
          navBg: _mintHero,
          navInactive: Color(0xFF8FA39C),
          chartGrid: Color(0xFFE1EFE9),
          tooltipBg: _mintHero,
          tooltipFg: Colors.white,
        ),
      ],
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: _darkAccent,
      brightness: Brightness.dark,
    ).copyWith(
      primary: _darkAccent,
      onPrimary: const Color(0xFF08140D),
      surface: _darkPage,
      surfaceContainerLowest: const Color(0xFF12151C),
      surfaceContainerLow: _darkCard,
      surfaceContainer: _darkCard,
      surfaceContainerHigh: _darkPill,
      onSurface: const Color(0xFFF3F5F9),
      onSurfaceVariant: _darkMuted,
      outlineVariant: _darkBorder,
      error: const Color(0xFFF87171),
      errorContainer: const Color(0xFF451A22),
      onErrorContainer: const Color(0xFFFECACA),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: _darkPage,
      dividerTheme: const DividerThemeData(color: _darkBorder, space: 1, thickness: 1),
      appBarTheme: const AppBarTheme(
        backgroundColor: _darkPage,
        foregroundColor: Color(0xFFF3F5F9),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Color(0xFFF3F5F9),
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: const CardThemeData(
        color: _darkCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          side: BorderSide(color: _darkBorder),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: _darkCard,
        selectedColor: _darkAccent.withValues(alpha: 0.18),
        labelStyle: const TextStyle(color: Color(0xFFF3F5F9), fontWeight: FontWeight.w600, fontSize: 13),
        side: const BorderSide(color: _darkBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: _darkAccent,
          foregroundColor: const Color(0xFF06160D),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFF3F5F9),
          side: const BorderSide(color: _darkBorder),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: _darkAccent,
        foregroundColor: Color(0xFF06160D),
        shape: StadiumBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF232836),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: _darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: _darkCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      extensions: const [
        MarketColors(
          up: Color(0xFF22C55E),
          down: Color(0xFFEF4444),
          muted: _darkMuted,
        ),
        AppPalette(
          isDark: true,
          pageBg: _darkPage,
          cardBg: _darkCard,
          cardBorder: _darkBorder,
          heroBg: _darkHero,
          heroFg: Color(0xFFF3F5F9),
          heroMuted: _darkMuted,
          accent: _darkAccent,
          onAccent: Color(0xFF06160D),
          pillBg: _darkPill,
          navBg: Color(0xFF181C26),
          navInactive: _darkMuted,
          chartGrid: Color(0xFF232836),
          tooltipBg: Color(0xFF0D1017),
          tooltipFg: Color(0xFFF3F5F9),
        ),
      ],
    );
  }
}
