import 'package:material_ui/material_ui.dart';

/// Turnpike signage green, boardwalk neon, diner chrome.
class JerseyColors {
  static const Color parkwayGreen = Color(0xFF0B6B3A);
  static const Color parkwayGreenDark = Color(0xFF064526);
  static const Color signYellow = Color(0xFFF5C518);
  static const Color neonPink = Color(0xFFFF3D8A);
  static const Color neonCyan = Color(0xFF3DE0FF);
  static const Color dinerChrome = Color(0xFFD9DEE7);
  static const Color asphalt = Color(0xFF121417);
  static const Color booth = Color(0xFF1C2128);
  static const Color tomato = Color(0xFFC4452D);
}

ThemeData jerseyTheme() {
  const scheme = ColorScheme.dark(
    primary: JerseyColors.parkwayGreen,
    onPrimary: Colors.white,
    secondary: JerseyColors.signYellow,
    onSecondary: Color(0xFF1A1400),
    tertiary: JerseyColors.neonPink,
    surface: JerseyColors.booth,
    onSurface: JerseyColors.dinerChrome,
    error: JerseyColors.tomato,
    onError: Colors.white,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: JerseyColors.asphalt,
    appBarTheme: const AppBarTheme(
      backgroundColor: JerseyColors.parkwayGreenDark,
      foregroundColor: JerseyColors.signYellow,
      centerTitle: true,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: JerseyColors.signYellow,
        fontWeight: FontWeight.w800,
        fontSize: 20,
        letterSpacing: 0.4,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: JerseyColors.booth,
      indicatorColor: JerseyColors.parkwayGreen,
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
      ),
    ),
    cardTheme: CardThemeData(
      color: JerseyColors.booth,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFF2C333C)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: JerseyColors.parkwayGreen,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: JerseyColors.parkwayGreenDark,
      contentTextStyle: TextStyle(color: Colors.white),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF171B20),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}
