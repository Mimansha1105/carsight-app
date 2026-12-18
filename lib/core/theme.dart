import 'package:material_ui/material_ui.dart';

class AppColors {
  static const bg = Color(0xFF0E1214);
  static const card = Color(0xFF1A2024);
  static const accent = Color(0xFF4BA82E); // emerald green
  static const accentBright = Color(0xFF78FAAE);
  static const warn = Color(0xFFFFB020);
  static const crit = Color(0xFFE5484D);
  static const muted = Color(0xFF8A949B);
}

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.accent,
      surface: AppColors.bg,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xFF141A1D),
      indicatorColor: AppColors.accent.withValues(alpha: 0.25),
      labelTextStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
      ),
    ),
    fontFamily: 'Roboto',
  );
}