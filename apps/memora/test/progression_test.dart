import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:memora/game/card_faces.dart';
import 'package:memora/game/daily.dart';
import 'package:memora/game/difficulty.dart';
import 'package:memora/services/badges.dart';
import 'package:memora/services/card_backs.dart';
import 'package:memora/services/game_stats.dart';

Stats _stats({
  int boardsCleared = 0,
  int pairsMatched = 0,
  int perfectBoards = 0,
  int bestLevel = 1,
  int dailyDone = 0,
  int dailyStreak = 0,
}) =>
    Stats(
      boardsCleared: boardsCleared,
      pairsMatched: pairsMatched,
      perfectBoards: perfectBoards,
      bestLevel: bestLevel,
      dailyDone: dailyDone,
      dailyStreak: dailyStreak,
      dailyBestStreak: 0,
      lastDaily: null,
    );

BoardResult _result({
  int moves = 10,
  int mismatches = 0,
  int seconds = 90,
  bool isDaily = false,
}) =>
    BoardResult(
        moves: moves, mismatches: mismatches, seconds: seconds, isDaily: isDaily);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('recordBoard accumulates boards, pairs, perfects and best level',
      () async {
    var s = await GameStats.recordBoard(
        pairs: 6,
        mismatches: 0,
        levelReached: 2,
        isDaily: false,
        todayKey: 'd',
        yesterdayKey: 'p');
    expect(s.boardsCleared, 1);
    expect(s.pairsMatched, 6);
    expect(s.perfectBoards, 1);
    expect(s.bestLevel, 2);

    s = await GameStats.recordBoard(
        pairs: 8,
        mismatches: 3,
        levelReached: 3,
        isDaily: false,
        todayKey: 'd',
        yesterdayKey: 'p');
    expect(s.boardsCleared, 2);
    expect(s.pairsMatched, 14);
    expect(s.perfectBoards, 1); // mismatched board is not perfect
    expect(s.bestLevel, 3);

    // Replaying an earlier level never lowers the best level.
    s = await GameStats.recordBoard(
        pairs: 6,
        mismatches: 1,
        levelReached: 2,
        isDaily: false,
        todayKey: 'd',
        yesterdayKey: 'p');
    expect(s.bestLevel, 3);

    // Daily Decks leave the level ladder untouched.
    s = await GameStats.recordBoard(
        pairs: 10,
        mismatches: 0,
        isDaily: true,
        todayKey: 'd',
        yesterdayKey: 'p');
    expect(s.bestLevel, 3);
    expect(s.boardsCleared, 4);
  });

  test('daily streak advances only on consecutive days, once per day',
      () async {
    var s = await GameStats.recordBoard(
        pairs: 10,
        mismatches: 1,
        isDaily: true,
        todayKey: '2026-07-12',
        yesterdayKey: '2026-07-11');
    expect(s.dailyDone, 1);
    expect(s.dailyStreak, 1);

    // Same day again must not double-count.
    s = await GameStats.recordBoard(
        pairs: 10,
        mismatches: 0,
        isDaily: true,
        todayKey: '2026-07-12',
        yesterdayKey: '2026-07-11');
    expect(s.dailyDone, 1);
    expect(s.dailyStreak, 1);

    // Next day continues the streak.
    s = await GameStats.recordBoard(
        pairs: 10,
        mismatches: 0,
        isDaily: true,
        todayKey: '2026-07-13',
        yesterdayKey: '2026-07-12');
    expect(s.dailyDone, 2);
    expect(s.dailyStreak, 2);
    expect(s.dailyBestStreak, 2);

    // Skipping a day resets to 1 but keeps the best.
    s = await GameStats.recordBoard(
        pairs: 10,
        mismatches: 0,
        isDaily: true,
        todayKey: '2026-07-20',
        yesterdayKey: '2026-07-19');
    expect(s.dailyStreak, 1);
    expect(s.dailyBestStreak, 2);
    expect(s.dailyDone, 3);
  });

  test('earnedIds captures perfect / quick / daily; unlock reports fresh only',
      () async {
    final s = _stats(boardsCleared: 1, pairsMatched: 6, perfectBoards: 1,
        bestLevel: 2);
    final earned = earnedIds(
        _result(mismatches: 0, seconds: 42, isDaily: false), s);
    expect(earned,
        containsAll(<String>{'first_clear', 'perfect', 'quick'}));
    expect(earned.contains('level_5'), false);
    expect(earned.contains('daily_first'), false);

    final fresh1 = await Badges.unlock(earned);
    expect(fresh1.length, earned.length);
    final fresh2 = await Badges.unlock(earned);
    expect(fresh2, isEmpty);
    expect(await Badges.unlocked(), containsAll(earned));
  });

  test('earnedIds gates level, volume and daily-streak badges', () {
    final big = _stats(
        boardsCleared: 25,
        pairsMatched: 500,
        perfectBoards: 5,
        bestLevel: 20,
        dailyDone: 7,
        dailyStreak: 7);
    final earned = earnedIds(_result(mismatches: 2, isDaily: true), big);
    expect(
        earned,
        containsAll(<String>{
          'level_5', 'level_10', 'level_20',
          'perfect_5', 'pairs_100', 'pairs_500', 'boards_25',
          'daily_first', 'daily_7',
        }));
    expect(earned.contains('perfect'), false); // this board had misses
    expect(earned.contains('quick'), false); // 90s is not quick
  });

  test('card backs gate on the right thresholds', () {
    expect(kCardBacks[0].gate(Stats.empty), true); // Violet default
    expect(kCardBacks[1].gate(Stats.empty), false);
    expect(kCardBacks[1].gate(_stats(boardsCleared: 5)), true); // Rose
    expect(kCardBacks[2].gate(_stats(bestLevel: 4)), false);
    expect(kCardBacks[2].gate(_stats(bestLevel: 5)), true); // Ocean
    expect(kCardBacks[3].gate(_stats(pairsMatched: 149)), false);
    expect(kCardBacks[3].gate(_stats(pairsMatched: 150)), true); // Honey
    expect(kCardBacks[4].gate(_stats(dailyDone: 3)), true); // Pine
  });

  test('card back unlocks persist and survive a stats reset', () async {
    var fresh = await CardBacks.syncUnlocks(_stats(boardsCleared: 5));
    expect(fresh.map((b) => b.id), ['rose']);
    // Already persisted: nothing new the second time.
    fresh = await CardBacks.syncUnlocks(_stats(boardsCleared: 6));
    expect(fresh, isEmpty);
    expect(await CardBacks.unlockedIds(), containsAll(['violet', 'rose']));

    // Resetting stats and badges keeps the card backs.
    await GameStats.reset();
    await Badges.reset();
    expect(await CardBacks.unlockedIds(), containsAll(['violet', 'rose']));
  });

  test('buildDeck with the same seed deals the same card order', () {
    const spec = LevelSpec(5, 6);
    final a = buildDeck(spec, seed: 20260712);
    final b = buildDeck(spec, seed: 20260712);
    expect(a.length, spec.cardCount);
    for (var i = 0; i < a.length; i++) {
      expect(a[i].face.icon, b[i].face.icon);
      expect(a[i].face.color, b[i].face.color);
    }
    // Every face appears exactly twice.
    final counts = <CardFace, int>{};
    for (final c in a) {
      counts[c.face] = (counts[c.face] ?? 0) + 1;
    }
    expect(counts.length, spec.pairs);
    expect(counts.values.every((n) => n == 2), true);
  });

  test('the daily seed and key are stable for a given date', () {
    final d = DateTime(2026, 7, 12);
    expect(Daily.seedFor(d), 20260712);
    expect(Daily.keyFor(d), '2026-07-12');
    expect(Daily.spec.pairs, 10);
  });
}
