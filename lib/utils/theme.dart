import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';

class AppTokens {
  final Color background;
  final Color surface;
  final Color subtle;
  final Color border;
  final Color accent;
  final Color primaryText;
  final Color secondaryText;
  final Color inputBackground;
  final Color signOutButton;

  const AppTokens({
    required this.background,
    required this.surface,
    required this.subtle,
    required this.border,
    required this.accent,
    required this.primaryText,
    required this.secondaryText,
    required this.inputBackground,
    required this.signOutButton,
  });
}

class AppTheme {
  // Brand Colors
  static const Color background = Color(0xFF0D0D0D);
  static const Color cardBackground = Color(0xFF151515); // Used as fallback
  static const Color accentGold = Color(0xFFD4A017);
  static const Color accentGoldDark = Color(0xFF8B1A1A);

  static ThemeData lightThemeForGender(String gender) {
    final normalized = gender.toLowerCase();
    final isMale = normalized == 'male';
    final pageBg = isMale ? const Color(0xFFF0F4FF) : const Color(0xFFFDF2F4);
    final primary = isMale ? const Color(0xFFC9A227) : const Color(0xFFD4A017);

    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: pageBg,
      colorScheme: ColorScheme.light(
        primary: primary,
        secondary: primary,
        surface: Colors.white,
      ),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        ThemeData.light().textTheme,
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        primary: accentGold,
        secondary: accentGoldDark,
        surface: cardBackground,
      ),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        ThemeData.dark().textTheme,
      ),
    );
  }
}

extension AppThemeContextX on BuildContext {
  bool get isLightMode => Theme.of(this).brightness == Brightness.light;

  AppTokens get appTokens {
    if (isLightMode) {
      final gender = Provider.of<ThemeController>(this, listen: false).gender;
      final isMale = gender.toLowerCase() == 'male';
      if (isMale) {
        return const AppTokens(
          background: Color(0xFFF0F4FF),
          surface: Color(0xFFFFFFFF),
          subtle: Color(0xFFE8EEF8),
          border: Color(0xFFD0DBF0),
          accent: Color(0xFFC9A227),
          primaryText: Color(0xFF1E3A5F),
          secondaryText: Color(0xFF4A6785),
          inputBackground: Color(0xFFE8EEF8),
          signOutButton: Color(0xFF1E3A5F),
        );
      } else {
        return const AppTokens(
          background: Color(0xFFFDF2F4),
          surface: Color(0xFFFFFFFF),
          subtle: Color(0xFFF9E6E9),
          border: Color(0xFFEFD0D6),
          accent: Color(0xFFD4A017),
          primaryText: Color(0xFF4A1828),
          secondaryText: Color(0xFF8A4F5E),
          inputBackground: Color(0xFFF9E6E9),
          signOutButton: Color(0xFF4A1828),
        );
      }
    }

    return const AppTokens(
      background: Color(0xFF0D0D0D),
      surface: Color(0xFF1A1A1A),
      subtle: Color(0xFF1F1F1F),
      border: Color(0x33FFFFFF),
      accent: AppTheme.accentGold,
      primaryText: Colors.white,
      secondaryText: Color(0x99FFFFFF),
      inputBackground: Color(0xFF1F1F1F),
      signOutButton: Color(0xFF1F1F1F),
    );
  }
}
