import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// soft, light lavender palette.
class AppColors {
  static const bg = Color(0xFFF6F1FA); // pale lavender page
  static const surface = Color(0xFFFFFFFF); // cards / buttons
  static const accent = Color(0xFF8E6FD8); // primary purple
  static const textPrimary = Color(0xFF3D3450);
  static const textSecondary = Color(0xFF8B819E);

  /// Face-down card color. Collectible card backs re-tint this; [CardBacks]
  /// rewrites it when the player equips a design. Default is the brand violet.
  static const cardBackDefault = Color(0xFF8E6FD8);
  static Color cardBack = cardBackDefault;
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: Brightness.light,
    ).copyWith(surface: AppColors.bg),
  );
  return base.copyWith(
    textTheme: GoogleFonts.baloo2TextTheme(base.textTheme).apply(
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
