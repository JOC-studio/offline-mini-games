import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:colorpour/game/daily.dart';
import 'package:colorpour/game/level_generator.dart';
import 'package:colorpour/game/water_model.dart';
import 'package:colorpour/game/water_sort_screen.dart';
import 'package:colorpour/services/achievements.dart';
import 'package:colorpour/services/game_stats.dart';
import 'package:colorpour/services/prefs.dart';
import 'package:colorpour/theme.dart';

/// Full end-to-end playthroughs of the real game screen, driven purely
/// through tube taps — the exact input path a player uses.
///
/// The deal is deterministic (seeded generator), so a DFS solver on the same
/// deal yields a pour sequence the test replays tap by tap.

/// Depth-first solver that returns the exact (from, to) pour sequence, using
/// the in-game pour rule (a pour always moves `min(top run, free space)`).
List<(int, int)>? solvePuzzle(List<Tube> deal) {
  final s = [for (final t in deal) List<int>.of(t.units)];
  final seen = <String>{};
  final path = <(int, int)>[];

  bool solved(List<List<int>> st) => st.every((t) =>
      t.isEmpty ||
      (t.length == Tube.capacity && t.every((u) => u == t.first)));

  String key(List<List<int>> st) {
    final parts = [for (final t in st) t.join(',')]..sort();
    return parts.join('|');
  }

  bool dfs(List<List<int>> st) {
    if (solved(st)) return true;
    if (!seen.add(key(st))) return false;
    final toFilled = <List<int>>[]; // [from, to, count]
    final toEmpty = <List<int>>[];
    for (var from = 0; from < st.length; from++) {
      final a = st[from];
      if (a.isEmpty) continue;
      final color = a.last;
      var run = 0;
      for (var i = a.length - 1; i >= 0 && a[i] == color; i--) {
        run++;
      }
      final uniform = run == a.length;
      if (uniform && a.length == Tube.capacity) continue;
      var emptyUsed = false;
      for (var to = 0; to < st.length; to++) {
        if (to == from) continue;
        final b = st[to];
        if (b.length == Tube.capacity) continue;
        if (b.isEmpty) {
          if (uniform || emptyUsed) continue;
          emptyUsed = true;
          toEmpty.add([from, to, run]);
        } else if (b.last == color) {
          toFilled.add([from, to, min(run, Tube.capacity - b.length)]);
        }
      }
    }
    for (final m in [...toFilled, ...toEmpty]) {
      final a = st[m[0]];
      final b = st[m[1]];
      for (var i = 0; i < m[2]; i++) {
        b.add(a.removeLast());
      }
      path.add((m[0], m[1]));
      if (dfs(st)) return true;
      path.removeLast();
      for (var i = 0; i < m[2]; i++) {
        a.add(b.removeLast());
      }
    }
    return false;
  }

  return dfs(s) ? path : null;
}

Future<void> _pumpGame(WidgetTester tester,
    {int level = 1, bool isDaily = false, int? dailySeed}) async {
  // debugShowCheckedModeBanner must stay off: the banner's full-screen
  // CustomPaint breaks size-based widget lookups.
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: WaterSortScreen(
        initialLevel: level, isDaily: isDaily, dailySeed: dailySeed),
  ));
  await tester.pump();
}

Future<void> _tapPour(WidgetTester tester, (int, int) move) async {
  await tester.tap(find.byKey(ValueKey('tube${move.$1}')));
  await tester.pump();
  await tester.tap(find.byKey(ValueKey('tube${move.$2}')));
  await tester.pump();
}

/// Flushes the post-win async writes and the 350ms celebration delay.
Future<void> _settleWin(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('win level 1 for real by tapping tubes: overlay, milestones, '
      'stats and saved level', (tester) async {
    final moves = solvePuzzle(generateLevel(1));
    expect(moves, isNotNull, reason: 'level 1 must be solvable');

    await _pumpGame(tester, level: 1);
    expect(find.text('LEVEL'), findsOneWidget);
    for (final m in moves!) {
      await _tapPour(tester, m);
    }
    await _settleWin(tester);

    expect(find.text('Level 1 cleared!'), findsOneWidget);
    expect(find.text('Perfect solve, no undo'), findsOneWidget);
    expect(find.textContaining('unlocked'), findsOneWidget);
    expect(find.text('First Pour'), findsOneWidget);
    expect(find.text('Clean Hands'), findsOneWidget);
    expect(find.text('Next level'), findsOneWidget);

    final stats = await GameStats.load();
    expect(stats.solved, 1);
    expect(stats.perfect, 1);
    expect(await Prefs.getLevel(), 2);
    expect(await Prefs.getBestLevel(), 2);
    expect(
        await Achievements.unlocked(),
        containsAll(<String>{'first_pour', 'clean_hands', 'quick_mix'}));
  });

  testWidgets('daily mix win records the daily streak and badge',
      (tester) async {
    final seed = Daily.seedFor(DateTime(2026, 7, 12));
    final moves = solvePuzzle(generateDaily(seed));
    expect(moves, isNotNull, reason: 'the daily deal must be solvable');

    await _pumpGame(tester, isDaily: true, dailySeed: seed);
    expect(find.text('DAILY MIX'), findsOneWidget); // in-game badge
    for (final m in moves!) {
      await _tapPour(tester, m);
    }
    await _settleWin(tester);

    expect(find.text('Daily mix complete!'), findsOneWidget);
    expect(find.text('Fresh Batch'), findsOneWidget); // daily milestone
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Next level'), findsNothing); // dailies do not advance

    final stats = await GameStats.load();
    expect(stats.dailyDone, 1);
    expect(stats.dailyStreak, 1);
    expect(stats.solved, 1);
    expect(await Prefs.getLevel(), 1); // level track untouched
    expect((await Achievements.unlocked()).contains('daily_first'), true);
  });

  testWidgets('using undo forfeits the perfect solve', (tester) async {
    final moves = solvePuzzle(generateLevel(1))!;

    await _pumpGame(tester, level: 1);
    // Make the first pour, take it back, then solve from scratch.
    await _tapPour(tester, moves.first);
    await tester.tap(find.byTooltip('Undo'));
    await tester.pump();
    for (final m in moves) {
      await _tapPour(tester, m);
    }
    await _settleWin(tester);

    expect(find.text('Level 1 cleared!'), findsOneWidget);
    expect(find.text('Perfect solve, no undo'), findsNothing);

    final stats = await GameStats.load();
    expect(stats.solved, 1);
    expect(stats.perfect, 0);
    expect(
        (await Achievements.unlocked()).contains('clean_hands'), false);
  });
}
