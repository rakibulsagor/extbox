import 'package:material_ui/material_ui.dart';

/// Gold accent used on both themes.
const Color kGold = Color(0xFFE8C468);

class AppTheme {
  // Dark (default)
  static const Color darkBg = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkSurfaceElevated = Color(0xFF262626);
  static const Color darkOnBg = Color(0xFFEDEDED);
  static const Color darkSubtext = Color(0xFF9E9E9E);
  static const Color darkOutline = Color(0xFF2C2C2C);
  static const Color darkDanger = Color(0xFFEF5350);

  // Light
  static const Color lightBg = Color(0xFFFAFAFA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFF2F2F2);
  static const Color lightOnBg = Color(0xFF1A1A1A);
  static const Color lightSubtext = Color(0xFF616161);
  static const Color lightOutline = Color(0xFFE0E0E0);
  static const Color lightAccentText = Color(0xFF7A5C00);
  static const Color lightDanger = Color(0xFFC62828);

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: kGold,
      brightness: Brightness.dark,
    ).copyWith(
      primary: kGold,
      onPrimary: Colors.black,
      secondary: kGold,
      onSecondary: Colors.black,
      surface: darkSurface,
      onSurface: darkOnBg,
      error: darkDanger,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: darkBg,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: darkBg,
        foregroundColor: darkOnBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 56,
      ),
      cardTheme: CardThemeData(
        color: darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: darkOutline),
        ),
      ),
      dividerColor: darkOutline,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
    );
  }

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: kGold,
      brightness: Brightness.light,
    ).copyWith(
      primary: kGold,
      onPrimary: Colors.black,
      secondary: kGold,
      onSecondary: Colors.black,
      surface: lightSurface,
      onSurface: lightOnBg,
      error: lightDanger,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: lightBg,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: lightBg,
        foregroundColor: lightOnBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 56,
      ),
      cardTheme: CardThemeData(
        color: lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: lightOutline),
        ),
      ),
      dividerColor: lightOutline,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
    );
  }
}

/// Stitch typography styles.
class AppText {
  static const title = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w500,
    height: 28 / 20,
    letterSpacing: 0,
  );
  static const fileName = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 24 / 16,
    letterSpacing: 0.1,
  );
  static const fileNameMedium = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 24 / 16,
    letterSpacing: 0.1,
  );
  static const details = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 16 / 12,
    letterSpacing: 0.2,
  );
  static const detailsMedium = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 16 / 12,
    letterSpacing: 0.2,
  );
  static const mono = TextStyle(
    fontFamily: 'monospace',
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 18 / 12,
  );
}

/// Convenience theme colors matching the Stitch design tokens.
extension ExtBoxContext on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get bgColor => isDark ? AppTheme.darkBg : AppTheme.lightBg;
  Color get surfaceColor => isDark ? AppTheme.darkSurface : AppTheme.lightSurface;
  Color get surfaceElevatedColor =>
      isDark ? AppTheme.darkSurfaceElevated : AppTheme.lightSurfaceElevated;
  Color get outlineColor => isDark ? AppTheme.darkOutline : AppTheme.lightOutline;
  Color get subtextColor => isDark ? AppTheme.darkSubtext : AppTheme.lightSubtext;
  Color get onSurfaceColor => isDark ? AppTheme.darkOnBg : AppTheme.lightOnBg;
  Color get accentTextColor => isDark ? kGold : AppTheme.lightAccentText;
  Color get dangerColor => isDark ? AppTheme.darkDanger : AppTheme.lightDanger;
}
