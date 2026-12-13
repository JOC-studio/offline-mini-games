import 'package:shared_preferences/shared_preferences.dart';

/// Immutable snapshot of the player's lifetime stats. Local-only.
class Stats {
  const Stats({
    required this.boardsCleared,
    required this.pairsMatched,
    required this.perfectBoards,
    required this.bestLevel,
    required this.dailyDone,
    required this.dailyStreak,
    required this.dailyBestStreak,
    required this.lastDaily,
  });

  /// Boards cleared in total (levels and Daily Decks alike).
  final int boardsCleared;

  /// Pairs matched across every board ever cleared.
  final int pairsMatched;

  /// Boards cleared without a single mismatched flip.
  final int perfectBoards;

  /// Highest level the player has reached (1-based; clearing level N
  /// reaches N + 1). Daily Decks do not move this.
  final int bestLevel;

  final int dailyDone;
  final int dailyStreak;
  final int dailyBestStreak;
  final String? lastDaily; // 'YYYY-MM-DD' of the last completed Daily Deck

  static const empty = Stats(
    boardsCleared: 0,
    pairsMatched: 0,
    perfectBoards: 0,
    bestLevel: 1,
    dailyDone: 0,
    dailyStreak: 0,
    dailyBestStreak: 0,
    lastDaily: null,
  );
}

/// The outcome of a single cleared board, used to evaluate badges.
class BoardResult {
  const BoardResult({
    required this.moves,
    required this.mismatches,
    required this.seconds,
    required this.isDaily,
  });

  final int moves;
  final int mismatches; // failed pair flips on this board
  final int seconds;
  final bool isDaily;

  bool get perfect => mismatches == 0;
}

/// Persistent lifetime stats. All counters live in SharedPreferences.
class GameStats {
  static const _kBoards = 'mm_stat_boards';
  static const _kPairs = 'mm_stat_pairs';
  static const _kPerfect = 'mm_stat_perfect';
  static const _kBestLevel = 'mm_stat_bestlevel';
  static const _kDailyDone = 'mm_daily_done';
  static const _kDailyStreak = 'mm_daily_streak';
  static const _kDailyBest = 'mm_daily_beststreak';
  static const _kDailyLast = 'mm_daily_last';

  static Stats _read(SharedPreferences p) {
    return Stats(
      boardsCleared: p.getInt(_kBoards) ?? 0,
      pairsMatched: p.getInt(_kPairs) ?? 0,
      perfectBoards: p.getInt(_kPerfect) ?? 0,
      bestLevel: p.getInt(_kBestLevel) ?? 1,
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

  /// Records a cleared board and returns the updated snapshot.
  ///
  /// [levelReached] is the level the player stands on after this clear
  /// (cleared level + 1); pass null for Daily Decks.
  static Future<Stats> recordBoard({
    required int pairs,
    required int mismatches,
    int? levelReached,
    required bool isDaily,
    required String todayKey,
    required String yesterdayKey,
  }) async {
    final p = await SharedPreferences.getInstance();

    await p.setInt(_kBoards, (p.getInt(_kBoards) ?? 0) + 1);
    await p.setInt(_kPairs, (p.getInt(_kPairs) ?? 0) + pairs);
    if (mismatches == 0) {
      await p.setInt(_kPerfect, (p.getInt(_kPerfect) ?? 0) + 1);
    }
    if (levelReached != null && levelReached > (p.getInt(_kBestLevel) ?? 1)) {
      await p.setInt(_kBestLevel, levelReached);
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
      _kBoards,
      _kPairs,
      _kPerfect,
      _kBestLevel,
      _kDailyDone,
      _kDailyStreak,
      _kDailyBest,
      _kDailyLast,
    ]) {
      await p.remove(k);
    }
  }
}
