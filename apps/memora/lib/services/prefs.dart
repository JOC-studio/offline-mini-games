import 'package:shared_preferences/shared_preferences.dart';

/// Local-only persistence. No network, no accounts.
class Prefs {
  static const _level = 'memora_level';
  static const _haptics = 'haptics_on';

  /// Current 1-based level the player is on.
  static Future<int> getLevel() async {
    final p = await SharedPreferences.getInstance();
    return p.getInt(_level) ?? 1;
  }

  static Future<void> setLevel(int v) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_level, v);
  }

  static Future<void> resetProgress() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_level);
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
