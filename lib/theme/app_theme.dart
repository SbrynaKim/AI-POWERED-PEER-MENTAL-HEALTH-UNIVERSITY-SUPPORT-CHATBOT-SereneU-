import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color bgColor = Color(0xFF0F172A);
  static const Color surfaceColor = Color(0xFF1E293B);
  static const Color lightBgColor = Color(0xFFF8FAFC);
  static const Color lightSurfaceColor = Color(0xFFFFFFFF);
  static const Color surfaceColorHover = Color(0xFF334155);
  static const Color primaryColor = Color(0xFF818CF8);
  static const Color accentColor = Color(0xFF2DD4BF);
  static const Color dangerColor = Color(0xFFFB7185);
  static const Color successColor = Color(0xFF34D399);

  // Legacy Aliases for wider support
  static const Color softBlue = primaryColor;
  static const Color sageGreen = successColor;
  static const Color lavender = accentColor;
  static const Color oatmeal = Color(0xFFFAF9F7);
  static const Color warmGray = surfaceColor;
  static const Color textMain = Colors.white;

  static final ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: bgColor,
    primaryColor: primaryColor,
    textTheme: GoogleFonts.interTextTheme(
      ThemeData.dark().textTheme,
    ).apply(
      bodyColor: const Color(0xFFF1F5F9),
      displayColor: const Color(0xFFF1F5F9),
    ),
    colorScheme: const ColorScheme.dark(
      primary: primaryColor,
      secondary: accentColor,
      surface: surfaceColor,
      error: dangerColor,
      onPrimary: Colors.white,
    ),
    cardTheme: CardThemeData(
      color: surfaceColor,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    useMaterial3: true,
  );

  static final ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: lightBgColor,
    primaryColor: primaryColor,
    useMaterial3: true,
  );
}
