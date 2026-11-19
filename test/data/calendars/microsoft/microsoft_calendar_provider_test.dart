import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/microsoft/microsoft_calendar_provider.dart';
import 'package:navigatemyday/data/calendars/microsoft/msal_client.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/fakes/fake_msal_client.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';

import '../../http/scripted_adapter.dart';

const _graph = 'https://graph.microsoft.com/v1.0';
const _calendarsPath = '/v1.0/me/calendars';
const _calId = 'AAMkCal/1+=';
const _deltaLink =
    '$_graph/me/calendars/AAMkCal%2F1%2B%3D/calendarView/delta'
    r'?$deltatoken=tok1%2Fabc';

final _window = (
  startUtc: DateTime.utc(2026, 11, 15),
  endUtc: DateTime.utc(2026, 12, 16),
);

Map<String, dynamic> _calendarsPage(
  List<Map<String, dynamic>> items, {
  String? next,
}) => {'value': items, '@odata.nextLink': ?next};

Map<String, dynamic> _cal(
  String id,
  String name, {
  String hex = '#ff8800',
  bool canEdit = true,
}) => {'id': id, 'name': name, 'hexColor': hex, 'canEdit': canEdit};

Map<String, dynamic> _event(
  String id, {
  String subject = 'Lunch',
  String start = '2026-11-20T12:00:00.0000000',
  String end = '2026-11-20T13:00:00.0000000',
  bool allDay = false,
  String? place,
}) => {
  'id': id,
  'subject': subject,
  'isAllDay': allDay,
  'start': {'dateTime': start, 'timeZone': 'UTC'},
  'end': {'dateTime': end, 'timeZone': 'UTC'},
  if (place != null) 'location': {'displayName': place},
};

Reply _json(Object body, [int status = 200]) => Reply(status, jsonEncode(body));

void main() {
  late FakeMsalClient msal;
  late ScriptedAdapter adapter;
  late List<Duration> sleeps;

  /// A provider whose Graph answers all come from [script].
  MicrosoftCalendarProvider build(
    Reply Function(SentRequest request, int index) script, {
    String clientId = 'client-id',
  }) {
    adapter = ScriptedAdapter(script);
    return MicrosoftCalendarProvider(
      msal: msal,
      clientId: clientId,
      httpClientAdapter: adapter,
      random: Random(1),
      sleep: (d) async => sleeps.add(d),
    );
  }

  /// A provider where `me/calendars` lists one calendar (`Work`, orange) and
  /// every other request goes to [script].
  MicrosoftCalendarProvider buildWithCalendar(
    Reply Function(SentRequest request, int index) script, {
    bool canEdit = true,
    Future<String?> Function()? deviceTimeZone,
  }) {
    adapter = ScriptedAdapter((request, index) {
      if (request.uri.path == _calendarsPath) {
        return _json(_calendarsPage([_cal(_calId, 'Work', canEdit: canEdit)]));
      }
      return script(request, index);
    });
    return MicrosoftCalendarProvider(
      msal: msal,
      clientId: 'client-id',
      deviceTimeZone: deviceTimeZone,
      httpClientAdapter: adapter,
      random: Random(1),
      sleep: (d) async => sleeps.add(d),
    );
  }

  setUp(() {
    msal = FakeMsalClient();
    sleeps = [];
  });

  AppFailure failureOf<T>(Result<T, AppFailure> result) {
    expect(result, isA<Err<T, AppFailure>>(), reason: '$result');
    return (result as Err<T, AppFailure>).error;
  }

  void expectOk(Result<void, AppFailure> result, {String? reason}) {
    expect(result, isA<Ok<void, AppFailure>>(), reason: reason ?? '$result');
  }

  T valueOf<T>(Result<T, AppFailure> result) {
    expect(result, isA<Ok<T, AppFailure>>(), reason: '$result');
    return (result as Ok<T, AppFailure>).value;
  }

  CalendarEvent sample({
    String id = 'ms:AA/bb+cc=',
    bool allDay = false,
    String? location = 'Cafe',
    bool writable = true,
    String calendarId = _calId,
  }) => CalendarEvent(
    id: id,
    title: 'Lunch',
    location: location,
    startsAt: allDay ? DateTime(2026, 11, 20) : DateTime.utc(2026, 11, 20, 12),
    endsAt: allDay ? DateTime(2026, 11, 21) : DateTime.utc(2026, 11, 20, 13),
    isAllDay: allDay,
    calendarId: calendarId,
    calendarName: 'Work',
    colorValue: 0xFF123456,
    isWritable: writable,
  );

  group('identity', () {
    test('source and isConfigured', () {
      expect(
        build((r, i) => const Reply(500)).source,
        CalendarSource.microsoft,
      );
      expect(build((r, i) => const Reply(500)).isConfigured, isTrue);
      expect(
        build((r, i) => const Reply(500), clientId: '').isConfigured,
        isFalse,
      );
    });

    test('not configured: every call fails and nothing is sent', () async {
      final p = build((r, i) => const Reply(500), clientId: '');
      const notConfigured = AppFailure.notConfigured();
      expect(failureOf(await p.restore()), notConfigured);
      expect(failureOf(await p.signIn()), notConfigured);
      expect(failureOf(await p.signOut()), notConfigured);
      expect(failureOf(await p.calendars()), notConfigured);
      expect(
        failureOf(await p.events(calendarId: 'c', window: _window)),
        notConfigured,
      );
      expect(failureOf(await p.createEvent(sample())), notConfigured);
      expect(failureOf(await p.updateEvent(sample())), notConfigured);
      expect(failureOf(await p.deleteEvent(sample())), notConfigured);
      expect(adapter.requests, isEmpty);
      expect(msal.silentScopes, isEmpty);
    });
  });

  group('account', () {
    test(
      'restore: signed in returns the account, asks for both scopes',
      () async {
        final account = valueOf(
          await build((r, i) => const Reply(500)).restore(),
        );
        expect(account!.source, CalendarSource.microsoft);
        expect(account.accountId, 'fake-account-id');
        expect(account.label, 'fake.user@example.test');
        expect(msal.silentScopes.single, ['User.Read', 'Calendars.ReadWrite']);
      },
    );

    test('restore: no account is Ok(null), not an error', () async {
      msal.signedIn = false;
      expect(
        valueOf(await build((r, i) => const Reply(500)).restore()),
        isNull,
      );
    });

    test('restore: UI required is needsReauth', () async {
      msal.silentError = const MsalError(MsalErrorKind.uiRequired);
      expect(
        failureOf(await build((r, i) => const Reply(500)).restore()),
        const AppFailure.needsReauth(),
      );
    });

    test('restore: offline is offline, never needsReauth', () async {
      msal.silentError = const MsalError(MsalErrorKind.offline);
      expect(
        failureOf(await build((r, i) => const Reply(500)).restore()),
        const AppFailure.offline(),
      );
    });

    test('restore: label falls back to the display name', () async {
      msal = FakeMsalClient(username: null);
      final account = valueOf(
        await build((r, i) => const Reply(500)).restore(),
      );
      expect(account!.label, '');
    });

    test('signIn: interactive, both scopes, returns the account', () async {
      msal.signedIn = false;
      final account = valueOf(await build((r, i) => const Reply(500)).signIn());
      expect(account.label, 'fake.user@example.test');
      expect(msal.interactiveScopes.single, [
        'User.Read',
        'Calendars.ReadWrite',
      ]);
    });

    test('signIn: cancel', () async {
      msal.interactiveError = const MsalError(MsalErrorKind.cancelled);
      expect(
        failureOf(await build((r, i) => const Reply(500)).signIn()),
        const AppFailure.cancelled(),
      );
    });

    test('signIn: admin approval is forbidden with its own code', () async {
      msal.interactiveError = const MsalError(
        MsalErrorKind.adminConsentRequired,
      );
      final failure = failureOf(
        await build((r, i) => const Reply(500)).signIn(),
      );
      expect(failure, isA<ForbiddenFailure>());
      expect(
        failure.serverCode,
        MicrosoftCalendarProvider.kAdminConsentRequired,
      );
    });

    test('signIn: declined scope and plugin failure', () async {
      final p = build((r, i) => const Reply(500));
      msal.interactiveError = const MsalError(MsalErrorKind.declinedScope);
      expect(
        failureOf(await p.signIn()).serverCode,
        MicrosoftCalendarProvider.kDeclinedScope,
      );
      msal.interactiveError = const MsalError(MsalErrorKind.other);
      expect(failureOf(await p.signIn()), isA<UnknownFailure>());
    });

    test(
      'signOut: removes the account; safe when already signed out',
      () async {
        final p = build((r, i) => const Reply(500));
        expectOk(await p.signOut());
        expect(msal.signedIn, isFalse);
        expectOk(await p.signOut());
        expect(msal.signOutCalls, 2);
      },
    );

    test('signOut: a real failure is reported', () async {
      msal.signOutError = const MsalError(MsalErrorKind.other);
      expect(
        failureOf(await build((r, i) => const Reply(500)).signOut()),
        isA<UnknownFailure>(),
      );
    });

    test('D8 signOut: a real MSAL failure still clears the in-memory session; '
        'a later call is not connected', () async {
      final p = buildWithCalendar((r, i) => _json({'value': <Object>[]}));
      valueOf(await p.calendars());
      expect(
        adapter.requests.where((r) => r.uri.path == _calendarsPath),
        hasLength(1),
      );

      msal.signOutError = const MsalError(MsalErrorKind.other);
      expect(failureOf(await p.signOut()), isA<UnknownFailure>());
      // MSAL no longer holds an account for the next call.
      msal.signedIn = false;

      // The cached label and calendar list are gone, so the call fails as
      // signed out and sends no request to the calendar list.
      expect(failureOf(await p.calendars()), isA<SignedOutFailure>());
      expect(
        adapter.requests.where((r) => r.uri.path == _calendarsPath),
        hasLength(1),
      );
    });
  });

  group('calendars', () {
    test('success: all pages, sorted by name, mapped', () async {
      final p = build((r, i) {
        if (r.uri.queryParameters.containsKey(r'$skiptoken')) {
          return _json(
            _calendarsPage([_cal('c3', 'alpha', hex: '', canEdit: false)]),
          );
        }
        return _json(
          _calendarsPage([
            _cal('c1', 'Work'),
            {'name': 'no id'},
            _cal('c2', 'Birthdays', hex: '#00ff00'),
          ], next: '$_graph/me/calendars?\$skiptoken=p2'),
        );
      });
      final list = valueOf(await p.calendars());
      expect(list.map((c) => c.id), ['c3', 'c2', 'c1']);
      expect(list.map((c) => c.name), ['alpha', 'Birthdays', 'Work']);
      expect(list[0].colorValue, 0xFF8E8E93); // empty hexColor
      expect(list[0].isWritable, isFalse);
      expect(list[1].colorValue, 0xFF00FF00);
      expect(list[2].colorValue, 0xFFFF8800);
      expect(list[2].isWritable, isTrue);
      expect(
        list.every((c) => c.accountLabel == 'fake.user@example.test'),
        isTrue,
      );

      final first = adapter.requests.first;
      expect(first.method, 'GET');
      expect(first.uri.path, _calendarsPath);
      expect(first.uri.queryParameters, {
        r'$select': 'id,name,hexColor,canEdit',
        r'$top': '100',
      });
      expect(first.header('Authorization'), 'Bearer fake-token');
      expect(adapter.requests, hasLength(2));
      expect(
        adapter.requests[1].uri.toString(),
        '$_graph/me/calendars?\$skiptoken=p2',
      );
    });

    test('empty list', () async {
      final p = build((r, i) => _json(_calendarsPage([])));
      expect(valueOf(await p.calendars()), isEmpty);
    });

    test('not signed in: signedOut and no request', () async {
      msal.signedIn = false;
      final p = build((r, i) => _json(_calendarsPage([])));
      expect(failureOf(await p.calendars()), isA<SignedOutFailure>());
      expect(adapter.requests, isEmpty);
    });

    test(
      '401 with the same token after refresh: needsReauth, one request',
      () async {
        final p = build(
          (r, i) => const Reply(
            401,
            '{"error":{"code":"InvalidAuthenticationToken"}}',
          ),
        );
        final failure = failureOf(await p.calendars());
        expect(failure, isA<NeedsReauthFailure>());
        expect(failure.statusCode, 401);
        expect(adapter.requests, hasLength(1));
      },
    );

    test('401 then a new token: replayed once and succeeds', () async {
      // The first token call fetches the account label.
      msal.tokens = const ['tok-label', 'tok-old', 'tok-new'];
      final p = build((r, i) {
        if (r.header('Authorization') == 'Bearer tok-old') {
          return const Reply(
            401,
            '{"error":{"code":"InvalidAuthenticationToken"}}',
          );
        }
        return _json(_calendarsPage([_cal('c1', 'Work')]));
      });
      expect(valueOf(await p.calendars()), hasLength(1));
      expect(adapter.requests, hasLength(2));
      expect(adapter.requests[1].header('Authorization'), 'Bearer tok-new');
    });

    test(
      'token callback: MSAL needs UI is needsReauth, offline is offline',
      () async {
        final p = build((r, i) => _json(_calendarsPage([])));
        msal.silentError = const MsalError(MsalErrorKind.uiRequired);
        expect(failureOf(await p.calendars()), isA<NeedsReauthFailure>());
        msal.silentError = const MsalError(MsalErrorKind.offline);
        expect(failureOf(await p.calendars()), isA<OfflineFailure>());
        expect(adapter.requests, isEmpty);
      },
    );

    test('403 is forbidden and is not retried', () async {
      final p = build(
        (r, i) => const Reply(403, '{"error":{"code":"ErrorAccessDenied"}}'),
      );
      final failure = failureOf(await p.calendars());
      expect(failure, isA<ForbiddenFailure>());
      expect(failure.serverCode, 'ErrorAccessDenied');
      expect(adapter.requests, hasLength(1));
    });

    test('429 honors Retry-After, then succeeds', () async {
      final p = build((r, i) {
        if (i == 0) {
          return const Reply(429, '{"error":{"code":"TooManyRequests"}}', {
            'Retry-After': '3',
          });
        }
        return _json(_calendarsPage([_cal('c1', 'Work')]));
      });
      expect(valueOf(await p.calendars()), hasLength(1));
      expect(sleeps, [const Duration(seconds: 3)]);
    });

    test('503 forever: backs off, then a server failure', () async {
      final p = build(
        (r, i) => const Reply(503, '{"error":{"code":"serviceNotAvailable"}}'),
      );
      final failure = failureOf(await p.calendars());
      expect(failure, isA<ServerFailure>());
      expect(failure.statusCode, 503);
      expect(adapter.requests, hasLength(3)); // 1 + 2 retries
      expect(sleeps, hasLength(2));
    });

    test('connection error is offline', () async {
      final p = build((r, i) => const Reply.connectionError());
      expect(failureOf(await p.calendars()), isA<OfflineFailure>());
    });

    test('malformed: not JSON, no value array, foreign nextLink', () async {
      expect(
        failureOf(
          await build((r, i) => const Reply(200, '<html>')).calendars(),
        ),
        isA<InvalidResponseFailure>(),
      );
      expect(
        failureOf(await build((r, i) => _json({'nope': 1})).calendars()),
        isA<InvalidResponseFailure>(),
      );
      expect(
        failureOf(await build((r, i) => _json([1, 2])).calendars()),
        isA<InvalidResponseFailure>(),
      );
      final p = build(
        (r, i) => _json(
          _calendarsPage([_cal('c1', 'Work')], next: 'https://evil.test/x'),
        ),
      );
      expect(failureOf(await p.calendars()), isA<InvalidResponseFailure>());
      expect(adapter.requests, hasLength(1)); // the foreign URL is not called
    });
  });

  group('events', () {
    Map<String, dynamic> deltaPage(
      List<Object> items, {
      String? next,
      String? delta,
    }) => {
      'value': items,
      '@odata.nextLink': ?next,
      '@odata.deltaLink': ?delta,
    };

    test('full fetch: URL, headers, mapping, token', () async {
      final p = buildWithCalendar((r, i) {
        return _json(
          deltaPage([
            _event('AA/1', place: 'Cafe'),
            _event(
              'AA/2',
              subject: 'Holiday',
              allDay: true,
              start: '2026-11-24T00:00:00.0000000',
              end: '2026-11-25T00:00:00.0000000',
            ),
          ], delta: _deltaLink),
        );
      });
      final page = valueOf(await p.events(calendarId: _calId, window: _window));
      expect(page.fullResync, isTrue);
      expect(page.nextSyncToken, _deltaLink);
      expect(page.removedIds, isEmpty);
      expect(page.upserts.map((e) => e.id), ['ms:AA/1', 'ms:AA/2']);
      final timed = page.upserts[0];
      expect(timed.startsAt, DateTime.utc(2026, 11, 20, 12));
      expect(timed.location, 'Cafe');
      expect(timed.calendarId, _calId);
      expect(timed.calendarName, 'Work');
      expect(timed.colorValue, 0xFFFF8800);
      final allDay = page.upserts[1];
      expect(allDay.isAllDay, isTrue);
      expect(allDay.startsAt, DateTime(2026, 11, 24));
      expect(allDay.endsAt, DateTime(2026, 11, 25));

      final delta = adapter.requests.last;
      expect(delta.method, 'GET');
      expect(
        delta.uri.path,
        '/v1.0/me/calendars/AAMkCal%2F1%2B%3D/calendarView/delta',
      );
      expect(delta.uri.queryParameters, {
        'startDateTime': '2026-11-15T00:00:00.000Z',
        'endDateTime': '2026-12-16T00:00:00.000Z',
      });
      expect(
        delta.header('Prefer'),
        'outlook.timezone="UTC", odata.maxpagesize=200',
      );
      expect(delta.header('Authorization'), 'Bearer fake-token');
      expect(delta.uri.queryParameters.containsKey(r'$select'), isFalse);
    });

    test(
      'follows nextLink; an item added on page 1 and removed on page 2 is gone',
      () async {
        const next = '$_graph/me/calendars/x/calendarView/delta?\$skiptoken=s1';
        final p = buildWithCalendar((r, i) {
          if (r.uri.queryParameters.containsKey(r'$skiptoken')) {
            return _json(
              deltaPage([
                {
                  'id': 'AA/1',
                  '@removed': {'reason': 'deleted'},
                },
                _event('AA/3'),
              ], delta: _deltaLink),
            );
          }
          return _json(deltaPage([_event('AA/1'), _event('AA/2')], next: next));
        });
        final page = valueOf(
          await p.events(calendarId: _calId, window: _window),
        );
        expect(page.upserts.map((e) => e.id), ['ms:AA/2', 'ms:AA/3']);
        expect(page.removedIds, {'ms:AA/1'});
        expect(page.nextSyncToken, _deltaLink);
        // The nextLink is requested exactly as given, with the Prefer header.
        final second = adapter.requests.last;
        expect(second.uri.toString(), next);
        expect(second.header('Prefer'), contains('odata.maxpagesize=200'));
      },
    );

    test(
      'incremental: the stored deltaLink is requested as is, no window',
      () async {
        final p = buildWithCalendar((r, i) {
          return _json(
            deltaPage(
              [
                {
                  'id': 'AA/9',
                  '@removed': {'reason': 'deleted'},
                },
                {..._event('AA/8'), 'isCancelled': true},
                _event('AA/7', subject: 'Moved'),
              ],
              delta:
                  '$_graph/me/calendars/x/calendarView/delta?\$deltatoken=t2',
            ),
          );
        });
        final page = valueOf(
          await p.events(
            calendarId: _calId,
            window: _window,
            syncToken: _deltaLink,
          ),
        );
        expect(page.fullResync, isFalse);
        expect(page.upserts.single.title, 'Moved');
        expect(page.removedIds, {'ms:AA/9', 'ms:AA/8'});
        expect(page.nextSyncToken, endsWith('t2'));
        final delta = adapter.requests.last;
        expect(delta.uri.toString(), _deltaLink);
        expect(delta.uri.queryParameters.containsKey('startDateTime'), isFalse);
        expect(delta.header('Prefer'), contains('outlook.timezone="UTC"'));
      },
    );

    test('empty window: no events, still a token', () async {
      final p = buildWithCalendar(
        (r, i) => _json(deltaPage([], delta: _deltaLink)),
      );
      final page = valueOf(await p.events(calendarId: _calId, window: _window));
      expect(page.upserts, isEmpty);
      expect(page.removedIds, isEmpty);
      expect(page.fullResync, isTrue);
      expect(page.nextSyncToken, _deltaLink);
    });

    for (final status in [410, 400]) {
      test(
        '$status on a stored token: one full refetch, fullResync true',
        () async {
          final p = buildWithCalendar((r, i) {
            if (r.uri.toString() == _deltaLink) {
              return Reply(status, '{"error":{"code":"syncStateNotFound"}}');
            }
            return _json(deltaPage([_event('AA/1')], delta: _deltaLink));
          });
          final page = valueOf(
            await p.events(
              calendarId: _calId,
              window: _window,
              syncToken: _deltaLink,
            ),
          );
          expect(page.fullResync, isTrue);
          expect(page.upserts, hasLength(1));
          final calls = adapter.requests
              .where((r) => r.uri.path.contains('calendarView'))
              .toList();
          expect(calls, hasLength(2));
          expect(calls[1].uri.queryParameters, contains('startDateTime'));
        },
      );
    }

    test('410 again after the refetch is gone', () async {
      final p = buildWithCalendar(
        (r, i) => const Reply(410, '{"error":{"code":"syncStateNotFound"}}'),
      );
      final failure = failureOf(
        await p.events(
          calendarId: _calId,
          window: _window,
          syncToken: _deltaLink,
        ),
      );
      expect(failure, isA<GoneFailure>());
      expect(
        adapter.requests.where((r) => r.uri.path.contains('calendarView')),
        hasLength(2),
      );
    });

    test('400 on a full fetch is badRequest (no resync loop)', () async {
      final p = buildWithCalendar(
        (r, i) => const Reply(400, '{"error":{"code":"BadRequest"}}'),
      );
      expect(
        failureOf(await p.events(calendarId: _calId, window: _window)),
        isA<BadRequestFailure>(),
      );
      expect(
        adapter.requests.where((r) => r.uri.path.contains('calendarView')),
        hasLength(1),
      );
    });

    test('a stored token for another host is ignored: full fetch', () async {
      final p = buildWithCalendar(
        (r, i) => _json(deltaPage([], delta: _deltaLink)),
      );
      final page = valueOf(
        await p.events(
          calendarId: _calId,
          window: _window,
          syncToken: 'https://evil.test/delta?x=1',
        ),
      );
      expect(page.fullResync, isTrue);
      expect(adapter.requests.any((r) => r.uri.host == 'evil.test'), isFalse);
    });

    test('unknown calendar is notFound', () async {
      final p = buildWithCalendar((r, i) => _json(deltaPage([])));
      expect(
        failureOf(await p.events(calendarId: 'gone', window: _window)),
        isA<NotFoundFailure>(),
      );
    });

    test('calendar list failure is passed on', () async {
      final p = build(
        (r, i) => const Reply(403, '{"error":{"code":"ErrorAccessDenied"}}'),
      );
      expect(
        failureOf(await p.events(calendarId: _calId, window: _window)),
        isA<ForbiddenFailure>(),
      );
    });

    test('401 is needsReauth', () async {
      final p = buildWithCalendar(
        (r, i) =>
            const Reply(401, '{"error":{"code":"InvalidAuthenticationToken"}}'),
      );
      expect(
        failureOf(await p.events(calendarId: _calId, window: _window)),
        isA<NeedsReauthFailure>(),
      );
    });

    test('429 then success honors Retry-After', () async {
      final p = buildWithCalendar((r, i) {
        if (r.uri.path.contains('calendarView') && sleeps.isEmpty) {
          return const Reply(429, '{"error":{"code":"TooManyRequests"}}', {
            'Retry-After': '7',
          });
        }
        return _json(deltaPage([_event('AA/1')], delta: _deltaLink));
      });
      final page = valueOf(await p.events(calendarId: _calId, window: _window));
      expect(page.upserts, hasLength(1));
      expect(sleeps, [const Duration(seconds: 7)]);
    });

    test(
      'malformed: not JSON, no value, foreign nextLink, bad items',
      () async {
        expect(
          failureOf(
            await buildWithCalendar((r, i) => const Reply(200, 'oops'))
                .events(calendarId: _calId, window: _window),
          ),
          isA<InvalidResponseFailure>(),
        );
        expect(
          failureOf(
            await buildWithCalendar((r, i) => _json({'x': 1}))
                .events(calendarId: _calId, window: _window),
          ),
          isA<InvalidResponseFailure>(),
        );
        final foreign = buildWithCalendar(
          (r, i) => _json(deltaPage([], next: 'http://graph.microsoft.com/x')),
        );
        expect(
          failureOf(await foreign.events(calendarId: _calId, window: _window)),
          isA<InvalidResponseFailure>(),
        );

        // Unusable items are skipped; the good one and the token survive.
        final lenient = buildWithCalendar(
          (r, i) => _json(
            deltaPage([
              'junk',
              {'subject': 'no id'},
              {'id': 'AA/5', 'subject': 'no times'},
              _event('AA/6'),
            ], delta: 'https://evil.test/d'),
          ),
        );
        final page = valueOf(
          await lenient.events(calendarId: _calId, window: _window),
        );
        expect(page.upserts.map((e) => e.id), ['ms:AA/6']);
        expect(page.nextSyncToken, isNull); // a foreign deltaLink is not kept
      },
    );

    test(
      'endless paging stops at the page cap with a server failure',
      () async {
        final p = buildWithCalendar(
          (r, i) => _json(
            deltaPage(
              [],
              next: '$_graph/me/calendars/x/calendarView/delta?\$skiptoken=$i',
            ),
          ),
        );
        final failure = failureOf(
          await p.events(calendarId: _calId, window: _window),
        );
        expect(failure, isA<ServerFailure>());
        expect(
          adapter.requests.where((r) => r.uri.path.contains('calendarView')),
          hasLength(100),
        );
      },
    );
  });

  group('createEvent', () {
    Reply saved(Object? _) => _json({
      ..._event('NEW/1', place: 'Cafe'),
      'bodyPreview': 'ignored',
    }, 201);

    test('posts only the modeled fields, returns the saved event', () async {
      final p = buildWithCalendar((r, i) => saved(r));
      final result = valueOf(
        await p.createEvent(sample(id: 'draft').copyWith(groupName: 'Family')),
      );
      expect(result.id, 'ms:NEW/1');
      expect(result.calendarId, _calId);
      expect(result.calendarName, 'Work');
      expect(result.colorValue, 0xFF123456);
      expect(result.groupName, 'Family');
      expect(result.startsAt, DateTime.utc(2026, 11, 20, 12));

      final post = adapter.requests.last;
      expect(post.method, 'POST');
      expect(post.uri.path, '/v1.0/me/calendars/AAMkCal%2F1%2B%3D/events');
      expect(post.header('Prefer'), 'outlook.timezone="UTC"');
      expect(post.body, {
        'subject': 'Lunch',
        'isAllDay': false,
        'start': {'dateTime': '2026-11-20T12:00:00', 'timeZone': 'UTC'},
        'end': {'dateTime': '2026-11-20T13:00:00', 'timeZone': 'UTC'},
        'location': {'displayName': 'Cafe'},
      });
    });

    test('all-day uses the device zone, or UTC without one', () async {
      var p = buildWithCalendar(
        (r, i) => saved(r),
        deviceTimeZone: () async => 'Europe/Berlin',
      );
      valueOf(await p.createEvent(sample(allDay: true, location: null)));
      var body = adapter.requests.last.body as Map<String, dynamic>;
      expect(body['isAllDay'], isTrue);
      expect(body['start'], {
        'dateTime': '2026-11-20T00:00:00',
        'timeZone': 'Europe/Berlin',
      });
      expect(body['end'], {
        'dateTime': '2026-11-21T00:00:00',
        'timeZone': 'Europe/Berlin',
      });
      expect(body.containsKey('location'), isFalse);

      p = buildWithCalendar((r, i) => saved(r));
      valueOf(await p.createEvent(sample(allDay: true)));
      body = adapter.requests.last.body as Map<String, dynamic>;
      expect((body['start'] as Map)['timeZone'], 'UTC');
    });

    test('a read-only calendar is refused before any request', () async {
      final p = buildWithCalendar((r, i) => saved(r));
      expect(
        failureOf(await p.createEvent(sample(writable: false))),
        isA<ForbiddenFailure>(),
      );
      expect(adapter.requests, isEmpty);
    });

    test('401 is needsReauth, 403 forbidden', () async {
      var p = buildWithCalendar((r, i) => const Reply(401, '{}'));
      expect(
        failureOf(await p.createEvent(sample())),
        isA<NeedsReauthFailure>(),
      );
      p = buildWithCalendar(
        (r, i) => const Reply(403, '{"error":{"code":"ErrorAccessDenied"}}'),
      );
      expect(failureOf(await p.createEvent(sample())), isA<ForbiddenFailure>());
    });

    test('429 is not retried (POST is not idempotent)', () async {
      final p = buildWithCalendar(
        (r, i) => const Reply(429, '{"error":{"code":"TooManyRequests"}}', {
          'Retry-After': '1',
        }),
      );
      final failure = failureOf(await p.createEvent(sample()));
      expect(failure, isA<ServerFailure>());
      expect(failure.statusCode, 429);
      expect(adapter.requests.where((r) => r.method == 'POST'), hasLength(1));
      expect(sleeps, isEmpty);
    });

    test('malformed response is invalidResponse', () async {
      for (final reply in [
        const Reply(201, 'created'),
        const Reply(201, '{}'),
        _json({'id': 'X'}, 201),
      ]) {
        final p = buildWithCalendar((r, i) => reply);
        expect(
          failureOf(await p.createEvent(sample())),
          isA<InvalidResponseFailure>(),
        );
      }
    });
  });

  group('updateEvent', () {
    test(
      'patches one event by encoded id, never sends body or a calendar',
      () async {
        final p = buildWithCalendar(
          (r, i) => _json(_event('AA/bb+cc=', subject: 'Brunch')),
        );
        final result = valueOf(
          await p.updateEvent(sample().copyWith(title: 'Brunch')),
        );
        expect(result.title, 'Brunch');
        expect(result.id, 'ms:AA/bb+cc=');

        final patch = adapter.requests.last;
        expect(patch.method, 'PATCH');
        expect(patch.uri.path, '/v1.0/me/events/AA%2Fbb%2Bcc%3D');
        expect(patch.header('Prefer'), 'outlook.timezone="UTC"');
        final body = patch.body as Map<String, dynamic>;
        expect(body.keys.toSet(), {
          'subject',
          'isAllDay',
          'start',
          'end',
          'location',
        });
        expect(body['subject'], 'Brunch');
      },
    );

    test('an emptied location is cleared', () async {
      final p = buildWithCalendar((r, i) => _json(_event('AA/bb+cc=')));
      valueOf(await p.updateEvent(sample(location: null)));
      expect((adapter.requests.last.body as Map)['location'], {
        'displayName': '',
      });
    });

    test('a timed event turned all-day', () async {
      final p = buildWithCalendar(
        (r, i) => _json(
          _event(
            'AA/bb+cc=',
            allDay: true,
            start: '2026-11-20T00:00:00.0000000',
            end: '2026-11-21T00:00:00.0000000',
          ),
        ),
      );
      final result = valueOf(await p.updateEvent(sample(allDay: true)));
      expect(result.isAllDay, isTrue);
      expect(result.startsAt, DateTime(2026, 11, 20));
      expect((adapter.requests.last.body as Map)['isAllDay'], isTrue);
    });

    test('an id of another provider is badRequest, nothing sent', () async {
      final p = buildWithCalendar((r, i) => _json(_event('x')));
      expect(
        failureOf(await p.updateEvent(sample(id: 'google:c:e'))),
        isA<BadRequestFailure>(),
      );
      expect(adapter.requests, isEmpty);
    });

    test('moving a known event to another calendar is badRequest', () async {
      final p = buildWithCalendar((r, i) {
        if (r.uri.path.contains('calendarView')) {
          return _json({
            'value': [_event('AA/bb+cc=')],
            '@odata.deltaLink': _deltaLink,
          });
        }
        return _json(_event('AA/bb+cc='));
      });
      valueOf(await p.events(calendarId: _calId, window: _window));
      final before = adapter.requests.length;
      expect(
        failureOf(await p.updateEvent(sample(calendarId: 'other'))),
        isA<BadRequestFailure>(),
      );
      expect(adapter.requests, hasLength(before));
      // The same calendar still works.
      valueOf(await p.updateEvent(sample()));
    });

    test('read-only, 404, 401, 5xx (not retried), malformed', () async {
      var p = buildWithCalendar((r, i) => _json(_event('x')));
      expect(
        failureOf(await p.updateEvent(sample(writable: false))),
        isA<ForbiddenFailure>(),
      );
      p = buildWithCalendar(
        (r, i) => const Reply(404, '{"error":{"code":"ErrorItemNotFound"}}'),
      );
      expect(failureOf(await p.updateEvent(sample())), isA<NotFoundFailure>());
      p = buildWithCalendar((r, i) => const Reply(401, '{}'));
      expect(
        failureOf(await p.updateEvent(sample())),
        isA<NeedsReauthFailure>(),
      );
      p = buildWithCalendar((r, i) => const Reply(503, '{}'));
      expect(failureOf(await p.updateEvent(sample())), isA<ServerFailure>());
      expect(adapter.requests.where((r) => r.method == 'PATCH'), hasLength(1));
      p = buildWithCalendar((r, i) => const Reply(200, '[]'));
      expect(
        failureOf(await p.updateEvent(sample())),
        isA<InvalidResponseFailure>(),
      );
    });
  });

  group('deleteEvent', () {
    test('success (204) deletes by encoded id', () async {
      final p = buildWithCalendar((r, i) => const Reply(204));
      expectOk(await p.deleteEvent(sample()));
      final delete = adapter.requests.last;
      expect(delete.method, 'DELETE');
      expect(delete.uri.path, '/v1.0/me/events/AA%2Fbb%2Bcc%3D');
    });

    test('404 and 410 mean already gone: success', () async {
      for (final status in [404, 410]) {
        final p = buildWithCalendar((r, i) => Reply(status, '{}'));
        expectOk(await p.deleteEvent(sample()), reason: '$status');
      }
    });

    test('403 is forbidden, 401 needsReauth', () async {
      var p = buildWithCalendar(
        (r, i) => const Reply(403, '{"error":{"code":"ErrorAccessDenied"}}'),
      );
      expect(failureOf(await p.deleteEvent(sample())), isA<ForbiddenFailure>());
      p = buildWithCalendar((r, i) => const Reply(401, '{}'));
      expect(
        failureOf(await p.deleteEvent(sample())),
        isA<NeedsReauthFailure>(),
      );
    });

    test('503 is retried (DELETE is idempotent), then succeeds', () async {
      final p = buildWithCalendar(
        (r, i) => r.method == 'DELETE' && sleeps.isEmpty
            ? const Reply(503, '{}', {'Retry-After': '2'})
            : const Reply(204),
      );
      expectOk(await p.deleteEvent(sample()));
      expect(sleeps, [const Duration(seconds: 2)]);
    });

    test('429 forever is a throttling failure', () async {
      final p = buildWithCalendar((r, i) => const Reply(429, '{}'));
      final failure = failureOf(await p.deleteEvent(sample()));
      expect(failure, isA<ServerFailure>());
      expect(failure.statusCode, 429);
    });

    test('read-only or foreign id: nothing sent', () async {
      final p = buildWithCalendar((r, i) => const Reply(204));
      expect(
        failureOf(await p.deleteEvent(sample(writable: false))),
        isA<ForbiddenFailure>(),
      );
      expect(
        failureOf(await p.deleteEvent(sample(id: 'apple:x'))),
        isA<BadRequestFailure>(),
      );
      expect(adapter.requests, isEmpty);
    });
  });

  test('sign-out forgets the calendar list: events fetches it again', () async {
    final p = buildWithCalendar(
      (r, i) => _json({'value': <Object>[], '@odata.deltaLink': _deltaLink}),
    );
    valueOf(await p.events(calendarId: _calId, window: _window));
    valueOf(await p.events(calendarId: _calId, window: _window));
    expect(
      adapter.requests.where((r) => r.uri.path == _calendarsPath),
      hasLength(1),
    );
    valueOf(await p.signOut());
    msal.signedIn = true;
    valueOf(await p.events(calendarId: _calId, window: _window));
    expect(
      adapter.requests.where((r) => r.uri.path == _calendarsPath),
      hasLength(2),
    );
  });
}
