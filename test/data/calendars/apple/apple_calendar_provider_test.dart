import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/apple/apple_calendar_provider.dart';
import 'package:navigatemyday/data/calendars/apple/eventkit_channel.dart';
import 'package:navigatemyday/data/calendars/apple/models/eventkit_models.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/fakes/fake_eventkit_api.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

const _home = EventKitCalendarDto(
  id: 'cal-home',
  title: 'Home',
  accountLabel: 'iCloud',
  allowsContentModifications: true,
  colorValue: 0xFF336699,
);
const _holidays = EventKitCalendarDto(
  id: 'cal-holidays',
  title: 'Holidays',
  accountLabel: 'Subscribed',
  allowsContentModifications: false,
  colorValue: 0xFFCC0000,
);

final _window = (
  startUtc: DateTime.utc(2026, 11, 15, 8),
  endUtc: DateTime.utc(2026, 12, 16, 8),
);

final _nov20 = DateTime.utc(2026, 11, 20, 14);

EventKitEventDto _timed({
  String id = 'e1',
  String calendarId = 'cal-home',
  String title = 'Dentist',
  String? location = '1 A St',
  bool recurring = false,
  DateTime? start,
  double? latitude,
  double? longitude,
}) {
  final s = start ?? _nov20;
  return EventKitEventDto(
    eventIdentifier: id,
    calendarId: calendarId,
    title: title,
    location: location,
    isAllDay: false,
    isRecurring: recurring,
    occurrenceStartMs: s.millisecondsSinceEpoch,
    startMs: s.millisecondsSinceEpoch,
    endMs: s.add(const Duration(hours: 1)).millisecondsSinceEpoch,
    latitude: latitude,
    longitude: longitude,
  );
}

EventKitEventDto _allDay({
  String id = 'e2',
  String calendarId = 'cal-home',
  int startD = 26,
  int endD = 26,
}) => EventKitEventDto(
  eventIdentifier: id,
  calendarId: calendarId,
  title: 'Holiday',
  isAllDay: true,
  occurrenceStartMs: DateTime(2026, 11, startD).millisecondsSinceEpoch,
  startY: 2026,
  startM: 11,
  startD: startD,
  endY: 2026,
  endM: 11,
  endD: endD,
);

CalendarEvent _event({
  String id = 'apple:e1',
  String calendarId = 'cal-home',
  String title = 'Dentist',
  String? location = '1 A St',
}) => CalendarEvent(
  id: id,
  title: title,
  location: location,
  startsAt: _nov20,
  endsAt: _nov20.add(const Duration(hours: 1)),
  calendarId: calendarId,
  calendarName: 'Home',
  colorValue: 0xFF336699,
  groupName: 'Care team',
  travelModeOverride: TravelMode.walking,
);

void main() {
  late FakeEventKitApi api;
  late AppleCalendarProvider provider;

  setUp(() {
    api = FakeEventKitApi(
      calendarList: [_home, _holidays],
      defaultCalendar: 'cal-home',
    );
    provider = AppleCalendarProvider(api: api, platform: TargetPlatform.iOS);
  });

  AppFailure failureOf<T>(Result<T, AppFailure> result) {
    expect(result, isA<Err<T, AppFailure>>());
    return result.errorOrNull!;
  }

  group('platform', () {
    test('is configured on iOS only', () {
      expect(provider.isConfigured, isTrue);
      expect(provider.source, CalendarSource.apple);
      for (final p in [TargetPlatform.android, TargetPlatform.macOS]) {
        expect(
          AppleCalendarProvider(api: api, platform: p).isConfigured,
          isFalse,
        );
      }
    });

    test(
      'every call off iOS is notConfigured and never touches the api',
      () async {
        final android = AppleCalendarProvider(
          api: api,
          platform: TargetPlatform.android,
        );
        expect(failureOf(await android.restore()), isA<NotConfiguredFailure>());
        expect(failureOf(await android.signIn()), isA<NotConfiguredFailure>());
        expect(failureOf(await android.signOut()), isA<NotConfiguredFailure>());
        expect(
          failureOf(await android.calendars()),
          isA<NotConfiguredFailure>(),
        );
        expect(
          failureOf(
            await android.events(calendarId: 'cal-home', window: _window),
          ),
          isA<NotConfiguredFailure>(),
        );
        expect(
          failureOf(await android.createEvent(_event())),
          isA<NotConfiguredFailure>(),
        );
        expect(
          failureOf(await android.updateEvent(_event())),
          isA<NotConfiguredFailure>(),
        );
        expect(
          failureOf(await android.deleteEvent(_event())),
          isA<NotConfiguredFailure>(),
        );
        expect(api.calls, isEmpty);
      },
    );

    test('a missing native channel is notConfigured', () async {
      api.failures['authorizationStatus'] = const EventKitException(
        EventKitErrorCode.unavailable,
      );
      expect(failureOf(await provider.restore()), isA<NotConfiguredFailure>());
    });
  });

  group('restore', () {
    test('fullAccess restores the iCloud account', () async {
      final account = (await provider.restore()).valueOrNull!;
      expect(account.source, CalendarSource.apple);
      expect(account.accountId, 'eventkit');
      expect(account.label, 'iCloud');
    });

    test('notDetermined is no account and shows no prompt', () async {
      api.status = EventKitAuthStatus.notDetermined;
      expect((await provider.restore()).valueOrNull, isNull);
      expect(await provider.restore(), isA<Ok<Object?, AppFailure>>());
      expect(api.calls, isNot(contains('requestFullAccess')));
    });

    test('denied, restricted and writeOnly are forbidden', () async {
      for (final status in [
        EventKitAuthStatus.denied,
        EventKitAuthStatus.restricted,
        EventKitAuthStatus.writeOnly,
      ]) {
        api.status = status;
        expect(failureOf(await provider.restore()), isA<ForbiddenFailure>());
      }
    });

    test('a failing status call is an Err, not an exception', () async {
      api.failures['authorizationStatus'] = const EventKitException(
        EventKitErrorCode.failed,
      );
      expect(failureOf(await provider.restore()), isA<UnknownFailure>());
    });

    test('a malformed status is invalidResponse', () async {
      api.failures['authorizationStatus'] = const EventKitException(
        EventKitErrorCode.malformed,
      );
      expect(
        failureOf(await provider.restore()),
        isA<InvalidResponseFailure>(),
      );
    });
  });

  group('signIn', () {
    test('granting full access returns the account', () async {
      api.status = EventKitAuthStatus.notDetermined;
      api.requestResult = EventKitAuthStatus.fullAccess;
      final result = await provider.signIn();
      expect(result.valueOrNull!.accountId, 'eventkit');
      expect(api.calls, ['requestFullAccess']);
    });

    test('a refusal is forbidden', () async {
      api.status = EventKitAuthStatus.notDetermined;
      api.requestResult = EventKitAuthStatus.denied;
      expect(failureOf(await provider.signIn()), isA<ForbiddenFailure>());
    });

    test('add-only access is forbidden (it cannot read)', () async {
      api.requestResult = EventKitAuthStatus.writeOnly;
      expect(failureOf(await provider.signIn()), isA<ForbiddenFailure>());
    });

    test('an unanswered prompt is cancelled', () async {
      api.status = EventKitAuthStatus.notDetermined;
      expect(failureOf(await provider.signIn()), isA<CancelledFailure>());
    });

    test('a failing request is an Err', () async {
      api.failures['requestFullAccess'] = const EventKitException(
        EventKitErrorCode.failed,
      );
      expect(failureOf(await provider.signIn()), isA<UnknownFailure>());
    });
  });

  test('signOut succeeds and changes nothing in EventKit', () async {
    expect(await provider.signOut(), isA<Ok<void, AppFailure>>());
    expect(api.calls, isEmpty);
    api.status = EventKitAuthStatus.denied;
    expect(await provider.signOut(), isA<Ok<void, AppFailure>>());
  });

  group('calendars', () {
    test('maps and sorts by name, case-insensitive', () async {
      api.calendarList = [
        _holidays,
        _home.copyWith(id: 'b', title: 'work'),
        _home.copyWith(id: 'a', title: 'Birthdays', accountLabel: ''),
      ];
      final list = (await provider.calendars()).valueOrNull!;
      expect(list.map((c) => c.name), ['Birthdays', 'Holidays', 'work']);
      expect(list[0].accountLabel, 'iCloud', reason: 'empty source falls back');
      expect(list[1].accountLabel, 'Subscribed');
      expect(list[1].isWritable, isFalse);
      expect(list[1].colorValue, 0xFFCC0000);
      expect(list[2].isWritable, isTrue);
    });

    test('no calendars is an empty list', () async {
      api.calendarList = [];
      expect((await provider.calendars()).valueOrNull, isEmpty);
    });

    test('not asked yet is signedOut; refused is forbidden', () async {
      api.status = EventKitAuthStatus.notDetermined;
      expect(failureOf(await provider.calendars()), isA<SignedOutFailure>());
      api.status = EventKitAuthStatus.denied;
      expect(failureOf(await provider.calendars()), isA<ForbiddenFailure>());
      expect(api.calls, isNot(contains('calendars')));
    });

    test('a malformed answer is invalidResponse', () async {
      api.failures['calendars'] = const EventKitException(
        EventKitErrorCode.malformed,
      );
      expect(
        failureOf(await provider.calendars()),
        isA<InvalidResponseFailure>(),
      );
    });

    test('defaultCalendarId passes through and honors access', () async {
      expect((await provider.defaultCalendarId()).valueOrNull, 'cal-home');
      api.status = EventKitAuthStatus.denied;
      expect(
        failureOf(await provider.defaultCalendarId()),
        isA<ForbiddenFailure>(),
      );
    });
  });

  group('events', () {
    test('returns a full snapshot with no sync token', () async {
      api.eventList = [_timed()];
      final page = (await provider.events(
        calendarId: 'cal-home',
        window: _window,
        syncToken: 'ignored',
      )).valueOrNull!;
      expect(page.fullResync, isTrue);
      expect(page.nextSyncToken, isNull);
      expect(page.removedIds, isEmpty);
      expect(api.eventQueries.single.calendarIds, ['cal-home']);
      expect(api.eventQueries.single.startUtc, _window.startUtc);
      expect(api.eventQueries.single.endUtc, _window.endUtc);
    });

    test('maps a timed event to UTC with calendar metadata', () async {
      api.eventList = [_timed()];
      final event = (await provider.events(
        calendarId: 'cal-home',
        window: _window,
      )).valueOrNull!.upserts.single;
      expect(event.id, 'apple:e1');
      expect(event.title, 'Dentist');
      expect(event.location, '1 A St');
      expect(event.isAllDay, isFalse);
      expect(event.startsAt, _nov20);
      expect(event.startsAt.isUtc, isTrue);
      expect(event.endsAt, _nov20.add(const Duration(hours: 1)));
      expect(event.calendarId, 'cal-home');
      expect(event.calendarName, 'Home');
      expect(event.colorValue, 0xFF336699);
      expect(event.isWritable, isTrue);
    });

    test('a read-only calendar marks its events not writable', () async {
      api.eventList = [_timed(calendarId: 'cal-holidays')];
      final event = (await provider.events(
        calendarId: 'cal-holidays',
        window: _window,
      )).valueOrNull!.upserts.single;
      expect(event.isWritable, isFalse);
      expect(event.calendarName, 'Holidays');
    });

    test(
      'a one-day all-day event gets local midnights and an exclusive end',
      () async {
        api.eventList = [_allDay()];
        final event = (await provider.events(
          calendarId: 'cal-home',
          window: _window,
        )).valueOrNull!.upserts.single;
        expect(event.isAllDay, isTrue);
        expect(event.startsAt, DateTime(2026, 11, 26));
        expect(event.endsAt, DateTime(2026, 11, 27));
        expect(event.startsAt.isUtc, isFalse);
        expect(event.endsAt.isUtc, isFalse);
      },
    );

    test('a multi-day all-day event ends the day after its last day', () async {
      api.eventList = [_allDay(endD: 28)];
      final event = (await provider.events(
        calendarId: 'cal-home',
        window: _window,
      )).valueOrNull!.upserts.single;
      expect(event.startsAt, DateTime(2026, 11, 26));
      expect(event.endsAt, DateTime(2026, 11, 29));
    });

    test(
      'an all-day last day at month end rolls into the next month',
      () async {
        api.eventList = [
          _allDay().copyWith(startD: 30, endD: 30, occurrenceStartMs: 0),
        ];
        final event = (await provider.events(
          calendarId: 'cal-home',
          window: _window,
        )).valueOrNull!.upserts.single;
        expect(event.endsAt, DateTime(2026, 12, 1));
      },
    );

    test('an all-day end before the start is clamped to one day', () async {
      api.eventList = [_allDay(startD: 26, endD: 24)];
      final event = (await provider.events(
        calendarId: 'cal-home',
        window: _window,
      )).valueOrNull!.upserts.single;
      expect(event.endsAt, DateTime(2026, 11, 27));
    });

    test(
      'recurring occurrences carry their start in the id and stay distinct',
      () async {
        final next = _nov20.add(const Duration(days: 7));
        api.eventList = [
          _timed(id: 'series', recurring: true, start: next),
          _timed(id: 'series', recurring: true),
        ];
        final events = (await provider.events(
          calendarId: 'cal-home',
          window: _window,
        )).valueOrNull!.upserts;
        expect(events.map((e) => e.id), [
          'apple:series@2026-11-20T14:00:00.000Z',
          'apple:series@2026-11-27T14:00:00.000Z',
        ], reason: 'sorted by start');
      },
    );

    test('a duplicate id appears once', () async {
      api.eventList = [_timed(), _timed()];
      final events = (await provider.events(
        calendarId: 'cal-home',
        window: _window,
      )).valueOrNull!.upserts;
      expect(events, hasLength(1));
    });

    test('events of another calendar are dropped', () async {
      api.eventList = [_timed(), _timed(id: 'x', calendarId: 'cal-holidays')];
      final events = (await provider.events(
        calendarId: 'cal-home',
        window: _window,
      )).valueOrNull!.upserts;
      expect(events.map((e) => e.id), ['apple:e1']);
    });

    test('an empty title stays empty and empty location is null', () async {
      api.eventList = [_timed(title: '  ', location: '')];
      final event = (await provider.events(
        calendarId: 'cal-home',
        window: _window,
      )).valueOrNull!.upserts.single;
      expect(event.title, '');
      expect(event.location, isNull);
    });

    test('B14-T1: the ETA destination is the coordinates when both are set, '
        'else the trimmed location, else none', () async {
      final rows =
          <
            ({
              String name,
              String? location,
              double? latitude,
              double? longitude,
              Matcher expLocation,
              Matcher expLatitude,
              Matcher expLongitude,
              Matcher expEta,
            })
          >[
            (
              name: '(a) location and both coordinates',
              location: 'Cafe Roma',
              latitude: 41.9,
              longitude: 12.5,
              expLocation: equals('Cafe Roma'),
              expLatitude: equals(41.9),
              expLongitude: equals(12.5),
              expEta: equals('41.9, 12.5'),
            ),
            (
              name: '(b) padded location, no coordinates',
              location: '  Cafe Roma ',
              latitude: null,
              longitude: null,
              expLocation: anything,
              expLatitude: isNull,
              expLongitude: isNull,
              expEta: equals('Cafe Roma'),
            ),
            (
              name: '(c) blank location, no coordinates',
              location: '   ',
              latitude: null,
              longitude: null,
              expLocation: anything,
              expLatitude: isNull,
              expLongitude: isNull,
              expEta: isNull,
            ),
            (
              name: '(d) no location, both coordinates',
              location: null,
              latitude: 41.9,
              longitude: 12.5,
              expLocation: isNull,
              expLatitude: equals(41.9),
              expLongitude: equals(12.5),
              expEta: equals('41.9, 12.5'),
            ),
            (
              name: '(e) latitude only: not half-set',
              location: 'Cafe Roma',
              latitude: 41.9,
              longitude: null,
              expLocation: anything,
              expLatitude: isNull,
              expLongitude: isNull,
              expEta: equals('Cafe Roma'),
            ),
            (
              name: '(f) a coordinate below 1e-6 is not in exponent form',
              location: 'Cafe Roma',
              latitude: 0.0000001,
              longitude: 12.5,
              expLocation: anything,
              expLatitude: equals(0.0000001),
              expLongitude: equals(12.5),
              expEta: equals('0.000000, 12.5'),
            ),
          ];
      for (final row in rows) {
        api.eventList = [
          _timed(
            location: row.location,
            latitude: row.latitude,
            longitude: row.longitude,
          ),
        ];
        final event = (await provider.events(
          calendarId: 'cal-home',
          window: _window,
        )).valueOrNull!.upserts.single;
        expect(event.location, row.expLocation, reason: row.name);
        expect(event.latitude, row.expLatitude, reason: row.name);
        expect(event.longitude, row.expLongitude, reason: row.name);
        expect(event.etaDestination, row.expEta, reason: row.name);
      }
    });

    test('no events is an empty full snapshot', () async {
      final page = (await provider.events(
        calendarId: 'cal-home',
        window: _window,
      )).valueOrNull!;
      expect(page.upserts, isEmpty);
      expect(page.fullResync, isTrue);
    });

    test('an unknown calendar is notFound', () async {
      expect(
        failureOf(await provider.events(calendarId: 'gone', window: _window)),
        isA<NotFoundFailure>(),
      );
      expect(api.calls, isNot(contains('events')));
    });

    test('not asked yet is signedOut; refused is forbidden', () async {
      api.status = EventKitAuthStatus.notDetermined;
      expect(
        failureOf(
          await provider.events(calendarId: 'cal-home', window: _window),
        ),
        isA<SignedOutFailure>(),
      );
      api.status = EventKitAuthStatus.writeOnly;
      expect(
        failureOf(
          await provider.events(calendarId: 'cal-home', window: _window),
        ),
        isA<ForbiddenFailure>(),
      );
    });

    test('EventKit failing is an Err', () async {
      api.failures['events'] = const EventKitException(
        EventKitErrorCode.failed,
      );
      expect(
        failureOf(
          await provider.events(calendarId: 'cal-home', window: _window),
        ),
        isA<UnknownFailure>(),
      );
    });

    test('a timed event without its times is skipped, not an error', () async {
      api.eventList = [
        _timed(id: 'bad').copyWith(startMs: null),
        _timed(id: 'good'),
      ];
      final page = (await provider.events(
        calendarId: 'cal-home',
        window: _window,
      )).valueOrNull!;
      expect([for (final e in page.upserts) e.id], ['apple:good']);
      expect(page.fullResync, isTrue);
    });

    test('an all-day event without date parts is skipped', () async {
      api.eventList = [
        _allDay(id: 'bad').copyWith(endD: null),
        _timed(id: 'good'),
      ];
      final page = (await provider.events(
        calendarId: 'cal-home',
        window: _window,
      )).valueOrNull!;
      expect([for (final e in page.upserts) e.id], ['apple:good']);
    });

    test(
      'a calendar whose events are all unreadable is an empty page',
      () async {
        api.eventList = [
          _timed(id: 'a').copyWith(endMs: null),
          _allDay(id: 'b').copyWith(startY: null),
        ];
        final result = await provider.events(
          calendarId: 'cal-home',
          window: _window,
        );
        expect(result.valueOrNull!.upserts, isEmpty);
      },
    );
  });

  group('createEvent', () {
    test(
      'sends a timed event as UTC milliseconds, with no identifier',
      () async {
        final saved = (await provider.createEvent(_event(id: ''))).valueOrNull!;
        final sent = api.savedInputs.single;
        expect(sent.eventIdentifier, isNull);
        expect(sent.occurrenceStartMs, isNull);
        expect(sent.calendarId, 'cal-home');
        expect(sent.title, 'Dentist');
        expect(sent.location, '1 A St');
        expect(sent.isAllDay, isFalse);
        expect(sent.startMs, _nov20.millisecondsSinceEpoch);
        expect(
          sent.endMs,
          _nov20.add(const Duration(hours: 1)).millisecondsSinceEpoch,
        );
        expect(sent.startY, isNull);
        expect(saved.id, 'apple:created-1');
        expect(saved.startsAt, _nov20);
      },
    );

    test(
      'keeps calendar metadata and app-side fields on the saved event',
      () async {
        final saved = (await provider.createEvent(_event(id: ''))).valueOrNull!;
        expect(saved.calendarName, 'Home');
        expect(saved.colorValue, 0xFF336699);
        expect(saved.groupName, 'Care team');
        expect(saved.travelModeOverride, TravelMode.walking);
      },
    );

    test('sends an all-day event as its first and LAST day', () async {
      final allDay = CalendarEvent(
        id: '',
        title: 'Trip',
        startsAt: DateTime(2026, 11, 30),
        endsAt: DateTime(2026, 12, 3),
        isAllDay: true,
        calendarId: 'cal-home',
        calendarName: 'Home',
        colorValue: 0xFF336699,
      );
      final saved = (await provider.createEvent(allDay)).valueOrNull!;
      final sent = api.savedInputs.single;
      expect([sent.startY, sent.startM, sent.startD], [2026, 11, 30]);
      expect([sent.endY, sent.endM, sent.endD], [2026, 12, 2]);
      expect(sent.startMs, isNull);
      expect(saved.startsAt, DateTime(2026, 11, 30));
      expect(saved.endsAt, DateTime(2026, 12, 3));
    });

    test('an empty location is not sent', () async {
      await provider.createEvent(_event(id: '', location: ''));
      expect(api.savedInputs.single.location, isNull);
    });

    test('a read-only calendar is forbidden', () async {
      api.failures['save'] = const EventKitException(
        EventKitErrorCode.readOnly,
      );
      expect(
        failureOf(await provider.createEvent(_event(id: ''))),
        isA<ForbiddenFailure>(),
      );
    });

    test('no access is signedOut or forbidden and saves nothing', () async {
      api.status = EventKitAuthStatus.notDetermined;
      expect(
        failureOf(await provider.createEvent(_event())),
        isA<SignedOutFailure>(),
      );
      api.status = EventKitAuthStatus.denied;
      expect(
        failureOf(await provider.createEvent(_event())),
        isA<ForbiddenFailure>(),
      );
      expect(api.savedInputs, isEmpty);
    });

    test('a failing save is an Err', () async {
      api.failures['save'] = const EventKitException(EventKitErrorCode.failed);
      expect(
        failureOf(await provider.createEvent(_event())),
        isA<UnknownFailure>(),
      );
    });

    test('a malformed saved event is invalidResponse', () async {
      api.onSave = (input) => _timed().copyWith(endMs: null);
      expect(
        failureOf(await provider.createEvent(_event())),
        isA<InvalidResponseFailure>(),
      );
    });
  });

  group('updateEvent', () {
    test('updates a single event by identifier and keeps its id', () async {
      final saved = (await provider.updateEvent(
        _event(id: 'apple:e1', title: 'Dentist (moved)'),
      )).valueOrNull!;
      final sent = api.savedInputs.single;
      expect(sent.eventIdentifier, 'e1');
      expect(sent.occurrenceStartMs, isNull);
      expect(sent.title, 'Dentist (moved)');
      expect(saved.id, 'apple:e1');
      expect(saved.title, 'Dentist (moved)');
    });

    test(
      'updates one occurrence: sends the id occurrence, returns the new start',
      () async {
        const id = 'apple:series@2026-11-20T14:00:00.000Z';
        final moved = _event(id: id).copyWith(
          startsAt: DateTime.utc(2026, 11, 20, 16),
          endsAt: DateTime.utc(2026, 11, 20, 17),
        );
        final saved = (await provider.updateEvent(moved)).valueOrNull!;
        final sent = api.savedInputs.single;
        expect(sent.eventIdentifier, 'series');
        expect(sent.occurrenceStartMs, _nov20.millisecondsSinceEpoch);
        expect(
          sent.startMs,
          DateTime.utc(2026, 11, 20, 16).millisecondsSinceEpoch,
        );
        // The native side reports the occurrence at its new start.
        expect(saved.id, 'apple:series@2026-11-20T16:00:00.000Z');
      },
    );

    test('an id that is not an Apple id is badRequest', () async {
      for (final id in ['google:cal:ev', 'ms:ev', 'apple:', '']) {
        expect(
          failureOf(await provider.updateEvent(_event(id: id))),
          isA<BadRequestFailure>(),
        );
      }
      expect(api.savedInputs, isEmpty);
    });

    test(
      'moving to another calendar is badRequest (native rejects it)',
      () async {
        api.failures['save'] = const EventKitException(
          EventKitErrorCode.badRequest,
        );
        expect(
          failureOf(
            await provider.updateEvent(_event(calendarId: 'cal-holidays')),
          ),
          isA<BadRequestFailure>(),
        );
      },
    );

    test('an event that no longer exists is notFound', () async {
      api.failures['save'] = const EventKitException(
        EventKitErrorCode.notFound,
      );
      expect(
        failureOf(await provider.updateEvent(_event())),
        isA<NotFoundFailure>(),
      );
    });

    test('no access is forbidden and saves nothing', () async {
      api.status = EventKitAuthStatus.denied;
      expect(
        failureOf(await provider.updateEvent(_event())),
        isA<ForbiddenFailure>(),
      );
      expect(api.savedInputs, isEmpty);
    });
  });

  group('deleteEvent', () {
    test('deletes a single event by identifier', () async {
      expect(await provider.deleteEvent(_event()), isA<Ok<void, AppFailure>>());
      expect(api.deleted.single.eventIdentifier, 'e1');
      expect(api.deleted.single.occurrenceStartUtc, isNull);
    });

    test('deletes one occurrence of a series', () async {
      await provider.deleteEvent(
        _event(id: 'apple:series@2026-11-20T14:00:00.000Z'),
      );
      expect(api.deleted.single.eventIdentifier, 'series');
      expect(api.deleted.single.occurrenceStartUtc, _nov20);
    });

    test('an event that is already gone counts as deleted', () async {
      api.failures['delete'] = const EventKitException(
        EventKitErrorCode.notFound,
      );
      expect(await provider.deleteEvent(_event()), isA<Ok<void, AppFailure>>());
    });

    test('a read-only calendar is forbidden', () async {
      api.failures['delete'] = const EventKitException(
        EventKitErrorCode.readOnly,
      );
      expect(
        failureOf(await provider.deleteEvent(_event())),
        isA<ForbiddenFailure>(),
      );
    });

    test('a failing remove is an Err', () async {
      api.failures['delete'] = const EventKitException(
        EventKitErrorCode.failed,
      );
      expect(
        failureOf(await provider.deleteEvent(_event())),
        isA<UnknownFailure>(),
      );
    });

    test('an id that is not an Apple id is badRequest', () async {
      expect(
        failureOf(await provider.deleteEvent(_event(id: 'google:cal:ev'))),
        isA<BadRequestFailure>(),
      );
      expect(api.deleted, isEmpty);
    });

    test('no access is forbidden and deletes nothing', () async {
      api.status = EventKitAuthStatus.restricted;
      expect(
        failureOf(await provider.deleteEvent(_event())),
        isA<ForbiddenFailure>(),
      );
      expect(api.deleted, isEmpty);
    });
  });
}
