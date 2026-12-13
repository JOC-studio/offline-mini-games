import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:memora/game/card_faces.dart';
import 'package:memora/game/daily.dart';
import 'package:memora/game/difficulty.dart';
import 'package:memora/game/memory_game_screen.dart';
import 'package:memora/services/badges.dart';
import 'package:memora/services/game_stats.dart';
import 'package:memora/services/prefs.dart';
import 'package:memora/theme.dart';

/// Full end-to-end playthroughs of the real game screen, driven purely
/// through taps — the exact input path a player uses.
///
/// A fixed [MemoryGameScreen.shuffleSeed] makes the deal deterministic, so
/// the test can rebuild the same deck with [buildDeck] and know exactly
/// which cards pair up.

const _seed = 777;

Future<void> _pumpGame(WidgetTester tester,
    {int level = 1, bool isDaily = false, int? seed}) async {
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: MemoryGameScreen(level: level, isDaily: isDaily, shuffleSeed: seed),
  ));
  await tester.pump();
}

/// index pairs (a, b) for every face in the reference deck.
List<(int, int)> _pairsFor(List<MemoryCard> deck) {
  final byFace = <CardFace, List<int>>{};
  for (var i = 0; i < deck.length; i++) {
    byFace.putIfAbsent(deck[i].face, () => []).add(i);
  }
  return [for (final v in byFace.values) (v[0], v[1])];
}

Future<void> _tapCard(WidgetTester tester, int i) async {
  await tester.tap(find.byKey(ValueKey('card$i')));
  await tester.pump(const Duration(milliseconds: 60));
}

/// Matches every pair by tapping known positions. 500ms per pair covers the
/// 380ms match-resolution timer.
Future<void> _playToWin(WidgetTester tester, List<MemoryCard> ref) async {
  for (final (a, b) in _pairsFor(ref)) {
    await _tapCard(tester, a);
    await _tapCard(tester, b);
    await tester.pump(const Duration(milliseconds: 500));
  }
  // Flush the post-win async writes (prefs, stats, badges) and animations.
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

bool _faceShown(WidgetTester tester, int i) =>
    find
        .descendant(
            of: find.byKey(ValueKey('card$i')), matching: find.byType(Icon))
        .evaluate()
        .isNotEmpty;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
      'win level 1 by tapping: overlay, badges, stats, perfect board, level up',
      (tester) async {
    await _pumpGame(tester, level: 1, seed: _seed);
    final ref = buildDeck(specForLevel(1), seed: _seed);
    await _playToWin(tester, ref);

    expect(find.text('Level 1 cleared!'), findsOneWidget);
    expect(find.text('Perfect board!'), findsOneWidget); // zero mismatches
    expect(find.text('Badges unlocked'), findsOneWidget);
    expect(find.text('First Match'), findsOneWidget);
    expect(find.text('Photographic'), findsOneWidget);
    expect(find.text('Quick Recall'), findsOneWidget);
    expect(find.textContaining('Next level'), findsOneWidget);

    final stats = await GameStats.load();
    expect(stats.boardsCleared, 1);
    expect(stats.pairsMatched, specForLevel(1).pairs);
    expect(stats.perfectBoards, 1);
    expect(stats.bestLevel, 2);
    expect(await Prefs.getLevel(), 2);
    expect(await Badges.unlocked(),
        containsAll(<String>{'first_clear', 'perfect', 'quick'}));

    // Unmount so the game timers are disposed before the test ends.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a mismatch flips both cards back and voids the perfect board',
      (tester) async {
    await _pumpGame(tester, level: 1, seed: _seed);
    final ref = buildDeck(specForLevel(1), seed: _seed);

    // Find two cards with different faces.
    final other =
        List.generate(ref.length, (i) => i).firstWhere((i) => ref[i].face != ref[0].face);
    await _tapCard(tester, 0);
    await _tapCard(tester, other);
    // Let both 280ms flip animations pass 90 degrees (still well before the
    // 800ms flip-back timer fires).
    await tester.pump(const Duration(milliseconds: 250));
    expect(_faceShown(tester, 0), true); // both briefly face up
    expect(_faceShown(tester, other), true);

    // Let the 800ms flip-back timer and the 280ms flip animation complete.
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 400));
    expect(_faceShown(tester, 0), false); // flipped back down
    expect(_faceShown(tester, other), false);

    // Now clear the board; the earlier miss must void the perfect flag.
    await _playToWin(tester, ref);
    expect(find.text('Level 1 cleared!'), findsOneWidget);
    expect(find.text('Perfect board!'), findsNothing);
    expect(find.text('Photographic'), findsNothing);

    final stats = await GameStats.load();
    expect(stats.boardsCleared, 1);
    expect(stats.perfectBoards, 0);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('daily deck win records the streak and shows the daily badge',
      (tester) async {
    final seed = Daily.seedFor(DateTime.now());
    await _pumpGame(tester, isDaily: true, seed: seed);
    expect(find.text('DAILY DECK'), findsOneWidget); // in-game chip
    final ref = buildDeck(Daily.spec, seed: seed);
    expect(ref.length, 20); // fixed 4x5 board
    await _playToWin(tester, ref);

    expect(find.text('Daily deck complete!'), findsOneWidget);
    expect(find.text('Fresh Page'), findsOneWidget); // daily badge
    expect(find.text('Done'), findsOneWidget);
    expect(find.textContaining('Next level'), findsNothing);

    final stats = await GameStats.load();
    expect(stats.dailyDone, 1);
    expect(stats.dailyStreak, 1);
    expect(stats.lastDaily, Daily.keyFor(DateTime.now()));
    expect(stats.bestLevel, 1); // daily does not climb the ladder
    expect(await Prefs.getLevel(), 1);
    expect((await Badges.unlocked()).contains('daily_first'), true);

    await tester.pumpWidget(const SizedBox());
  });
}
