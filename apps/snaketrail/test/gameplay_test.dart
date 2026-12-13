import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snaketrail/game/snake_game_screen.dart';
import 'package:snaketrail/game/snake_model.dart';
import 'package:snaketrail/services/game_stats.dart';
import 'package:snaketrail/services/trophies.dart';
import 'package:snaketrail/theme.dart';

/// Real playthroughs of the live game screen, driven through the same swipe
/// input path a player uses, with the game clock advanced via pump().
///
/// NOTE: debugShowCheckedModeBanner must stay false — the debug banner is a
/// full-screen CustomPaint that breaks size-based widget lookups.

Future<void> _pumpGame(WidgetTester tester,
    {bool isDaily = false, int? seed}) async {
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: SnakeGameScreen(isDaily: isDaily, dailySeed: seed),
  ));
  await tester.pump();
}

SnakeModel _model(WidgetTester tester) {
  final dynamic st = tester.state(find.byType(SnakeGameScreen));
  return st.modelForTest as SnakeModel;
}

Future<void> _swipe(WidgetTester tester, Offset delta) async {
  await tester.drag(find.byType(SnakeGameScreen), delta);
  await tester.pump();
}

/// Pumps game ticks until the snake dies (it is holding one direction into a
/// wall), then flushes the post-death async writes.
Future<void> _pumpToDeath(WidgetTester tester) async {
  final g = _model(tester);
  for (var i = 0; i < 40 && g.alive; i++) {
    await tester.pump(g.tickInterval);
  }
  expect(g.alive, false);
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('a run driven by swipes ends at the wall: overlay, stats and '
      'the first trophy', (tester) async {
    await _pumpGame(tester, seed: 99);
    expect(find.text('Swipe to start'), findsOneWidget);

    // Swipe up: starts the run and turns the snake upward.
    await _swipe(tester, const Offset(0, -80));
    expect(find.text('Swipe to start'), findsNothing);
    await _pumpToDeath(tester); // straight up into the top wall

    expect(find.text('Game over'), findsOneWidget);
    expect(find.text('Play again'), findsOneWidget);
    expect(find.text('First Bite'), findsOneWidget); // fresh trophy shown

    final stats = await GameStats.load();
    expect(stats.runs, 1);
    expect((await Trophies.unlocked()).contains('first_run'), true);
  });

  testWidgets('swipes actually steer the snake', (tester) async {
    await _pumpGame(tester, seed: 99);
    final g = _model(tester);
    expect(g.dir, Dir.right); // spawn direction

    await _swipe(tester, const Offset(0, -80)); // start + queue "up"
    final headBefore = g.body.first;
    await tester.pump(g.tickInterval);
    expect(g.dir, Dir.up);
    expect(g.body.first.y, headBefore.y - 1);

    await _swipe(tester, const Offset(-80, 0)); // queue "left"
    await tester.pump(g.tickInterval);
    expect(g.dir, Dir.left);

    // A 180° reversal must be ignored.
    await _swipe(tester, const Offset(80, 0));
    await tester.pump(g.tickInterval);
    expect(g.dir, Dir.left);

    await _pumpToDeath(tester); // ride left into the wall; no timer leaks
    expect(find.text('Game over'), findsOneWidget);
  });

  testWidgets('daily run: reaching the goal records the day and the trophy',
      (tester) async {
    await _pumpGame(tester, isDaily: true, seed: 20260712);
    expect(find.textContaining('DAILY RUN'), findsOneWidget);

    await _swipe(tester, const Offset(80, 0)); // any swipe starts; keep right
    final g = _model(tester);

    // Feed the snake by placing food directly ahead until the goal falls.
    var guard = 0;
    while (g.foodsEaten < 10 && g.alive && guard++ < 300) {
      final head = g.body.first;
      final d = g.dir.delta;
      final next = Point(head.x + d.x, head.y + d.y);
      final inBounds =
          next.x >= 0 && next.x < g.cols && next.y >= 0 && next.y < g.rows;
      if (!inBounds) {
        // Steer away from the wall, then let the turn tick through.
        await _swipe(tester,
            head.y > 2 ? const Offset(0, -60) : const Offset(0, 60));
        await tester.pump(g.tickInterval);
        continue;
      }
      g.food = next;
      await tester.pump(g.tickInterval);
    }
    expect(g.score >= 100, true);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('DAILY GOAL REACHED'), findsOneWidget);

    await _pumpToDeath(tester);
    expect(find.text('Daily run complete!'), findsOneWidget);
    expect(find.text('Day One'), findsOneWidget); // daily trophy

    final stats = await GameStats.load();
    expect(stats.dailyDone, 1);
    expect(stats.dailyStreak, 1);
    expect(stats.totalFood >= 10, true);
    expect((await Trophies.unlocked()).contains('daily_first'), true);
  });
}
