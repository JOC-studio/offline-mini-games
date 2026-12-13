import 'package:shared_preferences/shared_preferences.dart';
import '../game/difficulty.dart';

/// Local-only persistence. No network, no accounts.
class Prefs {
  static const _bestPrefix = 'minegrid_best_';
  static const _haptics = 'haptics_on';

  static String _bestKey(Difficulty d) => '$_bestPrefix${d.name}';

  /// Best clear time in seconds for [d], or null if none recorded yet.
  static Future<int?> getBestTime(Difficulty d) async {
    final p = await SharedPreferences.getInstance();
    return p.getInt(_bestKey(d));
  }

  /// Stores [seconds] only if it beats the current best. Returns the stored best.
  static Future<int> submitTime(Difficulty d, int seconds) async {
    final p = await SharedPreferences.getInstance();
    final cur = p.getInt(_bestKey(d));
    if (cur == null || seconds < cur) {
      await p.setInt(_bestKey(d), seconds);
      return seconds;
    }
    return cur;
  }

  static Future<void> resetBest() async {
    final p = await SharedPreferences.getInstance();
    for (final d in Difficulty.values) {
      await p.remove(_bestKey(d));
    }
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
