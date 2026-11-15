import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_secure_store.dart';
import 'package:navigatemyday/data/storage/secure_store_provider.dart';
import 'package:navigatemyday/main.dart';

import 'fixtures/settings_fixtures.dart';

void main() {
  testWidgets('NavigateMyDayApp smoke test', (WidgetTester tester) async {
    // As `main()` wires it: the loaded settings override the initial
    // settings, and the secure store is overridden. No calendars, like dev.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...fxSettingsOverrides(
            settings: fxDemoSettings(),
            catalog: FakeCalendarCatalog.empty(),
          ),
          secureStoreProvider.overrideWithValue(FakeSecureStore()),
        ],
        child: const NavigateMyDayApp(),
      ),
    );
    // The default flavor opens the places database lazily; settle so its
    // zero-length startup timer fires before the test ends.
    await tester.pumpAndSettle();
    expect(find.text('Next Up'), findsWidgets);
  });
}
