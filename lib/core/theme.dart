import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Color Palette (strict per spec)
  static const Color primaryBg     = Color(0xFF0D1B2A);
  static const Color cardSurface   = Color(0xFF1A2D42);
  static const Color accentGreen   = Color(0xFF00C896);
  static const Color accentBlue    = Color(0xFF4FC3F7);
  static const Color accentOrange  = Color(0xFFFFB347);
  static const Color accentRed     = Color(0xFFFF4C4C);
  static const Color textPrimary   = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA0AEC0);
  static const Color cardBorder    = Color(0xFF243B55);
  static const Color overlayDark   = Color(0xFF0A1628);

  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: primaryBg,
      colorScheme: ColorScheme.dark(
        primary: accentGreen,
        secondary: accentBlue,
        surface: cardSurface,
        background: primaryBg,
        error: accentRed,
        onPrimary: Colors.black,
        onSecondary: Colors.white,
        onSurface: textPrimary,
        onBackground: textPrimary,
      ),
      textTheme: GoogleFonts.outfitTextTheme(
        const TextTheme(
          displayLarge:  TextStyle(color: textPrimary, fontWeight: FontWeight.w700),
          displayMedium: TextStyle(color: textPrimary, fontWeight: FontWeight.w700),
          displaySmall:  TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
          headlineLarge: TextStyle(color: textPrimary, fontWeight: FontWeight.w700),
          headlineMedium:TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
          headlineSmall: TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
          titleLarge:    TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
          titleMedium:   TextStyle(color: textPrimary, fontWeight: FontWeight.w500),
          titleSmall:    TextStyle(color: textSecondary, fontWeight: FontWeight.w500),
          bodyLarge:     TextStyle(color: textPrimary),
          bodyMedium:    TextStyle(color: textSecondary),
          bodySmall:     TextStyle(color: textSecondary),
          labelLarge:    TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
        ),
      ),
      cardTheme: CardThemeData(
        color: cardSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: cardBorder, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentGreen,
          foregroundColor: Colors.black,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accentGreen,
          side: const BorderSide(color: accentGreen, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: accentGreen, width: 2),
        ),
        labelStyle: const TextStyle(color: textSecondary),
        hintStyle: const TextStyle(color: textSecondary),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardSurface,
        labelStyle: const TextStyle(color: textPrimary),
        side: const BorderSide(color: cardBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      dividerTheme: const DividerThemeData(color: cardBorder, thickness: 1),
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryBg,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: textPrimary),
      ),
    );
  }

  // Grade color helper
  static Color gradeColor(String grade) {
    switch (grade.toUpperCase()) {
      case 'A': return accentGreen;
      case 'B': return accentBlue;
      case 'C': return accentOrange;
      case 'D': return accentOrange;
      default:  return accentRed;
    }
  }

  // Score color helper
  static Color scoreColor(double score) {
    if (score >= 80) return accentGreen;
    if (score >= 60) return accentOrange;
    return accentRed;
  }

  // Credit score color helper
  static Color creditScoreColor(int score) {
    if (score >= 800) return accentGreen;
    if (score >= 700) return accentBlue;
    if (score >= 600) return accentOrange;
    return accentRed;
  }

  // Risk color helper
  static Color riskColor(String risk) {
    switch (risk.toUpperCase()) {
      case 'LOW':    return accentGreen;
      case 'MEDIUM': return accentOrange;
      default:       return accentRed;
    }
  }
}
