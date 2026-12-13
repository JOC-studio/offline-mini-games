import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// warm, light "wood block" palette.
class AppColors {
  static const bg = Color(0xFFF4ECDD); // warm page
  static const surface = Color(0xFFFFFFFF); // cards / buttons
  static const boardBg = Color(0xFFD8C4A0); // board frame (tan)
  static const slotEmpty = Color(0xFFEADCC0); // empty cell
  static const accent = Color(0xFFCC6B49); // terracotta
  static const textPrimary = Color(0xFF4A3F30);
  static const textSecondary = Color(0xFF8A7B63);

  /// Vibrant, harmonious block colors.
  static const blocks = <Color>[
    Color(0xFFE7614E), // red
    Color(0xFFF2934B), // orange
    Color(0xFFF3C244), // yellow
    Color(0xFF69B267), // green
    Color(0xFF4C9FD1), // blue
    Color(0xFF8E77CF), // purple
    Color(0xFFE283AB), // pink
  ];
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
    textTheme: GoogleFonts.nunitoTextTheme(base.textTheme).apply(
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
