import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';
import 'game_stats.dart';

/// A collectible accent theme. Numbers on the board keep their classic colors;
/// a skin re-tints the accent used across the app (flags, buttons, highlights).
class AppSkin {
  const AppSkin(
      this.id, this.name, this.accent, this.icon, this.unlockHint, this._unlock);

  final String id;
  final String name;
  final Color accent;
  final IconData icon;
  final String unlockHint;
  final bool Function(Stats) _unlock;

  bool isUnlocked(Stats s) => _unlock(s);
}

final List<AppSkin> kSkins = [
  AppSkin('aqua', 'Aqua', const Color(0xFF38C6D9), Icons.water_drop_outlined,
      'Unlocked by default', (_) => true),
  AppSkin('amber', 'Amber', const Color(0xFFF5A524), Icons.wb_sunny_outlined,
      'Win 5 games', (s) => s.won >= 5),
  AppSkin('emerald', 'Emerald', const Color(0xFF35C77A), Icons.eco_outlined,
      'Win 15 games', (s) => s.won >= 15),
  AppSkin('violet', 'Violet', const Color(0xFF9B7BE0),
      Icons.auto_awesome_outlined, 'Reach a 5-win streak', (s) => s.bestStreak >= 5),
  AppSkin('coral', 'Coral', const Color(0xFFFF6B5C),
      Icons.local_fire_department_outlined, 'Complete 3 daily challenges',
      (s) => s.dailyDone >= 3),
];

/// Currently selected skin index. The app is wrapped in a listener so the
/// whole tree re-themes when this changes.
final ValueNotifier<int> gSkinIndex = ValueNotifier<int>(0);

class Skins {
  static const _k = 'skin_index';

  static AppSkin get current => kSkins[gSkinIndex.value];

  static void _apply(int i) {
    AppColors.accent = kSkins[i].accent;
    gSkinIndex.value = i; // notifies listeners (no-op if unchanged)
  }

  /// Called once at startup, before runApp.
  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    var i = p.getInt(_k) ?? 0;
    if (i < 0 || i >= kSkins.length) i = 0;
    _apply(i);
  }

  static Future<void> select(int i) async {
    if (i < 0 || i >= kSkins.length) return;
    final p = await SharedPreferences.getInstance();
    await p.setInt(_k, i);
    _apply(i);
  }

  static Future<void> reset() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_k);
    _apply(0);
  }
}
