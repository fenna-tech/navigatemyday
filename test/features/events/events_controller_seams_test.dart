import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/events/in_memory_events_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';
import '../../support/override_utils.dart';

CalendarEvent _event(String id) => CalendarEvent(
  id: id,
  title: id,
  startsAt: DateTime(2026, 11, 15, 9).toUtc(),
  endsAt: DateTime(2026, 11, 15, 10).toUtc(),
  calendarId: 'cal',
  calendarName: 'Cal',
  colorValue: 0xFF000000,
  // Group events are the notifier's local list: the part a seed repository
  // and `setEvents` control (calendar events come from the sync repository).
  groupName: 'Care Team',
);

final _containers = Expando<ProviderContainer>();

/// The events notifier over [repository], or over an in-memory repository
/// seeded with [initialEvents], at a fixed "now". Kept alive (as AppShell
/// does) until the test ends.
Events _controller({
  List<CalendarEvent>? initialEvents,
  InMemoryEventsRepository? repository,
}) {
  final container = ProviderContainer(
    overrides: dedupeOverrides([
      ...fxSettingsOverrides(settings: fxDemoSettings()),
      clockProvider.overrideWithValue(FixedClock(DateTime(2026, 11, 15, 8))),
      etaEstimatorProvider.overrideWithValue(const FixedEtaEstimator()),
      ...fxCalendarOverrides(
        events: initialEvents ?? const [],
        eventsRepository: repository,
      ),
    ]),
    retry: noProviderRetry,
  );
  container.listen(eventsProvider, (_, _) {});
  addTearDown(container.dispose);
  final events = container.read(eventsProvider.notifier);
  _containers[events] = container;
  return events;
}

/// Calls [onChange] on every notification from [events] (the old
/// controller's `addListener`).
void _listen(Events events, void Function() onChange) {
  _containers[events]!.listen(eventsProvider, (_, _) => onChange());
}

void main() {
  group('EventsController.etaMinutesFor', () {
    test('null location returns null', () {
      expect(
        _controller().etaMinutesFor(location: null, mode: TravelMode.driving),
        isNull,
      );
    });

    test('empty location returns null', () {
      expect(
        _controller().etaMinutesFor(location: '', mode: TravelMode.driving),
        isNull,
      );
    });

    test('whitespace location returns null', () {
      expect(
        _controller().etaMinutesFor(
          location: ' \t\n ',
          mode: TravelMode.walking,
        ),
        isNull,
      );
    });

    test('non-blank location returns the fixed estimate for the mode', () {
      expect(
        _controller().etaMinutesFor(location: 'Oak', mode: TravelMode.walking),
        38,
      );
    });
  });

  group('EventsController constructor', () {
    test('initialEvents alone seeds the events', () {
      expect(_controller(initialEvents: [_event('a')]).events, [_event('a')]);
    });

    test('repository alone supplies the events', () {
      final repo = InMemoryEventsRepository([_event('r')]);
      expect(_controller(repository: repo).events, [_event('r')]);
    });
  });

  group('EventsController.setEvents (the local group list)', () {
    test('replaces existing contents with the given events', () {
      final c = _controller(initialEvents: [_event('a'), _event('b')]);
      c.setEvents([_event('c')]);
      expect(c.events.map((e) => e.id), ['c']);
    });

    test('with an empty list clears all events', () {
      final c = _controller(initialEvents: [_event('a')]);
      c.setEvents([]);
      expect(c.events, isEmpty);
    });

    test('notifies listeners', () {
      final c = _controller(initialEvents: [_event('a')]);
      var count = 0;
      _listen(c, () => count++);
      c.setEvents([_event('b')]);
      expect(count, 1);
    });
  });
}
