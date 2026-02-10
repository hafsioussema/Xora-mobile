import 'package:flutter/material.dart';

/// Thème "PromptChain" - Dark Future Style
class AppTheme {
  // Colors - Dark Future Palette
  static const Color backgroundDark = Color(0xFF0B0B15); // Deepest dark
  static const Color cardSurface = Color(0xFF13131F); // Card background
  
  static const Color primaryColor = Color(0xFF8B5CF6); // Bright Violet
  static const Color primaryAccent = Color(0xFF6366F1); // Indigo
  static const Color secondaryColor = Color(0xFF2DD4BF); // Teal/Cyan
  
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xFF94A3B8); // Slate 400
  static const Color textTertiary = Color(0xFF64748B); // Slate 500
  
  static const Color inputFill = Color(0xFF0F0F1A);
  static const Color borderColor = Color(0xFF2D2D3F);
  
  static const Color errorColor = Color(0xFFCF6679);
  static const Color successColor = Color(0xFF10B981); // Green-500

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFF8B5CF6), // Violet
      Color(0xFF6366F1), // Indigo
    ],
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF1A1A2E),
      Color(0xFF0B0B15),
    ],
  );

  // ThemeData
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: backgroundDark,
    primaryColor: primaryColor,
    
    // Color Scheme
    colorScheme: const ColorScheme.dark(
      primary: primaryColor,
      surface: cardSurface,
      background: backgroundDark,
      error: errorColor,
    ),

    // App Bar
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
    ),

    // Input Decoration
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: inputFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryColor, width: 1.5),
      ),
      hintStyle: const TextStyle(color: textTertiary, fontSize: 14),
      labelStyle: const TextStyle(color: textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
      prefixIconColor: textTertiary,
      suffixIconColor: textTertiary,
    ),

    // Text Theme
    textTheme: const TextTheme(
      displayLarge: TextStyle(color: textPrimary, fontSize: 32, fontWeight: FontWeight.bold),
      displayMedium: TextStyle(color: textPrimary, fontSize: 28, fontWeight: FontWeight.bold),
      headlineMedium: TextStyle(color: textPrimary, fontSize: 24, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(color: textSecondary, fontSize: 16),
      bodyMedium: TextStyle(color: textSecondary, fontSize: 14),
      labelSmall: TextStyle(color: textTertiary, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.bold),
    ),
  );
}
