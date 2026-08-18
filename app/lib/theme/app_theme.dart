import 'package:flutter/material.dart';

class AppTheme {
  // Light Mode Colors
  static const Color lightBg = Color(0xFFE0E5EC);
  static const Color lightShadowLight = Color(0xFFFFFFFF);
  static const Color lightShadowDark = Color(0xFFA3B1C6);
  static const Color lightText = Color(0xFF333333);
  static const Color lightSubText = Color(0xFF707070);
  
  // Dark Mode Colors (AMOLED)
  static const Color darkBg = Color(0xFF000000);
  static const Color darkSurface = Color(0xFF0A0A0A); // Slightly raised surface
  static const Color darkShadowLight = Color(0xFF1F1F1F); // More visible highlight
  static const Color darkShadowDark = Color(0xFF000000); // Invisible on pitch black
  static const Color darkText = Color(0xFFE0E5EC);
  static const Color darkSubText = Color(0xFFA0A0A0);

  // Accent
  static const Color accentOn = Color(0xFF00897B); // Darker Teal
  static const Color accentOff = Color(0xFF9E9E9E);

  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBg,
      primaryColor: accentOn,
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: lightText),
        bodyMedium: TextStyle(color: lightText),
        bodySmall: TextStyle(color: lightSubText),
      ),
      useMaterial3: true,
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBg,
      primaryColor: accentOn,
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: darkText),
        bodyMedium: TextStyle(color: darkText),
        bodySmall: TextStyle(color: darkSubText),
      ),
      useMaterial3: true,
    );
  }
}
