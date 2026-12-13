import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';
import 'game_stats.dart';

/// A collectible snake color set: head, tail and food tuned for the dark
/// arcade board. Equipping one re-tints the snake across the whole app.
class SnakeSkin {
  const SnakeSkin(this.id, this.name, this.head, this.tail, this.food,
      this.unlockHint, this._unlock);

  final String id;
  final String name;
  final Color head;
  final Color tail;
  final Color food;
  final String unlockHint;
  final bool Function(Stats) _unlock;

  bool isUnlocked(Stats s) => _unlock(s);
}

final List<SnakeSkin> kSnakes = [
  SnakeSkin('neon', 'Neon', AppColors.snakeHeadDefault,
      AppColors.snakeTailDefault, AppColors.foodDefault,
      'Unlocked by default', (_) => true),
  SnakeSkin('amber', 'Amber', const Color(0xFFFFC145), const Color(0xFFC97F2B),
      const Color(0xFF6FD8FF), 'Score 100 in one run', (s) => s.topScore >= 100),
  SnakeSkin('ice', 'Ice', const Color(0xFF6FD8FF), const Color(0xFF3D8FC4),
      const Color(0xFFFFB13D), 'Eat 150 food in total',
      (s) => s.totalFood >= 150),
  SnakeSkin('magma', 'Magma', const Color(0xFFFF7A59), const Color(0xFFC44530),
      const Color(0xFF7FE87F), 'Score 200 in one run', (s) => s.topScore >= 200),
  SnakeSkin('ghost', 'Ghost', const Color(0xFFEAF2FF), const Color(0xFF8D9BBC),
      const Color(0xFFFF6B9C), 'Complete 3 Daily Runs',
      (s) => s.dailyDone >= 3),
];

/// Currently equipped snake index. The app is wrapped in a listener so the
/// whole tree repaints when this changes.
final ValueNotifier<int> gSnakeIndex = ValueNotifier<int>(0);

class Snakes {
  static const _k = 'snake_index';

  static SnakeSkin get current => kSnakes[gSnakeIndex.value];

  static void _apply(int i) {
    final s = kSnakes[i];
    AppColors.snakeHead = s.head;
    AppColors.snakeTail = s.tail;
    AppColors.food = s.food;
    gSnakeIndex.value = i; // notifies listeners (no-op if unchanged)
  }

  /// Called once at startup, before runApp.
  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    var i = p.getInt(_k) ?? 0;
    if (i < 0 || i >= kSnakes.length) i = 0;
    _apply(i);
  }

  static Future<void> select(int i) async {
    if (i < 0 || i >= kSnakes.length) return;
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
