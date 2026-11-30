import 'package:flutter/material.dart';

class AppColors {
  static const cream = Color(0xFFFBF6EC);
  static const navy = Color(0xFF14283C);
  static const forest = Color(0xFF2F5D45);
  static const gold = Color(0xFFC9A24B);
  static const emergency = Color(0xFFB3261E);
}

ThemeData buildTheme({bool highContrast = false, Brightness brightness = Brightness.light}) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.forest,
    brightness: brightness,
    error: AppColors.emergency,
  );
  final fg = dark ? Colors.white : (highContrast ? Colors.black : AppColors.navy);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? const Color(0xFF101820) : AppColors.cream,
    textTheme: TextTheme(
      headlineMedium: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: fg),
      titleLarge: TextStyle(fontSize: 26, fontWeight: FontWeight.w600, color: fg),
      bodyLarge: TextStyle(fontSize: 24, height: 1.4, color: fg),
      bodyMedium: TextStyle(fontSize: 20, height: 1.4, color: fg),
      labelLarge: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 64),
        textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(height: 80),
  );
}
