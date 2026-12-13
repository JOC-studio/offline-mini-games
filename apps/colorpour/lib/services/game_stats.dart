import 'package:shared_preferences/shared_preferences.dart';

/// Immutable snapshot of the player's lifetime progress. Local-only.
class Stats {
  const Stats({
    required this.solved,
    required this.perfect,
    required this.highestLevel,
    required this.dailyDone,
    required this.dailyStreak,
    required this.dailyBestStreak,
    required this.lastDaily,
  });

  /// Puzzles solved in total (levels and Daily Mixes, every win counts).
  final int solved;

  /// Wins where the player never used undo.
  final int perfect;

  /// Highest level ever reached (1-based, the next level to play).
  final int highestLevel;

  final int dailyDone;
  final int dailyStreak;
  final int dailyBestStreak;
  final String? lastDaily; // 'YYYY-MM-DD' of last completed Daily Mix

  static const empty = Stats(
    solved: 0,
    perfect: 0,
    highestLevel: 1,
    dailyDone: 0,
    dailyStreak: 0,
    dailyBestStreak: 0,
    lastDaily: null,
  );
}

/// The outcome of a single solved puzzle, used to evaluate milestones.
class GameResult {
  const GameResult({
    required this.perfect,
    required this.elapsed,
    required this.isDaily,
    required this.colors,
  });

  final bool perfect; // solved without a single undo
  final int elapsed; // seconds from deal to win
  final bool isDaily;
  final int colors; // distinct liquid colors in the puzzle
}

/// Persistent lifetime stats. All counters live in SharedPreferences.
class GameStats {
  static const _kSolved = 'stat_solved';
  static const _kPerfect = 'stat_perfect';
  static const _kDailyDone = 'daily_done';
  static const _kDailyStreak = 'daily_streak';
  static const _kDailyBest = 'daily_beststreak';
  static const _kDailyLast = 'daily_last';

  // Written by Prefs.submitLevel; read here so Stats is a full snapshot.
  static const _kBestLevel = 'colorpour_best_level';

  static Stats _read(SharedPreferences p) {
    return Stats(
      solved: p.getInt(_kSolved) ?? 0,
      perfect: p.getInt(_kPerfect) ?? 0,
      highestLevel: p.getInt(_kBestLevel) ?? 1,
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

  /// Records a solved puzzle and returns the updated snapshot.
  static Future<Stats> recordWin({
    required bool perfect,
    required bool isDaily,
    required String todayKey,
    required String yesterdayKey,
  }) async {
    final p = await SharedPreferences.getInstance();

    await p.setInt(_kSolved, (p.getInt(_kSolved) ?? 0) + 1);
    if (perfect) {
      await p.setInt(_kPerfect, (p.getInt(_kPerfect) ?? 0) + 1);
    }

    // Daily bookkeeping — only once per calendar day.
    if (isDaily && p.getString(_kDailyLast) != todayKey) {
      final last = p.getString(_kDailyLast);
      var streak = p.getInt(_kDailyStreak) ?? 0;
      streak = (last == yesterdayKey) ? streak + 1 : 1;
      final best = p.getInt(_kDailyBest) ?? 0;
      await p.setInt(_kDailyStreak, streak);
      if (streak > best) await p.setInt(_kDailyBest, streak);
      await p.setInt(_kDailyDone, (p.getInt(_kDailyDone) ?? 0) + 1);
      await p.setString(_kDailyLast, todayKey);
    }

    return _read(p);
  }

  static Future<void> reset() async {
    final p = await SharedPreferences.getInstance();
    for (final k in [
      _kSolved,
      _kPerfect,
      _kDailyDone,
      _kDailyStreak,
      _kDailyBest,
      _kDailyLast,
    ]) {
      await p.remove(k);
    }
  }
}
