import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand Colors
  static const Color background = Color(0xFF0D0D0D);
  static const Color cardBackground = Color(0xFF151515); // Used as fallback
  static const Color accentGold = Color(0xFFD4A017);
  static const Color accentGoldDark = Color(0xFF8B1A1A);

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        primary: accentGold,
        secondary: accentGoldDark,
        surface: cardBackground,
        background: background,
      ),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        ThemeData.dark().textTheme,
      ),
    );
  }
}
