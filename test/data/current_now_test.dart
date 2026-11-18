import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/events/events_repository_provider.dart';
import 'package:navigatemyday/data/events/in_memory_events_repository.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';

import '../fixtures/events_fixtures.dart';
import '../fixtures/settings_fixtures.dart';
import '../support/calendar_test_overrides.dart';
import '../support/override_utils.dart';

class _MutableClock implements Clock {
  _MutableClock(this.current);
  DateTime current;
  @override
  DateTime now() => current;
}

void main() {
  group('CurrentNow.refresh', () {
    test('re-reads the clock but leaves sessionNow and the demo seed '
        'unchanged', () {
      final clock = _MutableClock(DateTime(2026, 11, 15, 9));
      final container = ProviderContainer(
        overrides: dedupeOverrides([
          clockProvider.overrideWithValue(clock),
          ...fxSettingsOverrides(settings: fxDemoSettings()),
        ]),
        retry: noProviderRetry,
      );
      addTearDown(container.dispose);
      container.listen(currentNowProvider, (_, _) {});
      container.listen(sessionNowProvider, (_, _) {});
      container.listen(eventsRepositoryProvider, (_, _) {});

      final seed = container.read(eventsRepositoryProvider);
      final seededIds = seed.loadEvents().map((e) => e.id).toList();

      clock.current = DateTime(2026, 11, 16, 0, 0, 1);
      container.read(currentNowProvider.notifier).refresh();

      expect(
        container.read(currentNowProvider),
        DateTime(2026, 11, 16, 0, 0, 1),
      );
      expect(container.read(sessionNowProvider), DateTime(2026, 11, 15, 9));
      expect(container.read(eventsRepositoryProvider), same(seed));
      expect(seed.loadEvents().map((e) => e.id), seededIds);
    });

    test('keeps events added through the events notifier and the same '
        'repository instance', () async {
      final clock = _MutableClock(fixtureDay(0, 9));
      final repository = InMemoryEventsRepository();
      final container = ProviderContainer(
        overrides: dedupeOverrides([
          clockProvider.overrideWithValue(clock),
          ...fxSettingsOverrides(settings: fxDemoSettings()),
          // The seed repository of the group events, as the notifier reads it.
          ...fxCalendarOverrides(),
          eventsRepositoryProvider.overrideWithValue(repository),
        ]),
        retry: noProviderRetry,
      );
      addTearDown(container.dispose);
      container.listen(eventsProvider, (_, _) {});

      // A group event: the local list is what a "now" refresh must keep.
      final added = fixtureEvent(
        id: 'added-in-session',
        startsAt: fixtureDay(3, 10),
        endsAt: fixtureDay(3, 11),
        groupName: 'Family Care',
      );
      await container.read(eventsProvider.notifier).addEvent(added);

      clock.current = fixtureDay(1, 0, 0, 1);
      container.read(currentNowProvider.notifier).refresh();

      final notifier = container.read(eventsProvider.notifier);
      expect(notifier.now, fixtureDay(1, 0, 0, 1));
      expect(container.read(eventsRepositoryProvider), same(repository));
      expect(notifier.events, [added]);
      expect(notifier.groupedEvents.expand((g) => g.events), contains(added));
    });
  });
}
