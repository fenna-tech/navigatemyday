// D2 edge cases for the window and day listing (spec R1, R2, R4).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/events/events_repository_provider.dart';
import 'package:navigatemyday/data/events/in_memory_events_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/providers/settings_controller_provider.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';

import '../../fixtures/events_fixtures.dart';

Map<String, List<String>> _days(List<CalendarEvent> events) {
  final settings = SettingsController();
  final container = ProviderContainer(
    overrides: [
      settingsControllerProvider.overrideWithValue(settings),
      clockProvider.overrideWithValue(FixedClock(eventsFixtureNow)),
      etaEstimatorProvider.overrideWithValue(const FixedEtaEstimator()),
      eventsRepositoryProvider.overrideWithValue(
        InMemoryEventsRepository(events),
      ),
    ],
  );
  addTearDown(() {
    container.dispose();
    settings.dispose();
  });
  container.listen(eventsProvider, (_, _) {});
  return {
    for (final g in container.read(eventsProvider.notifier).groupedEvents)
      g.dateKey: g.events.map((e) => e.id).toList(),
  };
}

void main() {
  group('D2 window edges', () {
    test('zero-length all-day event is listed on its start day only', () {
      expect(_days([zeroLengthAllDayEvent]), {
        '2026-11-17': ['zero-length-all-day'],
      });
    });

    test('all-day event that ended before today is excluded', () {
      expect(_days([endedAllDayEvent]), isEmpty);
    });

    test('all-day event running past the window end shows up to the last '
        'window day', () {
      final days = _days([pastWindowAllDayEvent]);
      // Window: Nov 15 + 30 days = Dec 15.
      expect(days.keys.first, '2026-12-14');
      expect(days.keys.last, '2026-12-15');
      expect(days.keys, hasLength(2));
    });

    test(
      'in-progress timed event that started yesterday shows under Today',
      () {
        final days = _days([inProgressStartedYesterdayEvent]);
        expect(days, {
          '2026-11-15': ['in-progress-yesterday'],
        });
      },
    );

    test('multi-night timed event that started before today shows on each '
        'remaining window day', () {
      final event = fixtureEvent(
        id: 'started-yesterday-multi-night',
        startsAt: fixtureDay(-1, 10, 0),
        endsAt: fixtureDay(2, 11, 0),
      );
      expect(_days([event]), {
        '2026-11-15': ['started-yesterday-multi-night'],
        '2026-11-16': ['started-yesterday-multi-night'],
        '2026-11-17': ['started-yesterday-multi-night'],
      });
    });

    test('timed event ending exactly at 00:00 two days later crosses one '
        'midnight and is listed once', () {
      final event = fixtureEvent(
        id: 'ends-at-midnight',
        startsAt: fixtureDay(1, 10, 0),
        endsAt: fixtureDay(3),
      );
      expect(_days([event]), {
        '2026-11-16': ['ends-at-midnight'],
      });
    });
  });
}
