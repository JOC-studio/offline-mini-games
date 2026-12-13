import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:colorpour/game/water_sort_screen.dart';
import 'package:colorpour/main.dart';
import 'package:colorpour/theme.dart';

void main() {
  testWidgets('App boots to home with a Play button', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ColorPourApp());
    await tester.pump();
    expect(find.text('Color Pour'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('How to play'), findsOneWidget);
  });

  testWidgets('Demo board renders two rows on a small phone, no overflow',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    // Simulate a small 360x640 portrait phone; overflow would fail the test.
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: const WaterSortScreen(demo: true),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('LEVEL'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
  });
}
