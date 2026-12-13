import 'package:shared_preferences/shared_preferences.dart';

/// Local-only persistence. No network, no accounts.
class Prefs {
  static const _level = 'colorpour_level';
  static const _bestLevel = 'colorpour_best_level';
  static const _haptics = 'haptics_on';

  /// The level the player is currently on (1-based).
  static Future<int> getLevel() async {
    final p = await SharedPreferences.getInstance();
    return p.getInt(_level) ?? 1;
  }

  static Future<void> setLevel(int v) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_level, v);
  }

  /// The highest level ever reached.
  static Future<int> getBestLevel() async {
    final p = await SharedPreferences.getInstance();
    return p.getInt(_bestLevel) ?? 1;
  }

  /// Stores [v] only if it beats the current best level. Returns the stored best.
  static Future<int> submitLevel(int v) async {
    final p = await SharedPreferences.getInstance();
    final cur = p.getInt(_bestLevel) ?? 1;
    if (v > cur) {
      await p.setInt(_bestLevel, v);
      return v;
    }
    return cur;
  }

  static Future<void> resetProgress() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_level);
    await p.remove(_bestLevel);
  }

  static Future<bool> getHaptics() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_haptics) ?? true;
  }

  static Future<void> setHaptics(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_haptics, v);
  }
}
