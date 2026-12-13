import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:minegrid/game/board_model.dart';
import 'package:minegrid/game/difficulty.dart';
import 'package:minegrid/game/minesweeper_screen.dart';
import 'package:minegrid/services/achievements.dart';
import 'package:minegrid/services/game_stats.dart';
import 'package:minegrid/services/prefs.dart';
import 'package:minegrid/theme.dart';

/// Full end-to-end playthroughs of the real game screen, driven purely
/// through taps — the exact input path a player uses.
///
/// A fixed [MinesweeperScreen.dailySeed] makes mine placement deterministic,
/// so the test can rebuild the same layout with [MineBoard.placeMines] and
/// know exactly which cells are safe.

const _seed = 777;
const _first = (4, 4); // first tap cell (row, col)

Rect _boardRect(WidgetTester tester) {
  // The 9x9 board is the only large square CustomPaint on screen.
  var best = Rect.zero;
  for (final e in find.byType(CustomPaint).evaluate()) {
    final box = e.renderObject;
    if (box is! RenderBox || !box.hasSize) continue;
    final r = box.localToGlobal(Offset.zero) & box.size;
    if ((r.width - r.height).abs() > 1 || r.width < 100) continue;
    if (r.width * r.height > best.width * best.height) best = r;
  }
  expect(best, isNot(Rect.zero));
  return best;
}

Future<void> _pumpGame(WidgetTester tester,
    {int? seed, bool isDaily = false}) async {
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: MinesweeperScreen(
      difficulty: Difficulty.easy,
      isDaily: isDaily,
      dailySeed: seed,
    ),
  ));
  await tester.pump();
}

/// Reference copy of the board the app will generate for [_seed]/[_first].
MineBoard _reference() =>
    MineBoard(rows: 9, cols: 9, mineCount: 10)
      ..placeMines(_first.$1, _first.$2, rng: Random(_seed));

bool _overlayUp() =>
    find.text('Grid cleared!').evaluate().isNotEmpty ||
    find.text('Daily complete!').evaluate().isNotEmpty ||
    find.text('You hit a mine').evaluate().isNotEmpty;

/// Taps every safe cell until the board is cleared.
Future<void> _playToWin(WidgetTester tester) async {
  final rect = _boardRect(tester);
  final cell = rect.width / 9;
  Offset center(int r, int c) =>
      rect.topLeft + Offset((c + 0.5) * cell, (r + 0.5) * cell);

  await tester.tapAt(center(_first.$1, _first.$2));
  await tester.pump();

  final ref = _reference();
  for (var r = 0; r < 9; r++) {
    for (var c = 0; c < 9; c++) {
      if (ref.mine[r][c]) continue;
      if (_overlayUp()) break;
      await tester.tapAt(center(r, c));
      await tester.pump();
    }
  }
  // Flush the post-win async writes (prefs, stats, achievements).
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('win a full game by tapping: overlay, awards, stats, best time',
      (tester) async {
    await _pumpGame(tester, seed: _seed);
    await _playToWin(tester);

    expect(find.text('Grid cleared!'), findsOneWidget);
    expect(find.text('New best time!'), findsOneWidget);
    expect(find.textContaining('unlocked'), findsOneWidget);
    expect(find.text('First Sweep'), findsOneWidget); // first win badge
    expect(find.text('Rookie'), findsOneWidget); // easy clear badge
    expect(find.text('Play again'), findsOneWidget);

    final stats = await GameStats.load();
    expect(stats.played, 1);
    expect(stats.won, 1);
    expect(stats.currentStreak, 1);
    expect(stats.winsFor(Difficulty.easy), 1);
    expect(await Prefs.getBestTime(Difficulty.easy), isNotNull);
    expect(
        await Achievements.unlocked(),
        containsAll(
            <String>{'first_win', 'win_easy', 'no_flag', 'speed_easy'}));
  });

  testWidgets('daily win records the daily streak and badge', (tester) async {
    await _pumpGame(tester, seed: _seed, isDaily: true);
    expect(find.text('DAILY CHALLENGE'), findsOneWidget); // in-game badge
    await _playToWin(tester);

    expect(find.text('Daily complete!'), findsOneWidget);
    expect(find.text('Daily Grind'), findsOneWidget); // daily badge

    final stats = await GameStats.load();
    expect(stats.dailyDone, 1);
    expect(stats.dailyStreak, 1);
    expect((await Achievements.unlocked()).contains('daily_first'), true);
  });

  testWidgets('hitting a mine loses, reveals mines and resets the streak',
      (tester) async {
    await _pumpGame(tester, seed: _seed);
    final rect = _boardRect(tester);
    final cell = rect.width / 9;
    Offset center(int r, int c) =>
        rect.topLeft + Offset((c + 0.5) * cell, (r + 0.5) * cell);

    await tester.tapAt(center(_first.$1, _first.$2));
    await tester.pump();

    // Tap a known mine from the reference layout.
    final ref = _reference();
    late final (int, int) mineCell;
    outer:
    for (var r = 0; r < 9; r++) {
      for (var c = 0; c < 9; c++) {
        if (ref.mine[r][c]) {
          mineCell = (r, c);
          break outer;
        }
      }
    }
    await tester.tapAt(center(mineCell.$1, mineCell.$2));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('You hit a mine'), findsOneWidget);
    expect(find.text('Play again'), findsOneWidget);

    final stats = await GameStats.load();
    expect(stats.played, 1);
    expect(stats.won, 0);
    expect(stats.currentStreak, 0);
  });

  testWidgets('flagging: long press and flag mode both toggle the counter',
      (tester) async {
    await _pumpGame(tester);
    final rect = _boardRect(tester);
    final cell = rect.width / 9;
    final corner = rect.topLeft + Offset(cell * 0.5, cell * 0.5);

    expect(find.text('10'), findsOneWidget); // MINES counter

    // Long press flags, long press again unflags.
    var g = await tester.startGesture(corner);
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    await g.up();
    await tester.pump();
    expect(find.text('9'), findsOneWidget);

    g = await tester.startGesture(corner);
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    await g.up();
    await tester.pump();
    expect(find.text('10'), findsOneWidget);

    // Flag mode: plain taps flag / unflag.
    await tester.tap(find.text('Flag mode'));
    await tester.pump();
    await tester.tapAt(corner);
    await tester.pump();
    expect(find.text('9'), findsOneWidget);

    // Flag mode off: tapping the flagged cell must NOT reveal it.
    await tester.tap(find.text('Flag mode'));
    await tester.pump();
    await tester.tapAt(corner);
    await tester.pump();
    expect(find.text('9'), findsOneWidget); // still flagged, nothing revealed
    expect(find.text('You hit a mine'), findsNothing);
  });
}
