import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/calendar_cache.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_events_page.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_cache.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

const _google = CalendarSource.google;
const _ms = CalendarSource.microsoft;

final _window = (
  startUtc: DateTime.utc(2026, 11, 15, 8),
  endUtc: DateTime.utc(2026, 12, 16, 8),
);

CalendarEvent _timed(
  String id, {
  String calendarId = 'cal-1',
  String title = 'Dentist',
  int hour = 14,
  TravelMode? travel,
  double? latitude,
  double? longitude,
}) => CalendarEvent(
  id: id,
  title: title,
  location: '1 A St',
  startsAt: DateTime.utc(2026, 11, 20, hour),
  endsAt: DateTime.utc(2026, 11, 20, hour + 1),
  calendarId: calendarId,
  calendarName: 'Personal',
  colorValue: 0xFF336699,
  travelModeOverride: travel,
  latitude: latitude,
  longitude: longitude,
);

CalendarEvent _allDay(String id) => CalendarEvent(
  id: id,
  title: 'Holiday',
  startsAt: DateTime(2026, 11, 26),
  endsAt: DateTime(2026, 11, 27),
  isAllDay: true,
  calendarId: 'cal-1',
  calendarName: 'Personal',
  colorValue: 0xFF336699,
  isWritable: false,
);

ProviderEventsPage _full(
  List<CalendarEvent> events, {
  String? token = 'tok-1',
}) =>
    ProviderEventsPage(upserts: events, nextSyncToken: token, fullResync: true);

ProviderEventsPage _delta({
  List<CalendarEvent> upserts = const [],
  Set<String> removed = const {},
  String? token = 'tok-2',
}) => ProviderEventsPage(
  upserts: upserts,
  removedIds: removed,
  nextSyncToken: token,
);

/// Returns the given instants one per call, then the last one again.
class _SteppingClock implements Clock {
  _SteppingClock(this._times);

  final List<DateTime> _times;
  int _i = 0;

  @override
  DateTime now() => _times[_i < _times.length - 1 ? _i++ : _i];
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final clockNow = DateTime.utc(2026, 11, 15, 9, 30);
  final clock = FixedClock(clockNow);

  void sharedSuite(String name, CalendarCache Function(Clock clock) make) {
    group('$name (shared contract)', () {
      late CalendarCache cache;
      setUp(() => cache = make(clock));

      test('empty: nothing cached, no state, no last success', () async {
        expect(await cache.eventsFor(_google, {'cal-1'}), isEmpty);
        expect(await cache.syncState(_google, 'cal-1'), isNull);
        expect(await cache.lastSuccess(_google), isNull);
      });

      test('eventsFor with no calendar ids is empty', () async {
        await cache.applyPage(
          _google,
          'cal-1',
          _full([_timed('google:cal-1:a')]),
          window: _window,
        );
        expect(await cache.eventsFor(_google, {}), isEmpty);
      });

      test('a full page stores events, token, window and times', () async {
        await cache.applyPage(
          _google,
          'cal-1',
          _full([_timed('google:cal-1:a'), _allDay('google:cal-1:b')]),
          window: _window,
        );
        final events = await cache.eventsFor(_google, {'cal-1'});
        expect(events.map((e) => e.id), hasLength(2));
        final state = (await cache.syncState(_google, 'cal-1'))!;
        expect(state.syncToken, 'tok-1');
        expect(state.windowStart, _window.startUtc);
        expect(state.windowEnd, _window.endUtc);
        expect(state.lastFullSyncAt, clockNow);
        expect(state.lastSuccessAt, clockNow);
        expect(await cache.lastSuccess(_google), clockNow);
      });

      test('events come back sorted by start, filtered by source and '
          'calendar', () async {
        await cache.applyPage(
          _google,
          'cal-1',
          _full([
            _timed('google:cal-1:late', hour: 18),
            _timed('google:cal-1:early', hour: 8),
          ]),
          window: _window,
        );
        await cache.applyPage(
          _google,
          'cal-2',
          _full([_timed('google:cal-2:x', calendarId: 'cal-2')]),
          window: _window,
        );
        await cache.applyPage(
          _ms,
          'cal-1',
          _full([_timed('ms:m1')]),
          window: _window,
        );
        expect((await cache.eventsFor(_google, {'cal-1'})).map((e) => e.id), [
          'google:cal-1:early',
          'google:cal-1:late',
        ]);
        expect(
          (await cache.eventsFor(_google, {'cal-1', 'cal-2'})).map((e) => e.id),
          containsAll(['google:cal-1:early', 'google:cal-2:x']),
        );
        expect((await cache.eventsFor(_ms, {'cal-1'})).map((e) => e.id), [
          'ms:m1',
        ]);
      });

      test('a full resync replaces the calendar rows and only those', () async {
        await cache.applyPage(
          _google,
          'cal-1',
          _full([_timed('google:cal-1:a'), _timed('google:cal-1:b')]),
          window: _window,
        );
        await cache.applyPage(
          _google,
          'cal-2',
          _full([_timed('google:cal-2:x', calendarId: 'cal-2')]),
          window: _window,
        );
        await cache.applyPage(
          _google,
          'cal-1',
          _full([_timed('google:cal-1:c')], token: 'tok-9'),
          window: _window,
        );
        expect((await cache.eventsFor(_google, {'cal-1'})).map((e) => e.id), [
          'google:cal-1:c',
        ]);
        expect((await cache.eventsFor(_google, {'cal-2'})), hasLength(1));
        expect((await cache.syncState(_google, 'cal-1'))!.syncToken, 'tok-9');
      });

      test('an incremental page upserts and removes', () async {
        await cache.applyPage(
          _google,
          'cal-1',
          _full([_timed('google:cal-1:a'), _timed('google:cal-1:b')]),
          window: _window,
        );
        await cache.applyPage(
          _google,
          'cal-1',
          _delta(
            upserts: [
              _timed('google:cal-1:b', title: 'Renamed'),
              _timed('google:cal-1:c'),
            ],
            removed: {'google:cal-1:a'},
          ),
        );
        final events = await cache.eventsFor(_google, {'cal-1'});
        expect(events.map((e) => e.id).toSet(), {
          'google:cal-1:b',
          'google:cal-1:c',
        });
        expect(events.firstWhere((e) => e.id.endsWith(':b')).title, 'Renamed');
        final state = (await cache.syncState(_google, 'cal-1'))!;
        expect(state.syncToken, 'tok-2');
        // The window and full-sync time are those of the last full fetch.
        expect(state.windowStart, _window.startUtc);
        expect(state.lastFullSyncAt, clockNow);
      });

      test('removing an unknown id is harmless', () async {
        await cache.applyPage(
          _google,
          'cal-1',
          _full([_timed('google:cal-1:a')]),
          window: _window,
        );
        await cache.applyPage(
          _google,
          'cal-1',
          _delta(removed: {'google:cal-1:nope'}),
        );
        expect(await cache.eventsFor(_google, {'cal-1'}), hasLength(1));
      });

      test('an incremental page needs a prior full sync', () async {
        await expectLater(
          cache.applyPage(_google, 'cal-1', _delta()),
          throwsStateError,
        );
        expect(await cache.eventsFor(_google, {'cal-1'}), isEmpty);
      });

      test('a full resync needs its window', () async {
        await expectLater(
          cache.applyPage(_google, 'cal-1', _full([])),
          throwsArgumentError,
        );
      });

      test('the travel override survives updates and resyncs', () async {
        await cache.applyPage(
          _google,
          'cal-1',
          _full([_timed('google:cal-1:a', travel: TravelMode.walking)]),
          window: _window,
        );
        await cache.applyPage(
          _google,
          'cal-1',
          _delta(upserts: [_timed('google:cal-1:a', title: 'Moved')]),
        );
        var event = (await cache.eventsFor(_google, {'cal-1'})).single;
        expect(event.title, 'Moved');
        expect(event.travelModeOverride, TravelMode.walking);
        await cache.applyPage(
          _google,
          'cal-1',
          _full([_timed('google:cal-1:a')]),
          window: _window,
        );
        event = (await cache.eventsFor(_google, {'cal-1'})).single;
        expect(event.travelModeOverride, TravelMode.walking);
      });

      test(
        'clearSource removes events and state of that source only',
        () async {
          await cache.applyPage(
            _google,
            'cal-1',
            _full([_timed('google:cal-1:a')]),
            window: _window,
          );
          await cache.applyPage(
            _ms,
            'cal-1',
            _full([_timed('ms:m1')]),
            window: _window,
          );
          await cache.clearSource(_google);
          expect(await cache.eventsFor(_google, {'cal-1'}), isEmpty);
          expect(await cache.syncState(_google, 'cal-1'), isNull);
          expect(await cache.lastSuccess(_google), isNull);
          expect(await cache.eventsFor(_ms, {'cal-1'}), hasLength(1));
          expect(await cache.syncState(_ms, 'cal-1'), isNotNull);
        },
      );

      test('the owner account is recorded per source', () async {
        expect(await cache.ownerAccountId(_google), isNull);
        await cache.setOwnerAccountId(_google, 'acct-1');
        await cache.setOwnerAccountId(_ms, 'acct-ms');
        expect(await cache.ownerAccountId(_google), 'acct-1');
        expect(await cache.ownerAccountId(_ms), 'acct-ms');

        await cache.setOwnerAccountId(_google, 'acct-2');
        expect(await cache.ownerAccountId(_google), 'acct-2');
      });

      test('setting the owner leaves the events alone', () async {
        await cache.applyPage(
          _google,
          'cal-1',
          _full([_timed('google:cal-1:a')]),
          window: _window,
        );
        await cache.setOwnerAccountId(_google, 'acct-1');
        expect(await cache.eventsFor(_google, {'cal-1'}), hasLength(1));
      });

      test('clearSource forgets the owner of that source only', () async {
        await cache.setOwnerAccountId(_google, 'acct-1');
        await cache.setOwnerAccountId(_ms, 'acct-ms');
        await cache.clearSource(_google);
        expect(await cache.ownerAccountId(_google), isNull);
        expect(await cache.ownerAccountId(_ms), 'acct-ms');
      });

      test('watchEventsFor with many calendars', () async {
        final ids = {for (var i = 0; i < 1200; i++) 'cal-$i'};
        await cache.applyPage(
          _google,
          'cal-1100',
          _full([_timed('google:cal-1100:a', calendarId: 'cal-1100')]),
          window: _window,
        );
        await cache.applyPage(
          _google,
          'other',
          _full([_timed('google:other:b', calendarId: 'other')]),
          window: _window,
        );

        final events = await cache.watchEventsFor(_google, ids).first;

        expect(events.map((e) => e.id), ['google:cal-1100:a']);
        expect((await cache.eventsFor(_google, ids)).map((e) => e.id), [
          'google:cal-1100:a',
        ]);
      });

      test(
        'clearSyncTokens keeps the events and forgets every token',
        () async {
          await cache.applyPage(
            _google,
            'cal-1',
            _full([_timed('google:cal-1:a')]),
            window: _window,
          );
          await cache.applyPage(
            _ms,
            'cal-1',
            _full([_timed('ms:m1')], token: 'delta-1'),
            window: _window,
          );
          await cache.clearSyncTokens();
          expect((await cache.syncState(_google, 'cal-1'))!.syncToken, isNull);
          expect((await cache.syncState(_ms, 'cal-1'))!.syncToken, isNull);
          expect(await cache.eventsFor(_google, {'cal-1'}), hasLength(1));
          expect(await cache.eventsFor(_ms, {'cal-1'}), hasLength(1));
        },
      );

      test('lastSuccess is the latest across the source calendars', () async {
        final later = DateTime.utc(2026, 11, 15, 12);
        final times = _SteppingClock([clockNow, later, clockNow]);
        final stepping = make(times);
        await stepping.applyPage(_google, 'a', _full([]), window: _window);
        await stepping.applyPage(_google, 'b', _full([]), window: _window);
        await stepping.applyPage(_ms, 'a', _full([]), window: _window);
        expect(await stepping.lastSuccess(_google), later);
        expect(await stepping.lastSuccess(_ms), clockNow);
        expect(
          (await stepping.syncState(_google, 'a'))!.lastSuccessAt,
          clockNow,
        );
      });
    });
  }

  sharedSuite('FakeCalendarCache', (c) => FakeCalendarCache(clock: c));

  sharedSuite('DriftCalendarCache', (c) {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    return DriftCalendarCache(db, clock: c);
  });

  group('DriftCalendarCache', () {
    late AppDatabase db;
    late DriftCalendarCache cache;
    setUp(() {
      db = AppDatabase.inMemory();
      cache = DriftCalendarCache(db, clock: clock);
    });
    tearDown(() => db.close());

    test('timed events round-trip as the same UTC instants', () async {
      final event = _timed('google:cal-1:a');
      await cache.applyPage(_google, 'cal-1', _full([event]), window: _window);
      final back = (await cache.eventsFor(_google, {'cal-1'})).single;
      expect(back, event);
      expect(back.startsAt.isUtc, isTrue);
      expect(back.endsAt.isUtc, isTrue);
    });

    test('all-day events round-trip as local dates, not UTC', () async {
      final event = _allDay('google:cal-1:b');
      await cache.applyPage(_google, 'cal-1', _full([event]), window: _window);
      final back = (await cache.eventsFor(_google, {'cal-1'})).single;
      expect(back, event);
      expect(back.startsAt, DateTime(2026, 11, 26));
      expect(back.endsAt, DateTime(2026, 11, 27));
      expect(back.startsAt.isUtc, isFalse);
      expect(back.isWritable, isFalse);
    });

    test('all optional fields round-trip, null stays null', () async {
      final event = CalendarEvent(
        id: 'ms:m1',
        title: 'No place',
        startsAt: DateTime.utc(2026, 11, 20, 9),
        endsAt: DateTime.utc(2026, 11, 20, 10),
        calendarId: 'cal-1',
        calendarName: 'Work',
        colorValue: 0xFF6A6F63,
        groupName: 'Family',
        travelModeOverride: TravelMode.transit,
      );
      await cache.applyPage(_ms, 'cal-1', _full([event]), window: _window);
      expect((await cache.eventsFor(_ms, {'cal-1'})).single, event);
      await cache.applyPage(
        _ms,
        'cal-1',
        _delta(
          upserts: [
            CalendarEvent(
              id: 'ms:m1',
              title: 'No place',
              startsAt: DateTime.utc(2026, 11, 20, 9),
              endsAt: DateTime.utc(2026, 11, 20, 10),
              calendarId: 'cal-1',
              calendarName: 'Work',
              colorValue: 0xFF6A6F63,
            ),
          ],
        ),
      );
      final back = (await cache.eventsFor(_ms, {'cal-1'})).single;
      expect(back.location, isNull);
      expect(back.groupName, isNull);
    });

    test(
      'B14-T2: coordinates round-trip exactly and a null stays null',
      () async {
        final near = _timed('google:cal-1:a', latitude: 41.9, longitude: 12.5);
        final none = _timed('google:cal-1:b', hour: 15);
        final far = _timed(
          'google:cal-1:c',
          hour: 16,
          latitude: -33.8688,
          longitude: 151.2093,
        );
        await cache.applyPage(
          _google,
          'cal-1',
          _full([near, none, far]),
          window: _window,
        );
        final back = await cache.eventsFor(_google, {'cal-1'});
        expect(back, [near, none, far]);
        expect(back[0].latitude, 41.9);
        expect(back[0].longitude, 12.5);
        expect(back[1].latitude, isNull);
        expect(back[1].longitude, isNull);
        expect(back[2].latitude, -33.8688);
        expect(back[2].longitude, 151.2093);
      },
    );

    test('rows are stamped with the fetch time in UTC', () async {
      await cache.applyPage(
        _google,
        'cal-1',
        _full([_timed('google:cal-1:a')]),
        window: _window,
      );
      final row = await db.select(db.cachedEvents).getSingle();
      expect(row.fetchedAt, clockNow);
      expect(row.fetchedAt.isUtc, isTrue);
      expect(row.source, 'google');
    });

    test('a page with more events than one SQL batch is applied', () async {
      final many = [
        for (var i = 0; i < 1200; i++) _timed('google:cal-1:e$i', hour: 8),
      ];
      await cache.applyPage(_google, 'cal-1', _full(many), window: _window);
      await cache.applyPage(
        _google,
        'cal-1',
        _delta(removed: {for (var i = 0; i < 1100; i++) 'google:cal-1:e$i'}),
      );
      expect(await cache.eventsFor(_google, {'cal-1'}), hasLength(100));
    });

    test('a failing page leaves the previous rows untouched', () async {
      await cache.applyPage(
        _google,
        'cal-1',
        _full([_timed('google:cal-1:a')]),
        window: _window,
      );
      // An incremental page for a calendar with no state throws before any
      // write; the transaction must not have changed other calendars.
      await expectLater(
        cache.applyPage(_google, 'cal-2', _delta()),
        throwsStateError,
      );
      expect(await cache.eventsFor(_google, {'cal-1'}), hasLength(1));
    });
  });

  group('FakeCalendarCache failure', () {
    test('every call throws the configured failure', () async {
      final fake = FakeCalendarCache(failure: StateError('disk'));
      await expectLater(fake.eventsFor(_google, {'a'}), throwsStateError);
      await expectLater(fake.clearSyncTokens(), throwsStateError);
    });
  });
}
