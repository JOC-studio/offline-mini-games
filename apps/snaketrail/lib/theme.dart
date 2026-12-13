import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// retro arcade dark palette, neon green snake.
class AppColors {
  static const bg = Color(0xFF101613); // deep page background
  static const surface = Color(0xFF1A241D); // cards / dialogs
  static const boardBg = Color(0xFF0B100D); // play field (darker)
  static const accent = Color(0xFF52E07C); // neon green
  static const textPrimary = Color(0xFFE6F2E9);
  static const textSecondary = Color(0xFF87A090);

  /// Snake colors are skin-dependent (see Snakes); the defaults below are the
  /// "Neon" set. [Snakes] rewrites these when the player equips a snake.
  static const snakeHeadDefault = Color(0xFF52E07C); // bright head
  static const snakeTailDefault = Color(0xFF2FA457); // dim tail
  static const foodDefault = Color(0xFFFFB13D); // amber food dot
  static Color snakeHead = snakeHeadDefault;
  static Color snakeTail = snakeTailDefault;
  static Color food = foodDefault;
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
    textTheme: GoogleFonts.chakraPetchTextTheme(base.textTheme).apply(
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
