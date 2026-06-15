import 'package:flutter/material.dart';

class AppColors {
  // Theme Toggle
  static bool isDark = true;

  // Backgrounds
  static Color get background => isDark ? const Color(0xFF0F141C) : const Color(0xFFF5F5F5);
  static Color get cardBackground => isDark ? const Color(0xFF1B222E) : Colors.white;
  static Color get scaffoldBackground => isDark ? const Color(0xFF0B1019) : const Color(0xFFEAEAEA);

  // Primary Colors
  static Color get primary => const Color(0xFF1d3557);
  static Color get accent => const Color(0xFF457B9D);
  static Color get strikerGlow => const Color(0xFF2E7D32);

  // Text Colors
  static Color get textPrimary => isDark ? Colors.white : Colors.black87;
  static Color get textSecondary => isDark ? Colors.white70 : Colors.black54;
  static Color get textTertiary => isDark ? Colors.white38 : Colors.black38;

  // Keypad Colors
  static Color get keypadBtnNumber => isDark ? const Color(0xFF262E3B) : const Color(0xFFE0E0E0);
  static Color get keypadBtnSpecial => isDark ? const Color(0xFF2E4172) : const Color(0xFF5C6BC0);
  static Color get keypadBtnOut => const Color(0xFFA22929);
  static Color get keypadBtnUndo => const Color(0xFFFFA000);
  static Color get keypadBtnSwap => isDark ? const Color(0xFF232B39) : const Color(0xFF8E9AAF);

  // Status Colors
  static Color get wicket => Colors.red;
  static Color get boundary => Colors.green;
  static Color get extra => Colors.orange;

  // Ball Gradients
  static List<Color> get ball0 => isDark ? [const Color(0xFF262E3B), const Color(0xFF374151)] : [const Color(0xFFE0E0E0), const Color(0xFFBDBDBD)];
  static List<Color> get ball123 => [const Color(0xFF1D976C), const Color(0xFF34A853)];
  static List<Color> get ball4 => [const Color(0xFF29B6F6), const Color(0xFF0277BD)]; // Blue
  static List<Color> get ball6 => [const Color(0xFFAB47BC), const Color(0xFF6A1B9A)]; // Purple
  static List<Color> get ballWicket => [const Color(0xFFC62828), const Color(0xFFB71C1C)];
  static List<Color> get ballExtra => [const Color(0xFF1976D2), const Color(0xFF0288D1)];
  static List<Color> get ballBye => [const Color(0xFF6A1B9A), const Color(0xFF8E24AA)];
}

// Compatibility class
class colors {
  static const Color primary = Color(0xFF1d3557);
  static const Color primaryDark = Color(0xFF457B9D);
  static const Color primaryLight = Color(0xFF6FA5C7);
  static const Color pageBackground = Color(0xFF0B1019);
}