import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// fresh, light "glass and water" palette.
class AppColors {
  static const bg = Color(0xFFEAF7F7); // cool page
  static const surface = Color(0xFFFFFFFF); // cards / buttons
  static const accent = Color(0xFFFF7B6B); // coral
  static const textPrimary = Color(0xFF0F4C4C);
  static const textSecondary = Color(0xFF5E8B8B);
  static const glassStroke = Color(0xFFBCDCDC); // tube outline

  /// The default "Classic" liquid set (10 distinct hues). The active set is
  /// palette-dependent (see [Palettes]); [liquids] is rewritten when the
  /// player equips a different palette.
  static const liquidsClassic = <Color>[
    Color(0xFFE5484D), // red
    Color(0xFFF5793B), // orange
    Color(0xFFF7C948), // yellow
    Color(0xFF4CAF6E), // green
    Color(0xFF29C5C0), // cyan
    Color(0xFF3E7BFA), // blue
    Color(0xFF8E6BE8), // purple
    Color(0xFFF272B6), // pink
    Color(0xFFA9714B), // brown
    Color(0xFF74879E), // slate
  ];

  /// High-contrast liquid colors currently in play (always 10 hues).
  static List<Color> liquids = liquidsClassic;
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
    textTheme: GoogleFonts.quicksandTextTheme(base.textTheme).apply(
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
