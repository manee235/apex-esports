import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier<ThemeMode>(ThemeMode.system);

  // Dark Theme Gaming Palette (Deep Tech Blue / Obsidian)
  static const Color darkBg = Color(0xFF0A0E1A);
  static const Color darkSurface = Color(0xFF121727);
  static const Color darkSurfaceCard = Color(0xFF1A1F36);
  static const Color darkAccentPink = Color(0xFF00C6FF); // Tech cyan
  static const Color darkAccentCyan = Color(0xFF0052FF); // Deep sports blue
  static const Color darkAccentGreen = Color(0xFF00FF87); // Neon green
  static const Color darkTextPrimary = Colors.white;
  static const Color darkTextSecondary = Color(0xFF8F9BB3);

  // Light Theme Gaming Palette (Sleek Tech)
  static const Color lightBg = Color(0xFFF4F7FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceCard = Color(0xFFEDF2F7);
  static const Color lightAccentBlue = Color(0xFF0052FF);
  static const Color lightAccentPurple = Color(0xFF6C00FF);
  static const Color lightAccentGreen = Color(0xFF00A86B);
  static const Color lightTextPrimary = Color(0xFF1A1A2E);
  static const Color lightTextSecondary = Color(0xFF5E657D);

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBg,
      primaryColor: darkAccentCyan,
      colorScheme: const ColorScheme.dark(
        primary: darkAccentCyan,
        secondary: darkAccentPink,
        surface: darkSurface,
        onPrimary: Colors.black,
        onSecondary: Colors.white,
        onSurface: darkTextPrimary,
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.poppins(fontSize: 32, fontWeight: FontWeight.bold, color: darkTextPrimary, letterSpacing: 1.2),
        displayMedium: GoogleFonts.poppins(fontSize: 26, fontWeight: FontWeight.bold, color: darkTextPrimary, letterSpacing: 1.0),
        titleLarge: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: darkTextPrimary),
        titleMedium: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600, color: darkTextPrimary),
        bodyLarge: GoogleFonts.poppins(fontSize: 16, color: darkTextPrimary, height: 1.4),
        bodyMedium: GoogleFonts.poppins(fontSize: 14, color: darkTextSecondary, height: 1.3),
        bodySmall: GoogleFonts.poppins(fontSize: 12, color: darkTextSecondary),
        labelLarge: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.bold, color: darkAccentCyan),
      ),
      cardTheme: CardThemeData(
        color: darkSurfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0x1BFFFFFF), width: 1),
        ),
      ),
      dividerColor: const Color(0x15FFFFFF),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBg,
      primaryColor: lightAccentBlue,
      colorScheme: const ColorScheme.light(
        primary: lightAccentBlue,
        secondary: lightAccentPurple,
        surface: lightSurface,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: lightTextPrimary,
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.poppins(fontSize: 32, fontWeight: FontWeight.bold, color: lightTextPrimary, letterSpacing: 1.2),
        displayMedium: GoogleFonts.poppins(fontSize: 26, fontWeight: FontWeight.bold, color: lightTextPrimary, letterSpacing: 1.0),
        titleLarge: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: lightTextPrimary),
        titleMedium: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600, color: lightTextPrimary),
        bodyLarge: GoogleFonts.poppins(fontSize: 16, color: lightTextPrimary, height: 1.4),
        bodyMedium: GoogleFonts.poppins(fontSize: 14, color: lightTextSecondary, height: 1.3),
        bodySmall: GoogleFonts.poppins(fontSize: 12, color: lightTextSecondary),
        labelLarge: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.bold, color: lightAccentBlue),
      ),
      cardTheme: CardThemeData(
        color: lightSurface,
        elevation: 2,
        shadowColor: const Color(0x0A000000),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
      ),
      dividerColor: const Color(0xFFE2E8F0),
    );
  }
}
