import 'package:flutter/material.dart';

class LiquidGlassTheme {
  LiquidGlassTheme._();

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: Color(0xFF0A84FF),
      secondary: Color(0xFF34C759),
      surface: Color(0xFFF2F6FC),
      error: Color(0xFFD9383A),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: Color(0xFF64D2FF),
      secondary: Color(0xFF5CE6B0),
      surface: Color(0xFF10141C),
      error: Color(0xFFFF6B6B),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
    );
  }

  static BoxDecoration backgroundDecoration(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0A0F1A),
            Color(0xFF131D2E),
            Color(0xFF0D1420),
          ],
        ),
      );
    }
    return const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFEAF3FF),
          Color(0xFFF6F9FF),
          Color(0xFFE6EFFA),
        ],
      ),
    );
  }
}
