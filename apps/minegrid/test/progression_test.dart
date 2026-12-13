import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:minegrid/game/board_model.dart';
import 'package:minegrid/game/daily.dart';
import 'package:minegrid/game/difficulty.dart';
import 'package:minegrid/services/achievements.dart';
import 'package:minegrid/services/game_stats.dart';
import 'package:minegrid/services/skins.dart';

Stats _stats({
  int played = 0,
  int won = 0,
  int currentStreak = 0,
  int bestStreak = 0,
  int dailyDone = 0,
  int dailyStreak = 0,
}) =>
    Stats(
      played: played,
      won: won,
      currentStreak: currentStreak,
      bestStreak: bestStreak,
      winsByDifficulty: const {},
      dailyDone: dailyDone,
      dailyStreak: dailyStreak,
      dailyBestStreak: 0,
      lastDaily: null,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('win raises played/won/streak; loss resets the streak but keeps best',
      () async {
    var s = await GameStats.recordGame(
        won: true,
        difficulty: Difficulty.easy,
        isDaily: false,
        todayKey: 'd',
        yesterdayKey: 'p');
    expect(s.played, 1);
    expect(s.won, 1);
    expect(s.currentStreak, 1);
    expect(s.bestStreak, 1);

    s = await GameStats.recordGame(
        won: true,
        difficulty: Difficulty.easy,
        isDaily: false,
        todayKey: 'd',
        yesterdayKey: 'p');
    expect(s.currentStreak, 2);
    expect(s.bestStreak, 2);
    expect(s.winsFor(Difficulty.easy), 2);

    s = await GameStats.recordGame(
        won: false,
        difficulty: Difficulty.easy,
        isDaily: false,
        todayKey: 'd',
        yesterdayKey: 'p');
    expect(s.played, 3);
    expect(s.won, 2);
    expect(s.currentStreak, 0);
    expect(s.bestStreak, 2); // best is retained
  });

  test('daily streak advances only on consecutive days, once per day',
      () async {
    var s = await GameStats.recordGame(
        won: true,
        difficulty: Difficulty.medium,
        isDaily: true,
        todayKey: '2026-07-12',
        yesterdayKey: '2026-07-11');
    expect(s.dailyDone, 1);
    expect(s.dailyStreak, 1);

    // Same day again must not double-count.
    s = await GameStats.recordGame(
        won: true,
        difficulty: Difficulty.medium,
        isDaily: true,
        todayKey: '2026-07-12',
        yesterdayKey: '2026-07-11');
    expect(s.dailyDone, 1);
    expect(s.dailyStreak, 1);

    // Next day continues the streak.
    s = await GameStats.recordGame(
        won: true,
        difficulty: Difficulty.medium,
        isDaily: true,
        todayKey: '2026-07-13',
        yesterdayKey: '2026-07-12');
    expect(s.dailyDone, 2);
    expect(s.dailyStreak, 2);
    expect(s.dailyBestStreak, 2);

    // Skipping a day resets to 1 but keeps the best.
    s = await GameStats.recordGame(
        won: true,
        difficulty: Difficulty.medium,
        isDaily: true,
        todayKey: '2026-07-20',
        yesterdayKey: '2026-07-19');
    expect(s.dailyStreak, 1);
    expect(s.dailyBestStreak, 2);
    expect(s.dailyDone, 3);
  });

  test('earnedIds captures speed / no-flag; unlock only reports fresh badges',
      () async {
    final s = _stats(played: 1, won: 1, currentStreak: 1, bestStreak: 1);
    final earned = earnedIds(
      const GameResult(
        won: true,
        difficulty: Difficulty.easy,
        elapsed: 40,
        flagsUsed: 0,
        isDaily: false,
        newBest: true,
      ),
      s,
    );
    expect(earned, containsAll(<String>{'first_win', 'win_easy', 'speed_easy', 'no_flag'}));
    expect(earned.contains('streak_3'), false);

    final fresh1 = await Achievements.unlock(earned);
    expect(fresh1.length, earned.length);
    final fresh2 = await Achievements.unlock(earned);
    expect(fresh2, isEmpty);
    expect(await Achievements.unlocked(), containsAll(earned));
  });

  test('skins gate on the right thresholds', () {
    expect(kSkins[0].isUnlocked(Stats.empty), true); // Aqua default
    expect(kSkins[1].isUnlocked(Stats.empty), false); // Amber needs 5 wins
    expect(kSkins[1].isUnlocked(_stats(won: 5)), true);
  });

  test('a daily seed reproduces the exact same board', () {
    MineBoard build() {
      final b = MineBoard(rows: 12, cols: 10, mineCount: 20);
      b.placeMines(3, 3, rng: Random(Daily.seedFor(DateTime(2026, 7, 12))));
      return b;
    }

    final a = build();
    final b = build();
    for (var r = 0; r < 12; r++) {
      for (var c = 0; c < 10; c++) {
        expect(a.mine[r][c], b.mine[r][c]);
      }
    }
    expect(a.mine.expand((row) => row).where((m) => m).length, 20);
    // The safe first-tap cell is never a mine.
    expect(a.mine[3][3], false);
  });
}
