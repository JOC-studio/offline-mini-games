import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snaketrail/game/daily.dart';
import 'package:snaketrail/game/snake_model.dart';
import 'package:snaketrail/services/game_stats.dart';
import 'package:snaketrail/services/prefs.dart';
import 'package:snaketrail/services/snakes.dart';
import 'package:snaketrail/services/trophies.dart';

Stats _stats({
  int runs = 0,
  int topScore = 0,
  int totalFood = 0,
  int longestSnake = 0,
  int dailyDone = 0,
  int dailyStreak = 0,
}) =>
    Stats(
      runs: runs,
      topScore: topScore,
      totalFood: totalFood,
      longestSnake: longestSnake,
      dailyDone: dailyDone,
      dailyStreak: dailyStreak,
      dailyBestStreak: 0,
      lastDaily: null,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('recordRun accumulates runs, food and longest snake; top score mirrors '
      'the classic best key', () async {
    await Prefs.submitScore(120);
    var s = await GameStats.recordRun(score: 120, foodEaten: 12, length: 15);
    expect(s.runs, 1);
    expect(s.totalFood, 12);
    expect(s.longestSnake, 15);
    expect(s.topScore, 120);

    s = await GameStats.recordRun(score: 30, foodEaten: 3, length: 6);
    expect(s.runs, 2);
    expect(s.totalFood, 15);
    expect(s.longestSnake, 15); // longest is retained
    expect(s.topScore, 120); // lower score does not touch the best
  });

  test('daily streak advances only on consecutive days, once per day',
      () async {
    var s = await GameStats.recordDaily(
        todayKey: '2026-07-12', yesterdayKey: '2026-07-11');
    expect(s.dailyDone, 1);
    expect(s.dailyStreak, 1);
    expect(s.lastDaily, '2026-07-12');

    // Same day again must not double-count.
    s = await GameStats.recordDaily(
        todayKey: '2026-07-12', yesterdayKey: '2026-07-11');
    expect(s.dailyDone, 1);
    expect(s.dailyStreak, 1);

    // Next day continues the streak.
    s = await GameStats.recordDaily(
        todayKey: '2026-07-13', yesterdayKey: '2026-07-12');
    expect(s.dailyDone, 2);
    expect(s.dailyStreak, 2);
    expect(s.dailyBestStreak, 2);

    // Skipping days resets to 1 but keeps the best.
    s = await GameStats.recordDaily(
        todayKey: '2026-07-20', yesterdayKey: '2026-07-19');
    expect(s.dailyStreak, 1);
    expect(s.dailyBestStreak, 2);
    expect(s.dailyDone, 3);
  });

  test('earnedIds gates score, food, length and daily thresholds', () {
    const r = RunResult(
      score: 210,
      foodEaten: 21,
      length: 24,
      isDaily: true,
      dailyCompleted: true,
      newBest: true,
    );
    final earned = earnedIds(r, _stats(runs: 3, totalFood: 120, dailyStreak: 1));
    expect(
        earned,
        containsAll(<String>{
          'first_run',
          'score_50',
          'score_100',
          'score_200',
          'food_100',
          'daily_first',
        }));
    expect(earned.contains('score_300'), false);
    expect(earned.contains('food_500'), false);
    expect(earned.contains('long_25'), false); // 24 segments is one short
    expect(earned.contains('runs_25'), false);
    expect(earned.contains('daily_7'), false);

    // A non-daily run never earns daily trophies.
    const plain = RunResult(
        score: 10,
        foodEaten: 1,
        length: 4,
        isDaily: false,
        dailyCompleted: false,
        newBest: false);
    expect(earnedIds(plain, _stats()).contains('daily_first'), false);
  });

  test('unlock persists and only reports fresh trophies', () async {
    final earned = {'first_run', 'score_50'};
    final fresh1 = await Trophies.unlock(earned);
    expect(fresh1.length, 2);
    final fresh2 = await Trophies.unlock(earned);
    expect(fresh2, isEmpty);
    expect(await Trophies.unlocked(), containsAll(earned));
  });

  test('snake skins gate on the right thresholds', () {
    expect(kSnakes[0].isUnlocked(Stats.empty), true); // Neon default
    expect(kSnakes[1].isUnlocked(Stats.empty), false);
    expect(kSnakes[1].isUnlocked(_stats(topScore: 100)), true); // Amber
    expect(kSnakes[2].isUnlocked(_stats(totalFood: 149)), false);
    expect(kSnakes[2].isUnlocked(_stats(totalFood: 150)), true); // Ice
    expect(kSnakes[3].isUnlocked(_stats(topScore: 199)), false);
    expect(kSnakes[3].isUnlocked(_stats(topScore: 200)), true); // Magma
    expect(kSnakes[4].isUnlocked(_stats(dailyDone: 3)), true); // Ghost
  });

  test('daily key and seed are stable for a calendar day', () {
    final d = DateTime(2026, 7, 12);
    expect(Daily.keyFor(d), '2026-07-12');
    expect(Daily.seedFor(d), 20260712);
    expect(Daily.seedFor(d), Daily.seedFor(DateTime(2026, 7, 12, 23, 59)));
    expect(Daily.seedFor(d) == Daily.seedFor(DateTime(2026, 7, 13)), false);
  });

  test('the same seed reproduces the exact same food sequence', () {
    List<Point<int>> sequence(int seed) {
      final g = SnakeModel(cols: 20, rows: 24, rng: Random(seed));
      final foods = <Point<int>>[g.food];
      for (var i = 0; i < 20; i++) {
        g.spawnFood();
        foods.add(g.food);
      }
      return foods;
    }

    final a = sequence(Daily.seedFor(DateTime(2026, 7, 12)));
    final b = sequence(Daily.seedFor(DateTime(2026, 7, 12)));
    expect(a, b);
    // Food never lands on the snake.
    final g = SnakeModel(cols: 20, rows: 24, rng: Random(7));
    for (var i = 0; i < 50; i++) {
      g.spawnFood();
      expect(g.body.contains(g.food), false);
    }
  });

  test('eating grows the snake and adds score', () {
    final g = SnakeModel(cols: 10, rows: 10, rng: Random(1));
    final head = g.body.first;
    g.food = Point(head.x + 1, head.y); // directly ahead (dir starts right)
    expect(g.step(), StepResult.ate);
    expect(g.score, 10);
    expect(g.foodsEaten, 1);
    expect(g.body.length, 4); // grew by one segment
    expect(g.body.first, Point(head.x + 1, head.y));
  });

  test('hitting a wall kills the snake', () {
    final g = SnakeModel(cols: 10, rows: 10, rng: Random(1));
    g.food = const Point(0, 9); // out of the way
    // Head starts at (5,5) heading right: 4 moves to the wall, 5th dies.
    for (var i = 0; i < 4; i++) {
      expect(g.step(), StepResult.moved);
    }
    expect(g.body.first, const Point(9, 5));
    expect(g.step(), StepResult.died);
    expect(g.alive, false);
  });

  test('running into your own body kills the snake', () {
    final g = SnakeModel(cols: 10, rows: 10, rng: Random(1));
    g.food = const Point(0, 9);
    // A hook shape: moving up from (5,5) bites the segment at (5,4).
    g.body
      ..clear()
      ..addAll(const [
        Point(5, 5),
        Point(4, 5),
        Point(4, 4),
        Point(5, 4),
        Point(6, 4),
      ]);
    g.dir = Dir.up;
    expect(g.step(), StepResult.died);
    expect(g.alive, false);
  });

  test('moving into the freed tail cell is not a collision', () {
    final g = SnakeModel(cols: 10, rows: 10, rng: Random(1));
    g.food = const Point(0, 9);
    // A 2x2 loop: the head chases the tail cell, which frees up this tick.
    g.body
      ..clear()
      ..addAll(const [
        Point(5, 5),
        Point(4, 5),
        Point(4, 4),
        Point(5, 4),
      ]);
    g.dir = Dir.up; // next is (5,4) — the tail, vacated this tick
    expect(g.step(), StepResult.moved);
    expect(g.alive, true);
  });
}
