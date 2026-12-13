import 'package:shared_preferences/shared_preferences.dart';
import '../game/difficulty.dart';

/// Immutable snapshot of the player's lifetime stats. Local-only.
class Stats {
  const Stats({
    required this.played,
    required this.won,
    required this.currentStreak,
    required this.bestStreak,
    required this.winsByDifficulty,
    required this.dailyDone,
    required this.dailyStreak,
    required this.dailyBestStreak,
    required this.lastDaily,
  });

  final int played;
  final int won;
  final int currentStreak;
  final int bestStreak;
  final Map<Difficulty, int> winsByDifficulty;
  final int dailyDone;
  final int dailyStreak;
  final int dailyBestStreak;
  final String? lastDaily; // 'YYYY-MM-DD' of last completed daily

  int get lost => (played - won).clamp(0, played);

  /// Win rate as a 0..1 fraction.
  double get winRate => played == 0 ? 0 : won / played;

  int winsFor(Difficulty d) => winsByDifficulty[d] ?? 0;

  static const empty = Stats(
    played: 0,
    won: 0,
    currentStreak: 0,
    bestStreak: 0,
    winsByDifficulty: <Difficulty, int>{},
    dailyDone: 0,
    dailyStreak: 0,
    dailyBestStreak: 0,
    lastDaily: null,
  );
}

/// The outcome of a single finished game, used to evaluate achievements.
class GameResult {
  const GameResult({
    required this.won,
    required this.difficulty,
    required this.elapsed,
    required this.flagsUsed,
    required this.isDaily,
    required this.newBest,
  });

  final bool won;
  final Difficulty difficulty;
  final int elapsed;
  final int flagsUsed; // flags the player placed (before auto-flagging on win)
  final bool isDaily;
  final bool newBest;
}

/// Persistent lifetime stats. All counters live in SharedPreferences.
class GameStats {
  static const _kPlayed = 'stat_played';
  static const _kWon = 'stat_won';
  static const _kStreak = 'stat_streak';
  static const _kBestStreak = 'stat_beststreak';
  static const _kDailyDone = 'daily_done';
  static const _kDailyStreak = 'daily_streak';
  static const _kDailyBest = 'daily_beststreak';
  static const _kDailyLast = 'daily_last';

  static String _kWins(Difficulty d) => 'stat_wins_${d.name}';

  static Stats _read(SharedPreferences p) {
    return Stats(
      played: p.getInt(_kPlayed) ?? 0,
      won: p.getInt(_kWon) ?? 0,
      currentStreak: p.getInt(_kStreak) ?? 0,
      bestStreak: p.getInt(_kBestStreak) ?? 0,
      winsByDifficulty: {
        for (final d in Difficulty.values) d: p.getInt(_kWins(d)) ?? 0,
      },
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

  /// Records a finished game and returns the updated snapshot.
  static Future<Stats> recordGame({
    required bool won,
    required Difficulty difficulty,
    required bool isDaily,
    required String todayKey,
    required String yesterdayKey,
  }) async {
    final p = await SharedPreferences.getInstance();

    await p.setInt(_kPlayed, (p.getInt(_kPlayed) ?? 0) + 1);

    var streak = p.getInt(_kStreak) ?? 0;
    if (won) {
      await p.setInt(_kWon, (p.getInt(_kWon) ?? 0) + 1);
      await p.setInt(
          _kWins(difficulty), (p.getInt(_kWins(difficulty)) ?? 0) + 1);
      streak += 1;
      final best = p.getInt(_kBestStreak) ?? 0;
      if (streak > best) await p.setInt(_kBestStreak, streak);
    } else {
      streak = 0;
    }
    await p.setInt(_kStreak, streak);

    // Daily bookkeeping — only on a win, and only once per calendar day.
    if (won && isDaily && p.getString(_kDailyLast) != todayKey) {
      final last = p.getString(_kDailyLast);
      var dStreak = p.getInt(_kDailyStreak) ?? 0;
      dStreak = (last == yesterdayKey) ? dStreak + 1 : 1;
      final dBest = p.getInt(_kDailyBest) ?? 0;
      await p.setInt(_kDailyStreak, dStreak);
      if (dStreak > dBest) await p.setInt(_kDailyBest, dStreak);
      await p.setInt(_kDailyDone, (p.getInt(_kDailyDone) ?? 0) + 1);
      await p.setString(_kDailyLast, todayKey);
    }

    return _read(p);
  }

  static Future<void> reset() async {
    final p = await SharedPreferences.getInstance();
    for (final k in [
      _kPlayed,
      _kWon,
      _kStreak,
      _kBestStreak,
      _kDailyDone,
      _kDailyStreak,
      _kDailyBest,
      _kDailyLast,
    ]) {
      await p.remove(k);
    }
    for (final d in Difficulty.values) {
      await p.remove(_kWins(d));
    }
  }
}
