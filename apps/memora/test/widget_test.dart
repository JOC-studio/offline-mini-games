import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memora/game/memory_game_screen.dart';
import 'package:memora/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App boots to home with the level play button', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MemoraApp());
    await tester.pump();
    expect(find.text('Memora'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.textContaining('Level 1'), findsOneWidget);
    expect(find.text('How to play'), findsOneWidget);
  });

  testWidgets('Demo mode seeds a reproducible mid-game board', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(home: MemoryGameScreen(demo: true, level: 6)),
    );
    await tester.pump();
    expect(find.text('12'), findsOneWidget); // moves
    expect(find.text('00:47'), findsOneWidget); // time
    expect(find.text('Level 6'), findsOneWidget);
  });

  testWidgets('Flipping two cards counts one move and locks further input',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: MemoryGameScreen(level: 1),
      ),
    );
    await tester.pump();
    expect(find.text('0'), findsOneWidget); // moves start at 0

    await tester.tap(find.byKey(const ValueKey('card0')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('card1')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('1'), findsOneWidget); // two flips = one move

    // A third tap while the pair is resolving must be ignored.
    await tester.tap(find.byKey(const ValueKey('card2')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('card2')),
        matching: find.byType(Icon),
      ),
      findsNothing,
    );

    // Let the mismatch flip-back / match pop settle, then unmount so the
    // game timer is disposed before the test ends.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox());
  });
}
