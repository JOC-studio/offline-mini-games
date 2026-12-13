import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// dark, techy "night ops" palette.
class AppColors {
  static const bg = Color(0xFF0F1722); // page
  static const surface = Color(0xFF1B2736); // cards / dialogs
  static const boardBg = Color(0xFF141E2C); // board frame
  static const cellHidden = Color(0xFF1E2B3D); // raised, unrevealed tile
  static const cellRevealed = Color(0xFF223349); // sunken, revealed tile

  /// The accent is skin-dependent (see [Skins]); [accentDefault] is the base
  /// "Aqua" cyan. [Skins] rewrites [accent] when the player equips a skin.
  static const accentDefault = Color(0xFF38C6D9);
  static Color accent = accentDefault;

  static const danger = Color(0xFFE0534A); // exploded mine
  static const textPrimary = Color(0xFFE8EFF6);
  static const textSecondary = Color(0xFF8496AC);

  /// Classic minesweeper number colors (index = count - 1), tuned so they
  /// stay legible on the dark board. 7 is the classic black, inverted to
  /// near-white for the dark theme.
  static const numbers = <Color>[
    Color(0xFF54A3FF), // 1 blue
    Color(0xFF5FC46E), // 2 green
    Color(0xFFEF5F55), // 3 red
    Color(0xFF9B7BE0), // 4 dark purple
    Color(0xFFC08B5C), // 5 brown
    Color(0xFF3FC8C0), // 6 cyan
    Color(0xFFF2F6FA), // 7 black (inverted for dark theme)
    Color(0xFF9AA7B8), // 8 gray
  ];
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: Brightness.dark,
    ).copyWith(surface: AppColors.bg),
  );
  return base.copyWith(
    textTheme: GoogleFonts.spaceGroteskTextTheme(base.textTheme).apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      elevation: 0,
      centerTitle: false,
    ),
  );
}
