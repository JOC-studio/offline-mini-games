import 'package:flutter_test/flutter_test.dart';
import 'package:blockwell/main.dart';

void main() {
  testWidgets('App boots to home with a Play button', (tester) async {
    await tester.pumpWidget(const BlockwellApp());
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Blockwell'), findsOneWidget);
  });
}
