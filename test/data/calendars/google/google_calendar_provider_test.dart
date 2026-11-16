import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/google/google_auth.dart';
import 'package:navigatemyday/data/calendars/google/google_calendar_provider.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/fakes/fake_google_auth.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';

import '../../http/scripted_adapter.dart';

const _cal = 'me@gmail.com';
const _holidays = 'en.usa#holiday@group.v.calendar.google.com';
const _eventsPath = '/calendar/v3/calendars/me%40gmail.com/events';
const _holidayEventsPath =
    '/calendar/v3/calendars/en.usa%23holiday%40group.v.calendar.google.com/events';

final _window = (
  startUtc: DateTime.utc(2026, 10, 24, 7),
  endUtc: DateTime.utc(2026, 11, 24, 8),
);

const _calendarList = '''
{"items":[
 {"id":"me@gmail.com","summary":"me@gmail.com","summaryOverride":"Zed","backgroundColor":"#9fc6e7","accessRole":"owner","primary":true},
 {"id":"en.usa#holiday@group.v.calendar.google.com","summary":"US Holidays","backgroundColor":"#16a765","accessRole":"reader"},
 {"id":"gone@x.com","summary":"Gone","deleted":true},
 {"id":"hid@x.com","summary":"Hidden","hidden":true},
 {"summary":"No id"}
]}''';

const _rateLimit403 =
    '{"error":{"code":403,"errors":[{"domain":"usageLimits","reason":"rateLimitExceeded"}]}}';
const _insufficient403 =
    '{"error":{"code":403,"errors":[{"domain":"global","reason":"insufficientPermissions"}]}}';

String _event(String id, {String start = '2026-10-24T09:00:00-07:00'}) =>
    '{"id":"$id","status":"confirmed","summary":"E $id",'
    '"start":{"dateTime":"$start"},"end":{"dateTime":"2026-10-24T18:00:00-07:00"}}';

void main() {
  late FakeGoogleAuth auth;
  late ScriptedAdapter adapter;
  late List<Duration> sleeps;

  GoogleCalendarProvider build(
    Reply Function(SentRequest request, int index) script,
  ) {
    adapter = ScriptedAdapter(script);
    return GoogleCalendarProvider(
      auth: auth,
      httpClientAdapter: adapter,
      random: Random(1),
      sleep: (d) async => sleeps.add(d),
    );
  }

  /// Answers the calendar list, and everything else through [other].
  Reply Function(SentRequest, int) withList(
    Reply Function(SentRequest request, int index) other,
  ) =>
      (request, index) => request.uri.path.endsWith('/users/me/calendarList')
      ? const Reply(200, _calendarList)
      : other(request, index);

  List<SentRequest> eventRequests() =>
      adapter.requests.where((r) => r.uri.path.contains('/events')).toList();

  setUp(() {
    auth = FakeGoogleAuth();
    sleeps = [];
  });

  group('account', () {
    test('every call is notConfigured when the client id is missing', () async {
      auth.isConfigured = false;
      final provider = build((_, _) => const Reply(200, '{}'));
      expect(provider.isConfigured, isFalse);
      for (final result in [
        await provider.restore(),
        await provider.signIn(),
        await provider.signOut(),
        await provider.calendars(),
      ]) {
        expect(result.errorOrNull, isA<NotConfiguredFailure>());
      }
      expect(adapter.requests, isEmpty);
    });

    test('restore: no stored account is Ok(null)', () async {
      final provider = build((_, _) => const Reply(200, '{}'));
      expect((await provider.restore()).valueOrNull, isNull);
      expect((await provider.restore()).isOk, isTrue);
    });

    test('restore and signIn map the account without credentials', () async {
      auth.stored = const GoogleAccountInfo(id: 'g-9', email: 'a@b.c');
      final provider = build((_, _) => const Reply(200, '{}'));
      final restored = (await provider.restore()).valueOrNull!;
      expect(restored.source, CalendarSource.google);
      expect(restored.accountId, 'g-9');
      expect(restored.label, 'a@b.c');

      final signedIn = (await provider.signIn()).valueOrNull!;
      expect(signedIn.accountId, 'g-1');
      expect(signedIn.label, 'me@example.com');
      expect(auth.lastScopes, kGoogleCalendarScopes);
    });

    test('sign-in cancel is cancelled', () async {
      auth.failure = const AppFailure.cancelled();
      final provider = build((_, _) => const Reply(200, '{}'));
      expect((await provider.signIn()).errorOrNull, isA<CancelledFailure>());
    });

    test('restore offline is offline, not signed out', () async {
      auth.failure = const AppFailure.offline();
      final provider = build((_, _) => const Reply(200, '{}'));
      expect((await provider.restore()).errorOrNull, isA<OfflineFailure>());
    });

    test('signOut ends the session and forgets the calendars', () async {
      final provider = build(withList((_, _) => const Reply(200, '{}')));
      await provider.calendars();
      expect((await provider.signOut()).isOk, isTrue);
      expect(auth.signOutCalls, 1);
      await provider.calendars();
      // The list is fetched again (nothing cached across sessions).
      expect(
        adapter.requests.where((r) => r.uri.path.endsWith('calendarList')),
        hasLength(2),
      );
    });
  });

  group('calendars', () {
    test('success: mapped, filtered and sorted by name', () async {
      auth.signInAccount = const GoogleAccountInfo(
        id: 'g',
        email: 'me@gmail.com',
      );
      final provider = build(withList((_, _) => const Reply(404)));
      await provider.signIn();
      final list = (await provider.calendars()).valueOrNull!;
      // Sorted by name: "US Holidays" < "Zed" (the override wins over summary).
      expect(list.map((c) => c.id), [_holidays, _cal]);
      expect(list.map((c) => c.name), ['US Holidays', 'Zed']);
      expect(list[1].accountLabel, 'me@gmail.com');
      expect(list[0].isWritable, isFalse);
      expect(list[1].isWritable, isTrue);
      expect(list[1].colorValue, 0xFF9FC6E7);

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.path, '/calendar/v3/users/me/calendarList');
      expect(request.header('Authorization'), 'Bearer token-1');
      expect(request.uri.queryParameters['fields'], contains('nextPageToken'));
    });

    test('follows nextPageToken', () async {
      final provider = build((request, index) {
        if (index == 0) {
          return const Reply(
            200,
            '{"items":[{"id":"a","summary":"A","accessRole":"owner"}],"nextPageToken":"p2"}',
          );
        }
        expect(request.uri.queryParameters['pageToken'], 'p2');
        return const Reply(
          200,
          '{"items":[{"id":"b","summary":"B","accessRole":"writer"}]}',
        );
      });
      final list = (await provider.calendars()).valueOrNull!;
      expect(list.map((c) => c.id), ['a', 'b']);
      expect(adapter.requests, hasLength(2));
    });

    test('empty list is Ok([])', () async {
      for (final body in ['{}', '{"items":[]}']) {
        final provider = build((_, _) => Reply(200, body));
        expect((await provider.calendars()).valueOrNull, isEmpty);
      }
    });

    test('malformed body is invalidResponse; a bad item is skipped', () async {
      for (final body in [
        'not json',
        '[]',
        '{"items":"x"}',
        '{"nextPageToken":5}',
      ]) {
        final provider = build((_, _) => Reply(200, body));
        expect(
          (await provider.calendars()).errorOrNull,
          isA<InvalidResponseFailure>(),
          reason: body,
        );
      }
      final provider = build(
        (_, _) => const Reply(
          200,
          '{"items":[{"id":7},{"id":"ok","summary":"Ok","accessRole":"owner"}]}',
        ),
      );
      expect((await provider.calendars()).valueOrNull!.map((c) => c.id), [
        'ok',
      ]);
    });

    test('401 refreshes once and replays', () async {
      final provider = build((request, index) {
        if (index == 0) return const Reply(401, '{"error":{"code":401}}');
        expect(request.header('Authorization'), 'Bearer token-2');
        return const Reply(200, '{"items":[]}');
      });
      expect((await provider.calendars()).isOk, isTrue);
      expect(auth.refreshCalls, 1);
    });

    test('401 that stays 401 is needsReauth', () async {
      final provider = build((_, _) => const Reply(401, '{}'));
      expect(
        (await provider.calendars()).errorOrNull,
        isA<NeedsReauthFailure>(),
      );
      expect(auth.refreshCalls, 1);
    });

    test(
      'scopes not authorized (no token) is needsReauth, with no request',
      () async {
        auth.token = null;
        final provider = build((_, _) => const Reply(200, '{}'));
        expect(
          (await provider.calendars()).errorOrNull,
          isA<NeedsReauthFailure>(),
        );
        expect(adapter.requests, isEmpty);
      },
    );

    test('no account is signedOut', () async {
      auth.failure = const AppFailure.signedOut();
      final provider = build((_, _) => const Reply(200, '{}'));
      expect((await provider.calendars()).errorOrNull, isA<SignedOutFailure>());
    });

    test('offline refresh failure is offline, never needsReauth', () async {
      auth.refreshFailure = const AppFailure.offline();
      final provider = build((_, _) => const Reply(401, '{}'));
      expect((await provider.calendars()).errorOrNull, isA<OfflineFailure>());
    });

    test('429 is retried honoring Retry-After', () async {
      final provider = build((_, index) {
        if (index == 0) return const Reply(429, '{}', {'retry-after': '3'});
        return const Reply(200, '{"items":[]}');
      });
      expect((await provider.calendars()).isOk, isTrue);
      expect(sleeps, [const Duration(seconds: 3)]);
    });

    test(
      '403 rateLimitExceeded is retried; persistent throttling is server(403)',
      () async {
        final provider = build((_, _) => const Reply(403, _rateLimit403));
        final error = (await provider.calendars()).errorOrNull;
        expect(error, isA<ServerFailure>());
        expect(error!.statusCode, 403);
        expect(adapter.requests, hasLength(3));
        expect(sleeps, hasLength(2));
      },
    );

    test('403 insufficientPermissions is forbidden and not retried', () async {
      final provider = build((_, _) => const Reply(403, _insufficient403));
      final error = (await provider.calendars()).errorOrNull;
      expect(error, isA<ForbiddenFailure>());
      expect(error!.serverCode, 'insufficientPermissions');
      expect(adapter.requests, hasLength(1));
    });

    test('5xx is retried then server; connection error is offline', () async {
      var provider = build((_, _) => const Reply(503, '{}'));
      expect((await provider.calendars()).errorOrNull, isA<ServerFailure>());
      expect(adapter.requests, hasLength(3));

      provider = build((_, _) => const Reply.connectionError());
      expect((await provider.calendars()).errorOrNull, isA<OfflineFailure>());
    });
  });

  group('events', () {
    test('full fetch: window, fields, paging, mapping, token', () async {
      final provider = build(
        withList((request, index) {
          final page = request.uri.queryParameters['pageToken'];
          if (page == null) {
            return Reply(
              200,
              '{"items":[${_event('a')},{"id":"b","status":"cancelled"}],"nextPageToken":"p2"}',
            );
          }
          return Reply(
            200,
            '{"items":[${_event('c')},{"id":"d","start":{"date":"2026-10-25"},"end":{"date":"2026-10-26"},"summary":"All day"}],'
            '"nextSyncToken":"sync-1"}',
          );
        }),
      );
      final page = (await provider.events(
        calendarId: _cal,
        window: _window,
      )).valueOrNull!;

      expect(page.fullResync, isTrue);
      expect(page.nextSyncToken, 'sync-1');
      expect(page.removedIds, {'google:$_cal:b'});
      expect(page.upserts.map((e) => e.id), [
        'google:$_cal:a',
        'google:$_cal:c',
        'google:$_cal:d',
      ]);
      final allDay = page.upserts.last;
      expect(allDay.isAllDay, isTrue);
      expect(allDay.startsAt, DateTime(2026, 10, 25));
      expect(allDay.endsAt, DateTime(2026, 10, 26));
      expect(allDay.calendarName, 'Zed');
      expect(allDay.isWritable, isTrue);
      expect(page.upserts.first.startsAt, DateTime.utc(2026, 10, 24, 16));

      final requests = eventRequests();
      expect(requests, hasLength(2));
      final q = requests.first.uri.queryParameters;
      expect(requests.first.uri.path, _eventsPath);
      expect(q['singleEvents'], 'true');
      expect(q['maxResults'], '250');
      expect(q['showDeleted'], 'true');
      expect(q['timeMin'], '2026-10-24T07:00:00Z');
      expect(q['timeMax'], '2026-11-24T08:00:00Z');
      expect(q.containsKey('syncToken'), isFalse);
      expect(q.containsKey('orderBy'), isFalse);
      expect(
        q['fields'],
        'nextPageToken,nextSyncToken,items(id,status,summary,location,start,end)',
      );
      expect(q['fields'], isNot(contains('description')));
      expect(requests.last.uri.queryParameters['pageToken'], 'p2');
    });

    test('calendar ids with # and @ are percent-encoded in the path', () async {
      final provider = build(
        withList(
          (_, _) => const Reply(200, '{"items":[],"nextSyncToken":"t"}'),
        ),
      );
      final result = await provider.events(
        calendarId: _holidays,
        window: _window,
      );
      expect(result.isOk, isTrue);
      expect(eventRequests().single.uri.path, _holidayEventsPath);
    });

    test('incremental: syncToken only, no window, cancelled removes', () async {
      final provider = build(
        withList(
          (_, _) => Reply(
            200,
            '{"items":[{"id":"a","status":"cancelled"},${_event('b')}],"nextSyncToken":"sync-2"}',
          ),
        ),
      );
      final page = (await provider.events(
        calendarId: _cal,
        window: _window,
        syncToken: 'sync-1',
      )).valueOrNull!;
      expect(page.fullResync, isFalse);
      expect(page.nextSyncToken, 'sync-2');
      expect(page.removedIds, {'google:$_cal:a'});
      expect(page.upserts.map((e) => e.id), ['google:$_cal:b']);

      final q = eventRequests().single.uri.queryParameters;
      expect(q['syncToken'], 'sync-1');
      expect(q.containsKey('timeMin'), isFalse);
      expect(q.containsKey('timeMax'), isFalse);
    });

    test('410 on a sync token refetches in full once', () async {
      final provider = build(
        withList((request, _) {
          if (request.uri.queryParameters.containsKey('syncToken')) {
            return const Reply(
              410,
              '{"error":{"code":410,"errors":[{"reason":"fullSyncRequired"}]}}',
            );
          }
          return Reply(
            200,
            '{"items":[${_event('a')}],"nextSyncToken":"fresh"}',
          );
        }),
      );
      final page = (await provider.events(
        calendarId: _cal,
        window: _window,
        syncToken: 'stale',
      )).valueOrNull!;
      expect(page.fullResync, isTrue);
      expect(page.nextSyncToken, 'fresh');
      final requests = eventRequests();
      expect(requests, hasLength(2));
      expect(
        requests.last.uri.queryParameters.containsKey('syncToken'),
        isFalse,
      );
      expect(requests.last.uri.queryParameters['timeMin'], isNotNull);
    });

    test('a second 410 is gone', () async {
      final provider = build(withList((_, _) => const Reply(410, '{}')));
      final result = await provider.events(
        calendarId: _cal,
        window: _window,
        syncToken: 'stale',
      );
      expect(result.errorOrNull, isA<GoneFailure>());
      expect(eventRequests(), hasLength(2));
    });

    test('empty calendar is an empty page with a token', () async {
      final provider = build(
        withList((_, _) => const Reply(200, '{"nextSyncToken":"t"}')),
      );
      final page = (await provider.events(
        calendarId: _cal,
        window: _window,
      )).valueOrNull!;
      expect(page.upserts, isEmpty);
      expect(page.removedIds, isEmpty);
      expect(page.nextSyncToken, 't');
      expect(page.fullResync, isTrue);
    });

    test('unusable items are skipped; a malformed body fails', () async {
      var provider = build(
        withList(
          (_, _) => Reply(
            200,
            '{"items":[{"id":"x"},{"id":"y","start":{"dateTime":"nope"},"end":{"dateTime":"nope"}},{"id":5},${_event('ok')}]}',
          ),
        ),
      );
      final page = (await provider.events(
        calendarId: _cal,
        window: _window,
      )).valueOrNull!;
      expect(page.upserts.map((e) => e.id), ['google:$_cal:ok']);

      for (final body in ['<html>', '[]', '{"items":{}}']) {
        provider = build(withList((_, _) => Reply(200, body)));
        expect(
          (await provider.events(
            calendarId: _cal,
            window: _window,
          )).errorOrNull,
          isA<InvalidResponseFailure>(),
          reason: body,
        );
      }
    });

    test('an unknown calendar is notFound', () async {
      final provider = build(withList((_, _) => const Reply(200, '{}')));
      final result = await provider.events(
        calendarId: 'other@x.com',
        window: _window,
      );
      expect(result.errorOrNull, isA<NotFoundFailure>());
      expect(eventRequests(), isEmpty);
    });

    test('404, 403, 429 and 5xx map to failures', () async {
      final cases = <int, Type>{
        404: NotFoundFailure,
        403: ForbiddenFailure,
        429: ServerFailure,
        500: ServerFailure,
      };
      for (final entry in cases.entries) {
        final provider = build(withList((_, _) => Reply(entry.key, '{}')));
        final error = (await provider.events(
          calendarId: _cal,
          window: _window,
        )).errorOrNull;
        expect(error.runtimeType, entry.value, reason: '${entry.key}');
      }
    });

    test('429 on events honors Retry-After and then succeeds', () async {
      var calls = 0;
      final provider = build(
        withList((_, _) {
          calls++;
          return calls == 1
              ? const Reply(429, '{}', {'retry-after': '2'})
              : const Reply(200, '{"nextSyncToken":"t"}');
        }),
      );
      expect(
        (await provider.events(calendarId: _cal, window: _window)).isOk,
        isTrue,
      );
      expect(sleeps, [const Duration(seconds: 2)]);
    });

    test('401 on events refreshes once, then needsReauth', () async {
      final provider = build(withList((_, _) => const Reply(401, '{}')));
      final result = await provider.events(calendarId: _cal, window: _window);
      expect(result.errorOrNull, isA<NeedsReauthFailure>());
      expect(auth.refreshCalls, 1);
    });
  });

  group('writes', () {
    CalendarEvent event({
      String id = 'google:$_cal:ev1',
      String calendarId = _cal,
      bool isWritable = true,
      bool isAllDay = false,
    }) => CalendarEvent(
      id: id,
      title: 'Dentist',
      location: 'Clinic',
      startsAt: isAllDay
          ? DateTime(2026, 10, 24)
          : DateTime.utc(2026, 10, 24, 16),
      endsAt: isAllDay
          ? DateTime(2026, 10, 25)
          : DateTime.utc(2026, 10, 24, 17),
      isAllDay: isAllDay,
      calendarId: calendarId,
      calendarName: 'Zed',
      colorValue: 0xFF9FC6E7,
      isWritable: isWritable,
      groupName: 'Family',
    );

    test(
      'create: POST body, returns the saved event with its Google id',
      () async {
        final provider = build(
          withList(
            (_, _) =>
                Reply(200, _event('new1', start: '2026-10-24T09:00:00-07:00')),
          ),
        );
        final saved = (await provider.createEvent(event(id: 'local-1')))
            .valueOrNull!;
        expect(saved.id, 'google:$_cal:new1');
        expect(saved.groupName, 'Family');

        final post = adapter.requests.last;
        expect(post.method, 'POST');
        expect(post.uri.path, _eventsPath);
        expect(post.body, {
          'summary': 'Dentist',
          'location': 'Clinic',
          'start': {'dateTime': '2026-10-24T16:00:00Z'},
          'end': {'dateTime': '2026-10-24T17:00:00Z'},
        });
        expect((post.body as Map).containsKey('description'), isFalse);
      },
    );

    test('create all-day sends dates', () async {
      final provider = build(
        withList(
          (_, _) => const Reply(
            200,
            '{"id":"n","summary":"Dentist","start":{"date":"2026-10-24"},"end":{"date":"2026-10-25"}}',
          ),
        ),
      );
      final saved = (await provider.createEvent(event(id: 'l', isAllDay: true)))
          .valueOrNull!;
      expect(saved.isAllDay, isTrue);
      expect((adapter.requests.last.body as Map)['start'], {
        'date': '2026-10-24',
      });
    });

    test('update: PATCH with only title, location, start, end', () async {
      final provider = build(withList((_, _) => Reply(200, _event('ev1'))));
      final saved = (await provider.updateEvent(event())).valueOrNull!;
      expect(saved.id, 'google:$_cal:ev1');
      final patch = adapter.requests.last;
      expect(patch.method, 'PATCH');
      expect(patch.uri.path, '$_eventsPath/ev1');
      expect((patch.body as Map).keys.toSet(), {
        'summary',
        'location',
        'start',
        'end',
      });
      expect(
        patch.uri.queryParameters['fields'],
        isNot(contains('description')),
      );
    });

    test('update of an occurrence addresses the instance id', () async {
      final provider = build(
        withList((_, _) => Reply(200, _event('series_20261024T160000Z'))),
      );
      await provider.updateEvent(
        event(id: 'google:$_cal:series_20261024T160000Z'),
      );
      expect(
        adapter.requests.last.uri.path,
        '$_eventsPath/series_20261024T160000Z',
      );
    });

    test(
      'update to another calendar is badRequest and sends nothing',
      () async {
        final provider = build(withList((_, _) => Reply(200, _event('ev1'))));
        final result = await provider.updateEvent(event(calendarId: _holidays));
        expect(result.errorOrNull, isA<BadRequestFailure>());
        expect(eventRequests(), isEmpty);
      },
    );

    test('update and delete reject ids of other providers', () async {
      final provider = build(withList((_, _) => const Reply(200, '{}')));
      expect(
        (await provider.updateEvent(event(id: 'ms:abc'))).errorOrNull,
        isA<BadRequestFailure>(),
      );
      expect(
        (await provider.deleteEvent(event(id: 'apple:abc'))).errorOrNull,
        isA<BadRequestFailure>(),
      );
    });

    test(
      'read-only events and calendars are forbidden without a request',
      () async {
        final provider = build(withList((_, _) => const Reply(200, '{}')));
        expect(
          (await provider.createEvent(event(isWritable: false))).errorOrNull,
          isA<ForbiddenFailure>(),
        );
        expect(
          (await provider.updateEvent(event(isWritable: false))).errorOrNull,
          isA<ForbiddenFailure>(),
        );
        expect(
          (await provider.deleteEvent(event(isWritable: false))).errorOrNull,
          isA<ForbiddenFailure>(),
        );
        // The event claims it is writable but the calendar list says reader.
        final holiday = event(
          id: 'google:$_holidays:h1',
          calendarId: _holidays,
        );
        expect(
          (await provider.createEvent(holiday)).errorOrNull,
          isA<ForbiddenFailure>(),
        );
        expect(
          (await provider.updateEvent(holiday)).errorOrNull,
          isA<ForbiddenFailure>(),
        );
        expect(eventRequests(), isEmpty);
      },
    );

    test('delete: DELETE, 204 is Ok, 404 and 410 are Ok', () async {
      for (final status in [204, 200, 404, 410]) {
        final provider = build((_, _) => Reply(status, ''));
        final result = await provider.deleteEvent(event());
        expect(result.isOk, isTrue, reason: '$status');
        expect(adapter.requests.single.method, 'DELETE');
        expect(adapter.requests.single.uri.path, '$_eventsPath/ev1');
      }
    });

    test('delete failures map: 403, 401, 5xx', () async {
      var provider = build((_, _) => const Reply(403, _insufficient403));
      expect(
        (await provider.deleteEvent(event())).errorOrNull,
        isA<ForbiddenFailure>(),
      );
      provider = build((_, _) => const Reply(401, '{}'));
      expect(
        (await provider.deleteEvent(event())).errorOrNull,
        isA<NeedsReauthFailure>(),
      );
      provider = build((_, _) => const Reply(500, '{}'));
      expect(
        (await provider.deleteEvent(event())).errorOrNull,
        isA<ServerFailure>(),
      );
    });

    test('POST and PATCH are never retried on throttling', () async {
      var provider = build(
        withList((_, _) => const Reply(429, '{}', {'retry-after': '1'})),
      );
      final created = await provider.createEvent(event(id: 'l'));
      expect(created.errorOrNull, isA<ServerFailure>());
      expect(adapter.requests.where((r) => r.method == 'POST'), hasLength(1));

      provider = build(withList((_, _) => const Reply(503, '{}')));
      final updated = await provider.updateEvent(event());
      expect(updated.errorOrNull, isA<ServerFailure>());
      expect(adapter.requests.where((r) => r.method == 'PATCH'), hasLength(1));
      expect(sleeps, isEmpty);
    });

    test('a saved event that cannot be read is invalidResponse', () async {
      for (final body in ['{}', 'oops', '{"id":"x"}']) {
        final provider = build(withList((_, _) => Reply(200, body)));
        expect(
          (await provider.updateEvent(event())).errorOrNull,
          isA<InvalidResponseFailure>(),
          reason: body,
        );
      }
    });

    test('write conflicts map to conflict', () async {
      final provider = build(withList((_, _) => const Reply(409, '{}')));
      expect(
        (await provider.createEvent(event(id: 'l'))).errorOrNull,
        isA<ConflictFailure>(),
      );
    });
  });
}
