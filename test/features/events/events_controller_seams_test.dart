import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/events/events_repository_provider.dart';
import 'package:navigatemyday/data/events/in_memory_events_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/providers/settings_controller_provider.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';

CalendarEvent _event(String id) => CalendarEvent(
  id: id,
  title: id,
  startsAt: DateTime(2026, 11, 15, 9).toUtc(),
  endsAt: DateTime(2026, 11, 15, 10).toUtc(),
  calendarId: 'cal',
  calendarName: 'Cal',
  colorValue: 0xFF000000,
);

final _containers = Expando<ProviderContainer>();

/// The events notifier over [repository], or over an in-memory repository
/// seeded with [initialEvents], at a fixed "now". Kept alive (as AppShell
/// does) until the test ends.
Events _controller({
  List<CalendarEvent>? initialEvents,
  InMemoryEventsRepository? repository,
}) {
  final settings = SettingsController();
  final container = ProviderContainer(
    overrides: [
      settingsControllerProvider.overrideWithValue(settings),
      clockProvider.overrideWithValue(FixedClock(DateTime(2026, 11, 15, 8))),
      eventsRepositoryProvider.overrideWithValue(
        repository ?? InMemoryEventsRepository(initialEvents ?? const []),
      ),
    ],
  );
  container.listen(eventsProvider, (_, _) {});
  addTearDown(() {
    container.dispose();
    settings.dispose();
  });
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
    test(
      'passing both initialEvents and repository trips the assert',
      () {
        expect(
          () => _controller(
            initialEvents: [_event('a')],
            repository: InMemoryEventsRepository(),
          ),
          throwsA(isA<AssertionError>()),
        );
      },
      skip:
          'PENDING PM: the EventsController constructor (and its '
          'initialEvents/repository assert) was removed in the Riverpod move; '
          'the data source is now the eventsRepositoryProvider override.',
    );

    test('initialEvents alone seeds the events', () {
      expect(_controller(initialEvents: [_event('a')]).events, [_event('a')]);
    });

    test('repository alone supplies the events', () {
      final repo = InMemoryEventsRepository([_event('r')]);
      expect(_controller(repository: repo).events, [_event('r')]);
    });
  });

  group('EventsController.setEvents', () {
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
