import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  const AppThemeTokens({
    required this.pageBackground,
    required this.surface,
    required this.inputBackground,
    required this.primaryText,
    required this.secondaryText,
    required this.accent,
    required this.border,
    required this.signOutButton,
  });

  final Color pageBackground;
  final Color surface;
  final Color inputBackground;
  final Color primaryText;
  final Color secondaryText;
  final Color accent;
  final Color border;
  final Color signOutButton;

  @override
  ThemeExtension<AppThemeTokens> copyWith({
    Color? pageBackground,
    Color? surface,
    Color? inputBackground,
    Color? primaryText,
    Color? secondaryText,
    Color? accent,
    Color? border,
    Color? signOutButton,
  }) {
    return AppThemeTokens(
      pageBackground: pageBackground ?? this.pageBackground,
      surface: surface ?? this.surface,
      inputBackground: inputBackground ?? this.inputBackground,
      primaryText: primaryText ?? this.primaryText,
      secondaryText: secondaryText ?? this.secondaryText,
      accent: accent ?? this.accent,
      border: border ?? this.border,
      signOutButton: signOutButton ?? this.signOutButton,
    );
  }

  @override
  ThemeExtension<AppThemeTokens> lerp(
    covariant ThemeExtension<AppThemeTokens>? other,
    double t,
  ) {
    if (other is! AppThemeTokens) {
      return this;
    }
    return AppThemeTokens(
      pageBackground: Color.lerp(pageBackground, other.pageBackground, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      inputBackground: Color.lerp(inputBackground, other.inputBackground, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      border: Color.lerp(border, other.border, t)!,
      signOutButton: Color.lerp(signOutButton, other.signOutButton, t)!,
    );
  }
}

class AppTheme {
  static const Color background = Color(0xFF0D0D0D);
  static const Color cardBackground = Color(0xFF151515);
  static const Color accentGold = Color(0xFFD4A017);
  static const Color accentGoldDark = Color(0xFF8B1A1A);

  static const AppThemeTokens maleLightTokens = AppThemeTokens(
    pageBackground: Color(0xFFF0F4FF),
    surface: Color(0xFFFFFFFF),
    inputBackground: Color(0xFFE8EEF8),
    primaryText: Color(0xFF1E3A5F),
    secondaryText: Color(0xFF4A6785),
    accent: Color(0xFFC9A227),
    border: Color(0xFFD0DBF0),
    signOutButton: Color(0xFF1E3A5F),
  );

  static const AppThemeTokens femaleLightTokens = AppThemeTokens(
    pageBackground: Color(0xFFFDF2F4),
    surface: Color(0xFFFFFFFF),
    inputBackground: Color(0xFFF9E6E9),
    primaryText: Color(0xFF4A1828),
    secondaryText: Color(0xFF8A4F5E),
    accent: Color(0xFFD4A017),
    border: Color(0xFFEFD0D6),
    signOutButton: Color(0xFF4A1828),
  );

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
      extensions: const <ThemeExtension<dynamic>>[
        femaleLightTokens,
      ],
    );
  }

  static ThemeData lightThemeForGender(String gender) {
    final tokens = gender.toLowerCase() == 'male'
        ? maleLightTokens
        : femaleLightTokens;

    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: tokens.pageBackground,
      colorScheme: ColorScheme.light(
        primary: tokens.accent,
        secondary: accentGoldDark,
        surface: tokens.surface,
        background: tokens.pageBackground,
      ),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        ThemeData.light().textTheme,
      ),
      extensions: <ThemeExtension<dynamic>>[tokens],
    );
  }
}

extension AppThemeX on BuildContext {
  AppThemeTokens get appTokens {
    return Theme.of(this).extension<AppThemeTokens>() ?? AppTheme.femaleLightTokens;
  }

  bool get isLightMode => Theme.of(this).brightness == Brightness.light;
}
