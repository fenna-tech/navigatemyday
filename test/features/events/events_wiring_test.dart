import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_shell.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/events/events_repository_provider.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/data/fakes/fake_secure_store.dart';
import 'package:navigatemyday/data/storage/secure_store_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/ui/nav_pill.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/app_harness.dart';
import '../../support/calendar_test_overrides.dart';
import '../../support/override_utils.dart';

/// Returns a different instant on every call.
class _TickingClock implements Clock {
  int _calls = 0;

  @override
  DateTime now() => DateTime(2026, 11, 15, 8).add(Duration(days: _calls++));
}

ProviderContainer _containerOf(WidgetTester tester, Type anchor) =>
    ProviderScope.containerOf(tester.element(find.byType(anchor)));

void main() {
  group('eventsRepositoryForFlavor', () {
    final clock = FixedClock(eventsFixtureNow);

    test('demo profile gives the 4 sample events', () {
      final repo = eventsRepositoryForFlavor(AppFlavor.demo, clock);
      expect(repo.loadEvents(), hasLength(4));
    });

    for (final flavor in [AppFlavor.dev, AppFlavor.prod]) {
      test('${flavor.name} profile gives an empty list', () {
        expect(eventsRepositoryForFlavor(flavor, clock).loadEvents(), isEmpty);
      });
    }

    test('demo seed dates and notifier sessionNow are the same instant', () {
      final container = ProviderContainer(
        overrides: dedupeOverrides([
          clockProvider.overrideWithValue(_TickingClock()),
          ...fxSettingsOverrides(settings: fxDemoSettings()),
          ...fxCalendarOverrides(),
        ]),
        retry: noProviderRetry,
      );
      addTearDown(container.dispose);
      container.listen(eventsProvider, (_, _) {});

      final sessionNow = container.read(sessionNowProvider);
      final notifierNow = container.read(eventsProvider.notifier).now;
      expect(notifierNow, sessionNow);

      // The provider seeds from FixedClock(sessionNow); build the demo
      // repository the same way and check its dates are relative to that day.
      final repo = eventsRepositoryForFlavor(
        AppFlavor.demo,
        FixedClock(container.read(sessionNowProvider)),
      );
      final today = DateTime(
        notifierNow.toLocal().year,
        notifierNow.toLocal().month,
        notifierNow.toLocal().day,
      );
      final dentist = repo.loadEvents().firstWhere(
        (e) => e.id == 'sample-dentist',
      );
      expect(
        DateTime(
          dentist.startsAt.toLocal().year,
          dentist.startsAt.toLocal().month,
          dentist.startsAt.toLocal().day,
        ),
        today,
      );
    });
  });

  group('eventsRepositoryProvider', () {
    // The provider reads the const AppEnv.flavor, which cannot be injected,
    // so only the default (dev) flavor is observable through the provider.
    test('in the default flavor (dev) provides an empty repository', () {
      expect(AppEnv.flavor, AppFlavor.dev);
      final container = ProviderContainer(retry: noProviderRetry);
      addTearDown(container.dispose);
      expect(container.read(eventsRepositoryProvider).loadEvents(), isEmpty);
    });
  });

  group('AppShell state lifetime', () {
    testWidgets(
      'keeps events when the Events tab is unmounted (assisted care, no page '
      'bar)',
      (tester) async {
        final container = await pumpAppWithOverrides(tester, [
          ...fxPlacesOverrides(),
          ...fxSettingsOverrides(
            settings: fxDemoSettings().copyWith(
              assistedCareEnabled: true,
              showPageBar: false,
            ),
          ),
          ...fxCalendarOverrides(),
        ], size: const Size(800, 1200));
        expect(find.text('Events'), findsNothing); // no nav pill
        expect(find.byType(NavPill), findsNothing);

        // A group event: it lives in the notifier's local list.
        await container
            .read(eventsProvider.notifier)
            .addEvent(
              fixtureEvent(
                id: 'kept',
                startsAt: fixtureDay(0, 10),
                endsAt: fixtureDay(0, 11),
                groupName: 'Family Care',
              ),
            );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(container.read(eventsProvider).map((e) => e.id), ['kept']);
      },
    );

    testWidgets('resets events after onboarding is replayed and the shell '
        'remounts', (tester) async {
      await pumpAppWithOverrides(tester, [
        ...fxPlacesOverrides(),
        ...fxSettingsOverrides(settings: fxDemoSettings()),
        ...fxCalendarOverrides(),
        secureStoreProvider.overrideWithValue(FakeSecureStore()),
      ], size: const Size(800, 1200));
      expect(find.byType(AppShell), findsOneWidget);

      var container = _containerOf(tester, AppShell);
      final settings = container.read(settingsNotifierProvider.notifier);
      // A group event: the local list is dropped with the notifier (calendar
      // events live in the sync cache and come back).
      await container
          .read(eventsProvider.notifier)
          .addEvent(
            fixtureEvent(
              id: 'gone',
              startsAt: fixtureDay(0, 10),
              endsAt: fixtureDay(0, 11),
              groupName: 'Family Care',
            ),
          );
      expect(container.read(eventsProvider), hasLength(1));

      settings.replayOnboarding();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(AppShell), findsNothing);

      settings.completeOnboarding();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(AppShell), findsOneWidget);

      container = _containerOf(tester, AppShell);
      expect(container.read(eventsProvider), isEmpty);
    });
  });
}
