import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/ui/home_header.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_secure_store.dart';
import 'package:navigatemyday/data/storage/secure_store_provider.dart';

import 'fixtures/settings_fixtures.dart';
import 'support/app_harness.dart';

void main() {
  testWidgets('NavigateMyDayApp smoke test', (WidgetTester tester) async {
    // As `main()` wires it: the loaded settings override the initial
    // settings, and the secure store is overridden. No calendars, like dev.
    await pumpAppWithOverrides(tester, [
      ...fxSettingsOverrides(
        settings: fxDemoSettings(),
        catalog: FakeCalendarCatalog.empty(),
      ),
      secureStoreProvider.overrideWithValue(FakeSecureStore()),
    ]);
    // The default flavor opens the places database lazily; settle so its
    // zero-length startup timer fires before the test ends.
    await tester.pumpAndSettle();
    expect(find.byType(HomeHeader), findsOneWidget);
  });
}
