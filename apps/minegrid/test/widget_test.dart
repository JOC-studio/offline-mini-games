import 'package:flutter_test/flutter_test.dart';
import 'package:minegrid/main.dart';

void main() {
  testWidgets('App boots to home with the difficulty list', (tester) async {
    await tester.pumpWidget(const MinegridApp());
    expect(find.text('Minegrid'), findsOneWidget);
    expect(find.text('Easy'), findsOneWidget);
    expect(find.text('Medium'), findsOneWidget);
    expect(find.text('Hard'), findsOneWidget);
  });
}
