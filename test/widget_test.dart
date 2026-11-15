import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/main.dart';

void main() {
  testWidgets('NavigateMyDayApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const NavigateMyDayApp());
    // The default flavor opens the places database lazily; settle so its
    // zero-length startup timer fires before the test ends.
    await tester.pumpAndSettle();
    expect(find.text('Next Up'), findsWidgets);
  });
}
