import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snaketrail/main.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('App boots to home with Play, Daily Run and Arcade entry',
      (tester) async {
    await tester.pumpWidget(const SnakeTrailApp());
    await tester.pump();
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Snake Trail'), findsOneWidget);
    expect(find.text('Daily Run'), findsOneWidget);
    expect(find.byTooltip('Arcade'), findsOneWidget);
  });
}
