import 'package:flutter/material.dart';

class AppTheme {
  static const Color primary = Color(0xFF152A6B);
  static const Color secondary = Color(0xFF2E5AAC);
  static const Color accent = Color(0xFF06B6D4);

  /// Lighter navy for dark mode — `primary` is too dark to read there.
  static const Color primaryDark = Color(0xFF5B7FD1);

  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);

  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Colors.white;
  static const Color lightText = Color(0xFF0F172A);

  static const Color darkBackground = Color(0xFF0F172A);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkText = Color(0xFFF8FAFC);

  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: primary,
        secondary: secondary,
        surface: lightBackground,
        error: danger,
      ),
      scaffoldBackgroundColor: lightBackground,
      useMaterial3: true,
      fontFamily: 'Helvetica',
      textTheme: ThemeData.light().textTheme.apply(
        fontFamily: 'Helvetica',
        displayColor: lightText,
        bodyColor: lightText,
      ),
      appBarTheme: const AppBarTheme(
        toolbarHeight: 80,
        backgroundColor: lightBackground,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: lightText),
        titleTextStyle: TextStyle(
          fontFamily: 'Helvetica',
          color: lightText,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: const CardThemeData(
        color: lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(24)),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: primaryDark,
        secondary: secondary,
        surface: darkBackground,
        error: danger,
      ),
      scaffoldBackgroundColor: darkBackground,
      useMaterial3: true,
      fontFamily: 'Helvetica',
      textTheme: ThemeData.dark().textTheme.apply(
        fontFamily: 'Helvetica',
        displayColor: darkText,
        bodyColor: darkText,
      ),
      appBarTheme: const AppBarTheme(
        toolbarHeight: 80,
        backgroundColor: darkBackground,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: darkText),
        titleTextStyle: TextStyle(
          fontFamily: 'Helvetica',
          color: darkText,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: const CardThemeData(
        color: darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(24)),
        ),
      ),
    );
  }
}
