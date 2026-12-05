
import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryPurple = Color(0xFF49345F);
  static const Color mutedPurple = Color(0xFF8064A2);
  static const Color lavender = Color(0xFFB9A2D1);
  static const Color softLavender = Color(0xFFF2ECF7);
  static const Color backgroundCream = Color(0xFFFAF8FC);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: backgroundCream,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryPurple,
        primary: primaryPurple,
        secondary: mutedPurple,
        surface: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: backgroundCream,
        foregroundColor: primaryPurple,
        elevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(12),
          ),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
