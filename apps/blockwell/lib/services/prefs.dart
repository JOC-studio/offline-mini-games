import 'package:shared_preferences/shared_preferences.dart';

/// Local-only persistence. No network, no accounts.
class Prefs {
  static const _best = 'blockpuzzle_best';
  static const _haptics = 'haptics_on';

  static Future<int> getBest() async {
    final p = await SharedPreferences.getInstance();
    return p.getInt(_best) ?? 0;
  }

  /// Stores [v] only if it beats the current best. Returns the stored best.
  static Future<int> submitScore(int v) async {
    final p = await SharedPreferences.getInstance();
    final cur = p.getInt(_best) ?? 0;
    if (v > cur) {
      await p.setInt(_best, v);
      return v;
    }
    return cur;
  }

  static Future<void> resetBest() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_best);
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
