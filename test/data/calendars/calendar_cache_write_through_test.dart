import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/calendar_cache.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_events_page.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_cache.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

import 'calendar_test_support.dart';

const _google = CalendarSource.google;

final _window = (
  startUtc: DateTime.utc(2026, 11, 15, 8),
  endUtc: DateTime.utc(2026, 12, 16, 8),
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  for (final backend in ['fake cache', 'drift cache']) {
    group('$backend: write-through and watch', () {
      late CalendarCache cache;
      AppDatabase? db;

      setUp(() {
        if (backend == 'fake cache') {
          db = null;
          cache = FakeCalendarCache();
        } else {
          db = AppDatabase.inMemory();
          cache = DriftCalendarCache(db!);
        }
      });

      tearDown(() async => db?.close());

      Future<void> seed() => cache.applyPage(
        _google,
        'cal-1',
        ProviderEventsPage(
          upserts: [timedEvent('google:cal-1:e1')],
          nextSyncToken: 't1',
          fullResync: true,
        ),
        window: _window,
      );

      test(
        'putEvent inserts under the event calendar, without sync state',
        () async {
          await cache.putEvent(
            _google,
            timedEvent('google:cal-9:e9', calendarId: 'cal-9'),
          );
          expect((await cache.eventsFor(_google, {'cal-9'})).map((e) => e.id), [
            'google:cal-9:e9',
          ]);
          expect(await cache.syncState(_google, 'cal-9'), isNull);
        },
      );

      test('putEvent replaces an existing row', () async {
        await seed();
        await cache.putEvent(
          _google,
          timedEvent('google:cal-1:e1', title: 'Renamed'),
        );
        final events = await cache.eventsFor(_google, {'cal-1'});
        expect(events.single.title, 'Renamed');
        // The sync state is untouched.
        expect((await cache.syncState(_google, 'cal-1'))!.syncToken, 't1');
      });

      test(
        'putEvent with replacesId removes the old row, keeps the override',
        () async {
          await seed();
          await cache.setTravelModeOverride(
            'google:cal-1:e1',
            TravelMode.cycling,
          );

          await cache.putEvent(
            _google,
            timedEvent('google:cal-1:e1b'),
            replacesId: 'google:cal-1:e1',
          );

          final events = await cache.eventsFor(_google, {'cal-1'});
          expect(events.map((e) => e.id), ['google:cal-1:e1b']);
          expect(events.single.travelModeOverride, TravelMode.cycling);
        },
      );

      test('putEvent keeps the override of the same id', () async {
        await seed();
        await cache.setTravelModeOverride(
          'google:cal-1:e1',
          TravelMode.walking,
        );
        await cache.putEvent(_google, timedEvent('google:cal-1:e1'));
        final event = (await cache.eventsFor(_google, {'cal-1'})).single;
        expect(event.travelModeOverride, TravelMode.walking);
      });

      test('removeEvent deletes one row and ignores unknown ids', () async {
        await seed();
        await cache.removeEvent('nope');
        expect(await cache.eventsFor(_google, {'cal-1'}), hasLength(1));
        await cache.removeEvent('google:cal-1:e1');
        expect(await cache.eventsFor(_google, {'cal-1'}), isEmpty);
      });

      test('setTravelModeOverride sets and clears', () async {
        await seed();
        await cache.setTravelModeOverride(
          'google:cal-1:e1',
          TravelMode.transit,
        );
        expect(
          (await cache.eventById('google:cal-1:e1'))!.travelModeOverride,
          TravelMode.transit,
        );
        await cache.setTravelModeOverride('google:cal-1:e1', null);
        expect(
          (await cache.eventById('google:cal-1:e1'))!.travelModeOverride,
          isNull,
        );
      });

      test('eventById is null for an unknown id', () async {
        expect(await cache.eventById('nope'), isNull);
      });

      test('watchEventsFor emits now and after every kind of change', () async {
        final seen = <List<String>>[];
        final sub = cache
            .watchEventsFor(_google, {'cal-1'})
            .listen((events) => seen.add([for (final e in events) e.id]));
        addTearDown(sub.cancel);
        await pumpEventQueue();
        expect(seen.last, isEmpty);

        await seed();
        await pumpEventQueue();
        expect(seen.last, ['google:cal-1:e1']);

        await cache.putEvent(_google, timedEvent('google:cal-1:e2', hour: 16));
        await pumpEventQueue();
        expect(seen.last, ['google:cal-1:e1', 'google:cal-1:e2']);

        await cache.removeEvent('google:cal-1:e1');
        await pumpEventQueue();
        expect(seen.last, ['google:cal-1:e2']);

        await cache.clearSource(_google);
        await pumpEventQueue();
        expect(seen.last, isEmpty);
      });

      test('watchEventsFor with no calendars emits an empty list', () async {
        expect(await cache.watchEventsFor(_google, {}).first, isEmpty);
      });
    });
  }
}
