import 'package:shared_preferences/shared_preferences.dart';
import 'prefs.dart';

/// Immutable snapshot of the player's lifetime arcade records. Local-only.
class Stats {
  const Stats({
    required this.runs,
    required this.topScore,
    required this.totalFood,
    required this.longestSnake,
    required this.dailyDone,
    required this.dailyStreak,
    required this.dailyBestStreak,
    required this.lastDaily,
  });

  final int runs;
  final int topScore;
  final int totalFood;
  final int longestSnake;
  final int dailyDone;
  final int dailyStreak;
  final int dailyBestStreak;
  final String? lastDaily; // 'YYYY-MM-DD' of last completed Daily Run

  static const empty = Stats(
    runs: 0,
    topScore: 0,
    totalFood: 0,
    longestSnake: 0,
    dailyDone: 0,
    dailyStreak: 0,
    dailyBestStreak: 0,
    lastDaily: null,
  );
}

/// The outcome of a single finished run, used to evaluate trophies.
class RunResult {
  const RunResult({
    required this.score,
    required this.foodEaten,
    required this.length,
    required this.isDaily,
    required this.dailyCompleted,
    required this.newBest,
  });

  final int score;
  final int foodEaten;
  final int length; // final snake length in segments
  final bool isDaily;
  final bool dailyCompleted; // the daily goal was reached during this run
  final bool newBest;
}

/// Persistent lifetime records. All counters live in SharedPreferences.
/// The top score shares the classic `snaketrail_best` key via [Prefs].
class GameStats {
  static const _kRuns = 'stat_runs';
  static const _kFood = 'stat_food';
  static const _kLongest = 'stat_longest';
  static const _kDailyDone = 'daily_done';
  static const _kDailyStreak = 'daily_streak';
  static const _kDailyBest = 'daily_beststreak';
  static const _kDailyLast = 'daily_last';

  static Future<Stats> _read(SharedPreferences p) async {
    return Stats(
      runs: p.getInt(_kRuns) ?? 0,
      topScore: await Prefs.getBest(),
      totalFood: p.getInt(_kFood) ?? 0,
      longestSnake: p.getInt(_kLongest) ?? 0,
      dailyDone: p.getInt(_kDailyDone) ?? 0,
      dailyStreak: p.getInt(_kDailyStreak) ?? 0,
      dailyBestStreak: p.getInt(_kDailyBest) ?? 0,
      lastDaily: p.getString(_kDailyLast),
    );
  }

  static Future<Stats> load() async {
    final p = await SharedPreferences.getInstance();
    return _read(p);
  }

  /// Records a finished run and returns the updated snapshot.
  static Future<Stats> recordRun({
    required int score,
    required int foodEaten,
    required int length,
  }) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kRuns, (p.getInt(_kRuns) ?? 0) + 1);
    await p.setInt(_kFood, (p.getInt(_kFood) ?? 0) + foodEaten);
    if (length > (p.getInt(_kLongest) ?? 0)) {
      await p.setInt(_kLongest, length);
    }
    return _read(p);
  }

  /// Marks today's Daily Run as complete — once per calendar day. The streak
  /// grows only across consecutive days and restarts at 1 after a gap.
  static Future<Stats> recordDaily({
    required String todayKey,
    required String yesterdayKey,
  }) async {
    final p = await SharedPreferences.getInstance();
    if (p.getString(_kDailyLast) != todayKey) {
      final last = p.getString(_kDailyLast);
      var streak = p.getInt(_kDailyStreak) ?? 0;
      streak = (last == yesterdayKey) ? streak + 1 : 1;
      await p.setInt(_kDailyStreak, streak);
      if (streak > (p.getInt(_kDailyBest) ?? 0)) {
        await p.setInt(_kDailyBest, streak);
      }
      await p.setInt(_kDailyDone, (p.getInt(_kDailyDone) ?? 0) + 1);
      await p.setString(_kDailyLast, todayKey);
    }
    return _read(p);
  }

  static Future<void> reset() async {
    final p = await SharedPreferences.getInstance();
    for (final k in [
      _kRuns,
      _kFood,
      _kLongest,
      _kDailyDone,
      _kDailyStreak,
      _kDailyBest,
      _kDailyLast,
    ]) {
      await p.remove(k);
    }
  }
}
