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
      appBarTheme: const AppBarTheme(
        backgroundColor: darkBg,
        foregroundColor: darkOnBg,
        elevation: 0,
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
      appBarTheme: const AppBarTheme(
        backgroundColor: lightBg,
        foregroundColor: lightOnBg,
        elevation: 0,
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
    );
  }
}
