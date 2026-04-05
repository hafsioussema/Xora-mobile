import 'package:flutter/material.dart';

/// Thème "PromptChain" - Dark Future Style
class AppTheme {
  // Colors - Dark Future Palette
  static const Color backgroundDark = Color(0xFF0B0B15); // Deepest dark
  static const Color cardSurface = Color(0xFF13131F); // Card background
  
  // ─── NEON PALETTE (Matches Web) ───
  static const Color neonCyan = Color(0xFF00F0FF);
  static const Color neonPurple = Color(0xFF8B5CF6); // Violet-500
  static const Color neonMagenta = Color(0xFFFF006E);
  static const Color neonGreen = Color(0xFF00FF87);
  static const Color neonOrange = Color(0xFFFF9500);
  static const Color neonBlue = Color(0xFF3B82F6); // Blue-500
  
  // ─── LEGACY / ALIASES ───
  static const Color primaryColor = neonCyan;
  static const Color secondaryColor = neonPurple;
  static const Color errorColor = neonMagenta;
  static const Color errorRed = Color(0xFFFF4444);
  static const Color successColor = neonGreen;
  static const Color inputFill = glassBg;
  static const Color borderColor = glassBorder;
  static const Color primaryAccent = neonCyan;

  // ─── BACKGROUNDS ───
  static const Color bgPrimary = Color(0xFF050510); // Deep Space
  static const Color bgSecondary = Color(0xFF0A0A1A); // Card Surface
  static const Color bgTertiary = Color(0xFF0F0F2E);

  // ─── UTILITIES ───
  static const Color textPrimary = Color(0xFFF0F0F0);
  static const Color textSecondary = Color(0xA6F0F0F0); // 65% opacity
  static const Color textTertiary = Color(0x66F0F0F0); // 40% opacity
  
  static const Color glassBorder = Color(0x14FFFFFF); // 8% opacity White
  static const Color glassBg = Color(0x08FFFFFF); // 3% opacity White

  // ─── GRADIENTS ───
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [neonCyan, neonPurple],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [bgPrimary, bgSecondary, bgTertiary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static ThemeData get darkTheme {
    return ThemeData(
      primaryColor: bgPrimary,
      scaffoldBackgroundColor: bgPrimary,
      brightness: Brightness.dark,
      fontFamily: 'Inter',
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: textPrimary, fontSize: 32, fontWeight: FontWeight.bold),
        displayMedium: TextStyle(color: textPrimary, fontSize: 24, fontWeight: FontWeight.bold),
        displaySmall: TextStyle(color: textPrimary, fontSize: 20, fontWeight: FontWeight.bold),
        bodyLarge: TextStyle(color: textPrimary, fontSize: 16),
        bodyMedium: TextStyle(color: textSecondary, fontSize: 14),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: glassBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: glassBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: neonCyan),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: errorRed),
        ),
      ),
    );
  }
}
