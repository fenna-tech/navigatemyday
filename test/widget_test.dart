import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/main.dart';

void main() {
  testWidgets('NavigateMyDayApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const NavigateMyDayApp());
    expect(find.text('Next Up'), findsWidgets);
  });
}
