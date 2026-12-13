import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:colorpour/game/daily.dart';
import 'package:colorpour/game/level_generator.dart';
import 'package:colorpour/game/water_model.dart';
import 'package:colorpour/services/achievements.dart';
import 'package:colorpour/services/game_stats.dart';
import 'package:colorpour/services/palettes.dart';
import 'package:colorpour/theme.dart';

Stats _stats({
  int solved = 0,
  int perfect = 0,
  int highestLevel = 1,
  int dailyDone = 0,
  int dailyStreak = 0,
}) =>
    Stats(
      solved: solved,
      perfect: perfect,
      highestLevel: highestLevel,
      dailyDone: dailyDone,
      dailyStreak: dailyStreak,
      dailyBestStreak: 0,
      lastDaily: null,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('recordWin raises solved, and perfect only for no-undo wins', () async {
    var s = await GameStats.recordWin(
        perfect: true, isDaily: false, todayKey: 'd', yesterdayKey: 'p');
    expect(s.solved, 1);
    expect(s.perfect, 1);

    s = await GameStats.recordWin(
        perfect: false, isDaily: false, todayKey: 'd', yesterdayKey: 'p');
    expect(s.solved, 2);
    expect(s.perfect, 1); // undo run does not count as perfect
    expect(s.dailyDone, 0); // level wins never touch daily counters
  });

  test('daily streak advances only on consecutive days, once per day',
      () async {
    var s = await GameStats.recordWin(
        perfect: true,
        isDaily: true,
        todayKey: '2026-07-12',
        yesterdayKey: '2026-07-11');
    expect(s.dailyDone, 1);
    expect(s.dailyStreak, 1);

    // Same day again must not double-count.
    s = await GameStats.recordWin(
        perfect: true,
        isDaily: true,
        todayKey: '2026-07-12',
        yesterdayKey: '2026-07-11');
    expect(s.dailyDone, 1);
    expect(s.dailyStreak, 1);
    expect(s.solved, 2); // but the solve itself still counts

    // Next day continues the streak.
    s = await GameStats.recordWin(
        perfect: true,
        isDaily: true,
        todayKey: '2026-07-13',
        yesterdayKey: '2026-07-12');
    expect(s.dailyDone, 2);
    expect(s.dailyStreak, 2);
    expect(s.dailyBestStreak, 2);

    // Skipping a day resets to 1 but keeps the best.
    s = await GameStats.recordWin(
        perfect: true,
        isDaily: true,
        todayKey: '2026-07-20',
        yesterdayKey: '2026-07-19');
    expect(s.dailyStreak, 1);
    expect(s.dailyBestStreak, 2);
    expect(s.dailyDone, 3);
  });

  test('earnedIds captures perfect / speed / rainbow / daily; unlock only '
      'reports fresh milestones', () async {
    final s = _stats(solved: 1, perfect: 1);
    final earned = earnedIds(
      const GameResult(perfect: true, elapsed: 40, isDaily: false, colors: 3),
      s,
    );
    expect(earned,
        containsAll(<String>{'first_pour', 'clean_hands', 'quick_mix'}));
    expect(earned.contains('level_10'), false);
    expect(earned.contains('daily_first'), false);
    expect(earned.contains('full_rainbow'), false);

    // Milestone thresholds.
    expect(
        earnedIds(
            const GameResult(
                perfect: false, elapsed: 500, isDaily: false, colors: 10),
            _stats(solved: 25, highestLevel: 50)),
        containsAll(<String>{
          'level_10',
          'level_25',
          'level_50',
          'chemist',
          'full_rainbow'
        }));
    expect(
        earnedIds(
            const GameResult(
                perfect: false, elapsed: 500, isDaily: true, colors: 7),
            _stats(dailyDone: 7, dailyStreak: 7)),
        containsAll(<String>{'daily_first', 'daily_7'}));

    final fresh1 = await Achievements.unlock(earned);
    expect(fresh1.length, earned.length);
    final fresh2 = await Achievements.unlock(earned);
    expect(fresh2, isEmpty);
    expect(await Achievements.unlocked(), containsAll(earned));
  });

  test('palettes gate on the right thresholds and survive a reset', () async {
    expect(kPalettes[0].isUnlocked(Stats.empty), true); // Classic default
    expect(kPalettes[1].isUnlocked(Stats.empty), false); // Sunset: level 10
    expect(kPalettes[1].isUnlocked(_stats(highestLevel: 10)), true);
    expect(kPalettes[2].isUnlocked(_stats(highestLevel: 24)), false);
    expect(kPalettes[2].isUnlocked(_stats(highestLevel: 25)), true);
    expect(kPalettes[3].isUnlocked(_stats(dailyDone: 2)), false);
    expect(kPalettes[3].isUnlocked(_stats(dailyDone: 3)), true); // Candy
    expect(kPalettes[4].isUnlocked(_stats(highestLevel: 50)), true); // Forest

    // Earned unlocks are persisted so a stats reset keeps them.
    await Palettes.syncUnlocks(_stats(highestLevel: 10));
    await GameStats.reset();
    final kept = await Palettes.persistedUnlocks();
    expect(kept, containsAll(<String>{'classic', 'sunset'}));
    expect(kept.contains('forest'), false);
  });

  test('selecting a palette swaps the live liquid colors', () async {
    await Palettes.select(1);
    expect(gPaletteIndex.value, 1);
    expect(AppColors.liquids, kPalettes[1].colors);
    await Palettes.select(0);
    expect(AppColors.liquids, AppColors.liquidsClassic);
  });

  test('a daily seed reproduces the exact same puzzle', () {
    final seed = Daily.seedFor(DateTime(2026, 7, 12));
    final a = generateDaily(seed);
    final b = generateDaily(seed);
    expect([for (final t in a) t.units], [for (final t in b) t.units]);

    // Fixed medium difficulty: 7 colors in 9 tubes, 4 units per color.
    expect(a.length, kDailyColors + 2);
    final counts = <int, int>{};
    for (final t in a) {
      for (final u in t.units) {
        counts[u] = (counts[u] ?? 0) + 1;
      }
    }
    expect(counts.length, kDailyColors);
    for (final c in counts.values) {
      expect(c, Tube.capacity);
    }
    expect(WaterGame(a).isSolved, false);

    // A different day gives a different deal.
    final c2 = generateDaily(Daily.seedFor(DateTime(2026, 7, 13)));
    expect([for (final t in a) t.units] == [for (final t in c2) t.units],
        false);
    expect(
      [for (final t in a) t.units.join(',')].join('|') ==
          [for (final t in c2) t.units.join(',')].join('|'),
      false,
    );
  });
}
