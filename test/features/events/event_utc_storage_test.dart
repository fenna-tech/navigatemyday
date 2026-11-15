// R42: timed events are stored as UTC and converted to local for display and
// grouping; all-day events keep local calendar dates (D3).
//
// The test process timezone cannot be changed from inside a Dart test (it is
// fixed by the TZ environment variable at launch). The grouping test therefore
// picks instants that straddle a UTC date boundary and asserts against
// `toLocal()`: it is meaningful under any non-UTC TZ (for example
// `TZ=America/Los_Angeles flutter test`) and still passes under UTC.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/events/events_repository_provider.dart';
import 'package:navigatemyday/data/events/in_memory_events_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/providers/settings_controller_provider.dart';
import 'package:navigatemyday/features/places/models/place.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';

import '../../fixtures/events_fixtures.dart';

/// Events state at [eventsFixtureNow] over [initial], kept alive (as AppShell
/// does) until the container is disposed.
ProviderContainer _container(
  SettingsController settings,
  List<CalendarEvent> initial,
) {
  final container = ProviderContainer(
    overrides: [
      settingsControllerProvider.overrideWithValue(settings),
      clockProvider.overrideWithValue(FixedClock(eventsFixtureNow)),
      eventsRepositoryProvider.overrideWithValue(
        InMemoryEventsRepository(initial),
      ),
    ],
  );
  container.listen(eventsProvider, (_, _) {});
  return container;
}

CalendarEvent _raw({
  required DateTime startsAt,
  required DateTime endsAt,
  bool isAllDay = false,
}) => CalendarEvent(
  id: 'x',
  title: 'x',
  startsAt: startsAt,
  endsAt: endsAt,
  isAllDay: isAllDay,
  calendarId: 'google_primary',
  calendarName: 'Primary',
  colorValue: 0xFF2563EB,
);

void main() {
  group('CalendarEvent UTC assert (R42)', () {
    test('timed event with local DateTimes throws an AssertionError', () {
      // DateTime() is always flagged local (never UTC), in any zone.
      expect(
        () => _raw(
          startsAt: DateTime(2026, 11, 15, 10),
          endsAt: DateTime(2026, 11, 15, 11),
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('timed event with only one UTC bound throws an AssertionError', () {
      expect(
        () => _raw(
          startsAt: DateTime.utc(2026, 11, 15, 10),
          endsAt: DateTime(2026, 11, 15, 11),
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('timed event with UTC DateTimes is accepted', () {
      final e = _raw(
        startsAt: DateTime.utc(2026, 11, 15, 10),
        endsAt: DateTime.utc(2026, 11, 15, 11),
      );
      expect(e.startsAt.isUtc, isTrue);
    });

    test('all-day event with local calendar dates is accepted', () {
      final e = _raw(
        startsAt: DateTime(2026, 11, 20),
        endsAt: DateTime(2026, 11, 21),
        isAllDay: true,
      );
      expect(e.startsAt.isUtc, isFalse);
      expect(e.isAllDay, isTrue);
    });

    test('all-day event with UTC dates throws an AssertionError (R16)', () {
      expect(
        () => _raw(
          startsAt: DateTime.utc(2026, 11, 20),
          endsAt: DateTime.utc(2026, 11, 21),
          isAllDay: true,
        ),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('EventsController grouping (R42)', () {
    test(
      'timed events either side of a UTC date boundary group by local day',
      () {
        // 23:30 UTC on Nov 16 and 00:30 UTC on Nov 17: different UTC days, and
        // (for most zones) a different local split than UTC.
        final late = fixtureEvent(
          id: 'late',
          startsAt: DateTime.utc(2026, 11, 16, 23, 30),
          endsAt: DateTime.utc(2026, 11, 17, 0, 0),
        );
        final early = fixtureEvent(
          id: 'early',
          startsAt: DateTime.utc(2026, 11, 17, 0, 30),
          endsAt: DateTime.utc(2026, 11, 17, 1, 0),
        );
        final settings = SettingsController();
        final container = _container(settings, [late, early]);
        final controller = container.read(eventsProvider.notifier);
        addTearDown(() {
          container.dispose();
          settings.dispose();
        });

        String localKey(DateTime d) {
          final l = d.toLocal();
          String two(int n) => n.toString().padLeft(2, '0');
          return '${l.year}-${two(l.month)}-${two(l.day)}';
        }

        final expected = <String, List<String>>{};
        for (final e in [late, early]) {
          expected.putIfAbsent(localKey(e.startsAt), () => []).add(e.id);
        }
        final groups = controller.groupedEvents;
        // Events outside the window (in far-east/west zones) are skipped.
        final actual = {
          for (final g in groups) g.dateKey: g.events.map((e) => e.id).toList(),
        };
        for (final entry in expected.entries) {
          expect(actual[entry.key], entry.value, reason: entry.key);
        }
      },
    );
  });

  group('EventEditorSheet save (R42)', () {
    Future<Events> pumpWith(
      WidgetTester tester,
      List<CalendarEvent> initial,
    ) async {
      final settings = SettingsController();
      final places = PlacesController();
      final container = _container(settings, initial);
      final controller = container.read(eventsProvider.notifier);
      addTearDown(() {
        container.dispose();
        places.dispose();
        settings.dispose();
      });
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: EventsPage(placesController: places),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return controller;
    }

    Future<void> editAndSave(WidgetTester tester, String title) async {
      for (final label in [title, 'Edit', 'Save']) {
        final finder = find.text(label).first;
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }
    }

    testWidgets('saving an unchanged timed event keeps it as the same UTC '
        'instants', (tester) async {
      final original = locatedEvent;
      final controller = await pumpWith(tester, [original]);
      await editAndSave(tester, 'Located Event');

      final saved = controller.events.firstWhere((e) => e.id == 'located');
      expect(saved.startsAt.isUtc, isTrue);
      expect(saved.endsAt.isUtc, isTrue);
      expect(saved.startsAt, original.startsAt);
      expect(saved.endsAt, original.endsAt);
    });

    testWidgets('saving an unchanged all-day event leaves its local dates '
        'unchanged', (tester) async {
      final original = writableAllDayEvent;
      final controller = await pumpWith(tester, [original]);
      await editAndSave(tester, 'Writable All Day');

      final saved = controller.events.firstWhere(
        (e) => e.id == 'writable-all-day',
      );
      expect(saved.isAllDay, isTrue);
      expect(saved.startsAt.isUtc, isFalse);
      expect(saved.startsAt, original.startsAt);
      expect(saved.endsAt, original.endsAt);
    });
  });
}
