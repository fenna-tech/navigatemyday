import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/calendar_cache.dart';
import 'package:navigatemyday/data/calendars/microsoft/microsoft_calendar_provider.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_events_page.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository.dart';
import 'package:navigatemyday/data/calendars/sync/drift_calendar_sync_repository.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_cache.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_provider.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

import '../calendar_test_support.dart';

const _google = CalendarSource.google;
const _ms = CalendarSource.microsoft;

/// Local wall-clock times, as the instants the repository receives.
final _morning = localInstant(11, 15, 10);
final _afternoon = localInstant(11, 15, 15);
final _tomorrow = localInstant(11, 16, 10);

String _gid(String event, [String calendar = 'cal-1']) =>
    'google:$calendar:$event';

class _Reauth {
  final List<(CalendarSource, AppFailure)> calls = [];
  void call(CalendarSource source, AppFailure failure) =>
      calls.add((source, failure));
}

class _Harness {
  _Harness(this.cache) {
    repo = DriftCalendarSyncRepository(
      cache: cache,
      providers: {_google: google, _ms: microsoft},
      onReauthNeeded: reauth.call,
    );
  }

  final CalendarCache cache;
  final FakeCalendarProvider google = FakeCalendarProvider(source: _google);
  final FakeCalendarProvider microsoft = FakeCalendarProvider(source: _ms);
  final _Reauth reauth = _Reauth();
  late final DriftCalendarSyncRepository repo;

  Future<SyncOutcome> refresh(
    Set<String> ids, {
    DateTime? now,
    CalendarSource source = _google,
  }) => repo.refresh(source, ids, nowUtc: now ?? _morning);

  Future<List<CalendarEvent>> cached(
    Set<String> ids, [
    CalendarSource source = _google,
  ]) => cache.eventsFor(source, ids);

  /// The provider serves [pages] by calendar id, one page per call.
  void serve(Map<String, List<ProviderEventsPage>> pages) {
    final next = {
      for (final e in pages.entries) e.key: [...e.value],
    };
    google.onEvents = (call) {
      final queue = next[call.calendarId];
      if (queue == null || queue.isEmpty) {
        return const Err(AppFailure.notFound());
      }
      return Ok(queue.removeAt(0));
    };
  }
}

ProviderEventsPage _full(List<CalendarEvent> events, {String token = 't1'}) =>
    ProviderEventsPage(upserts: events, nextSyncToken: token, fullResync: true);

ProviderEventsPage _delta({
  List<CalendarEvent> upserts = const [],
  Set<String> removed = const {},
  String token = 't2',
}) => ProviderEventsPage(
  upserts: upserts,
  removedIds: removed,
  nextSyncToken: token,
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('failureNeedsReauth', () {
    test('needsReauth, Google insufficientPermissions, MS declined_scope', () {
      expect(failureNeedsReauth(const AppFailure.needsReauth()), isTrue);
      expect(
        failureNeedsReauth(
          const AppFailure.forbidden(serverCode: 'insufficientPermissions'),
        ),
        isTrue,
      );
      expect(
        failureNeedsReauth(
          const AppFailure.forbidden(serverCode: 'declined_scope'),
        ),
        isTrue,
      );
    });

    test('nothing else', () {
      for (final failure in const [
        AppFailure.forbidden(),
        AppFailure.forbidden(serverCode: 'admin_consent_required'),
        AppFailure.offline(),
        AppFailure.server(statusCode: 500),
        AppFailure.signedOut(),
        AppFailure.gone(),
      ]) {
        expect(failureNeedsReauth(failure), isFalse, reason: '$failure');
      }
    });

    test('the Microsoft code literal matches the provider', () {
      expect(kMicrosoftDeclinedScope, MicrosoftCalendarProvider.kDeclinedScope);
    });
  });

  group('calendarSyncWindow', () {
    test('is local today 00:00 to +31 days 00:00, as UTC', () {
      final window = calendarSyncWindow(_afternoon);
      expect(window.startUtc, DateTime(2026, 11, 15).toUtc());
      expect(window.endUtc, DateTime(2026, 12, 16).toUtc());
      expect(window.startUtc.isUtc && window.endUtc.isUtc, isTrue);
    });

    test('rolls over at local midnight', () {
      expect(
        calendarSyncWindow(_tomorrow).startUtc,
        DateTime(2026, 11, 16).toUtc(),
      );
    });
  });

  group('calendarSourceOfEventId', () {
    test('maps the provider prefixes', () {
      expect(calendarSourceOfEventId('google:c:e'), CalendarSource.google);
      expect(calendarSourceOfEventId('ms:AAA='), CalendarSource.microsoft);
      expect(calendarSourceOfEventId('apple:E1'), CalendarSource.apple);
      expect(calendarSourceOfEventId('sample-dentist'), isNull);
    });
  });

  for (final backend in ['fake cache', 'drift cache']) {
    group('with the $backend', () {
      late _Harness h;
      AppDatabase? db;

      setUp(() {
        final clock = FixedClock(DateTime.utc(2026, 11, 15, 12));
        if (backend == 'fake cache') {
          db = null;
          h = _Harness(FakeCalendarCache(clock: clock));
        } else {
          final database = AppDatabase.inMemory();
          db = database;
          h = _Harness(DriftCalendarCache(database, clock: clock));
        }
      });

      tearDown(() async => db?.close());

      group('refresh', () {
        test('the first sync is a full fetch of the window', () async {
          h.serve({
            'cal-1': [
              _full([timedEvent(_gid('e1'))]),
            ],
          });

          final outcome = await h.refresh({'cal-1'});

          expect(outcome.failures, isEmpty);
          expect(outcome.anySucceeded, isTrue);
          expect(outcome.lastSuccessAt, isNotNull);
          final call = h.google.eventCalls.single;
          expect(call.syncToken, isNull);
          expect(call.window, calendarSyncWindow(_morning));
          expect((await h.cached({'cal-1'})).map((e) => e.id), [_gid('e1')]);
          final state = await h.cache.syncState(_google, 'cal-1');
          expect(state!.syncToken, 't1');
          expect(state.windowStart, calendarSyncWindow(_morning).startUtc);
        });

        test('the next sync of the same day is incremental', () async {
          h.serve({
            'cal-1': [
              _full([timedEvent(_gid('e1')), timedEvent(_gid('e2'))]),
              _delta(
                upserts: [timedEvent(_gid('e3'), title: 'New')],
                removed: {_gid('e1')},
              ),
            ],
          });

          await h.refresh({'cal-1'});
          final outcome = await h.refresh({'cal-1'}, now: _afternoon);

          expect(outcome.anySucceeded, isTrue);
          expect(h.google.eventCalls.last.syncToken, 't1');
          expect((await h.cached({'cal-1'})).map((e) => e.id).toSet(), {
            _gid('e2'),
            _gid('e3'),
          });
        });

        test('a new day resets the token and fetches in full', () async {
          h.serve({
            'cal-1': [
              _full([timedEvent(_gid('e1'))]),
              _full([timedEvent(_gid('e2'))], token: 't9'),
            ],
          });

          await h.refresh({'cal-1'});
          await h.refresh({'cal-1'}, now: _tomorrow);

          final second = h.google.eventCalls.last;
          expect(second.syncToken, isNull);
          expect(second.window, calendarSyncWindow(_tomorrow));
          // Replaced, not merged.
          expect((await h.cached({'cal-1'})).map((e) => e.id), [_gid('e2')]);
          final state = await h.cache.syncState(_google, 'cal-1');
          expect(state!.windowStart, calendarSyncWindow(_tomorrow).startUtc);
          expect(state.syncToken, 't9');
        });

        test('a stored window that differs resets the token', () async {
          // E.g. the device time zone changed since the last fetch.
          final stale = (
            startUtc: calendarSyncWindow(_morning).startUtc
                .add(const Duration(hours: 2)),
            endUtc: calendarSyncWindow(_morning).endUtc
                .add(const Duration(hours: 2)),
          );
          await h.cache.applyPage(
            _google,
            'cal-1',
            _full([timedEvent(_gid('old'))], token: 'stale'),
            window: stale,
          );
          h.serve({
            'cal-1': [
              _full([timedEvent(_gid('e1'))]),
            ],
          });

          await h.refresh({'cal-1'});

          expect(h.google.eventCalls.single.syncToken, isNull);
          expect((await h.cached({'cal-1'})).map((e) => e.id), [_gid('e1')]);
        });

        test(
          'partial failure: a failing calendar does not stop the others',
          () async {
            h.google.onEvents = (call) => switch (call.calendarId) {
              'bad' => const Err(AppFailure.server(statusCode: 500)),
              'a' => Ok(_full([timedEvent(_gid('ea', 'a'), calendarId: 'a')])),
              _ => Ok(_full([timedEvent(_gid('ec', 'c'), calendarId: 'c')])),
            };

            final outcome = await h.refresh({'a', 'bad', 'c'});

            expect(outcome.failures.keys, ['bad']);
            expect(outcome.failures['bad'], isA<ServerFailure>());
            expect(outcome.anySucceeded, isTrue);
            expect(outcome.isComplete, isFalse);
            expect(
              (await h.cached({'a', 'bad', 'c'})).map((e) => e.id).toSet(),
              {_gid('ea', 'a'), _gid('ec', 'c')},
            );
            expect(h.reauth.calls, isEmpty);
          },
        );

        test('a failing calendar keeps its cached events', () async {
          h.serve({
            'cal-1': [
              _full([timedEvent(_gid('e1'))]),
            ],
          });
          await h.refresh({'cal-1'});
          h.google.onEvents = (_) => const Err(AppFailure.server());

          final outcome = await h.refresh({'cal-1'});

          expect(outcome.failures['cal-1'], isA<ServerFailure>());
          expect((await h.cached({'cal-1'})).map((e) => e.id), [_gid('e1')]);
        });

        test(
          'offline: the cache stays and lastSuccessAt is the earlier one',
          () async {
            h.serve({
              'cal-1': [
                _full([timedEvent(_gid('e1'))]),
              ],
            });
            final first = await h.refresh({'cal-1'});
            h.google.onEvents = (_) => const Err(AppFailure.offline());

            final outcome = await h.refresh({'cal-1'}, now: _afternoon);

            expect(outcome.anySucceeded, isFalse);
            expect(outcome.failures['cal-1'], isA<OfflineFailure>());
            expect(outcome.lastSuccessAt, first.lastSuccessAt);
            expect((await h.cached({'cal-1'})).map((e) => e.id), [_gid('e1')]);
            expect(h.reauth.calls, isEmpty);
          },
        );

        test('offline on the first calendar skips the rest', () async {
          h.google.onEvents = (_) => const Err(AppFailure.offline());

          final outcome = await h.refresh({'a', 'b', 'c'});

          expect(h.google.eventCalls, hasLength(1));
          expect(outcome.failures.keys.toSet(), {'a', 'b', 'c'});
          expect(
            outcome.failures.values.every((f) => f is OfflineFailure),
            isTrue,
          );
        });

        test(
          'needsReauth reaches CalendarAccounts once and skips the rest',
          () async {
            h.google.onEvents = (_) => const Err(AppFailure.needsReauth());

            final outcome = await h.refresh({'a', 'b'});

            expect(h.google.eventCalls, hasLength(1));
            expect(outcome.failures.keys.toSet(), {'a', 'b'});
            expect(h.reauth.calls, hasLength(1));
            expect(h.reauth.calls.single.$1, _google);
            expect(h.reauth.calls.single.$2, isA<NeedsReauthFailure>());
          },
        );

        test(
          'Google insufficientPermissions reaches CalendarAccounts',
          () async {
            h.google.onEvents = (_) => const Err(
              AppFailure.forbidden(
                statusCode: 403,
                serverCode: 'insufficientPermissions',
              ),
            );
            await h.refresh({'cal-1'});
            expect(h.reauth.calls.single.$1, _google);
          },
        );

        test('Microsoft declined_scope reaches CalendarAccounts', () async {
          h.microsoft.onEvents = (_) =>
              const Err(AppFailure.forbidden(serverCode: 'declined_scope'));
          await h.refresh({'cal-1'}, source: _ms);
          expect(h.reauth.calls.single.$1, _ms);
        });

        test('a plain forbidden does not mark the account', () async {
          h.google.onEvents = (_) => const Err(AppFailure.forbidden());
          final outcome = await h.refresh({'cal-1'});
          expect(outcome.failures['cal-1'], isA<ForbiddenFailure>());
          expect(h.reauth.calls, isEmpty);
        });

        test('a provider that answers gone for a token starts over', () async {
          h.serve({
            'cal-1': [
              _full([timedEvent(_gid('e1'))]),
            ],
          });
          await h.refresh({'cal-1'});
          var calls = 0;
          h.google.onEvents = (call) {
            calls++;
            if (call.syncToken != null) return const Err(AppFailure.gone());
            return Ok(_full([timedEvent(_gid('e2'))], token: 'fresh'));
          };

          final outcome = await h.refresh({'cal-1'}, now: _afternoon);

          expect(outcome.failures, isEmpty);
          expect(calls, 2);
          expect((await h.cached({'cal-1'})).map((e) => e.id), [_gid('e2')]);
        });

        test('empty titles are normalized to an empty string', () async {
          h.serve({
            'cal-1': [
              _full([
                timedEvent(_gid('e1'), title: '   '),
                timedEvent(_gid('e2'), title: 'Lunch'),
              ]),
            ],
          });
          await h.refresh({'cal-1'});
          final titles = {
            for (final e in await h.cached({'cal-1'})) e.id: e.title,
          };
          expect(titles, {_gid('e1'): '', _gid('e2'): 'Lunch'});
        });

        test('an event outside the window is not kept; one that moved out is '
            'removed', () async {
          final far = CalendarEvent(
            id: _gid('far'),
            title: 'Far',
            startsAt: DateTime(2027, 3, 1, 9).toUtc(),
            endsAt: DateTime(2027, 3, 1, 10).toUtc(),
            calendarId: 'cal-1',
            calendarName: 'Personal',
            colorValue: 1,
          );
          h.serve({
            'cal-1': [
              _full([timedEvent(_gid('e1')), far]),
              _delta(upserts: [far.copyWith(id: _gid('e1'))]),
            ],
          });

          await h.refresh({'cal-1'});
          expect((await h.cached({'cal-1'})).map((e) => e.id), [_gid('e1')]);

          await h.refresh({'cal-1'}, now: _afternoon);
          expect(await h.cached({'cal-1'}), isEmpty);
        });

        test('a multi-day event that started before today is kept', () async {
          final running = CalendarEvent(
            id: _gid('trip'),
            title: 'Trip',
            startsAt: DateTime(2026, 11, 10),
            endsAt: DateTime(2026, 11, 18),
            isAllDay: true,
            calendarId: 'cal-1',
            calendarName: 'Personal',
            colorValue: 1,
          );
          h.serve({
            'cal-1': [
              _full([running]),
            ],
          });
          await h.refresh({'cal-1'});
          expect((await h.cached({'cal-1'})).map((e) => e.id), [_gid('trip')]);
        });

        test('no calendars: nothing is asked', () async {
          final outcome = await h.refresh({});
          expect(h.google.eventCalls, isEmpty);
          expect(outcome.failures, isEmpty);
          expect(outcome.anySucceeded, isFalse);
        });

        test('a source without provider reports notConfigured', () async {
          final outcome = await h.refresh({'x'}, source: CalendarSource.apple);
          expect(outcome.failures['x'], isA<NotConfiguredFailure>());
        });

        test('a provider without client id reports notConfigured', () async {
          h.google.configured = false;
          final outcome = await h.refresh({'x'});
          expect(outcome.failures['x'], isA<NotConfiguredFailure>());
          expect(h.google.eventCalls, isEmpty);
        });

        test('a provider that throws is mapped, not leaked', () async {
          h.google.onEvents = (_) => throw StateError('boom');
          final outcome = await h.refresh({'cal-1'});
          expect(outcome.failures['cal-1'], isA<UnknownFailure>());
        });

        test('sources are independent', () async {
          h.google.onEvents = (_) => const Err(AppFailure.needsReauth());
          h.microsoft.onEvents = (_) =>
              Ok(_full([timedEvent('ms:e1', calendarId: 'm1')]));

          await h.refresh({'cal-1'});
          final outcome = await h.refresh({'m1'}, source: _ms);

          expect(outcome.failures, isEmpty);
          expect(h.reauth.calls.map((c) => c.$1), [_google]);
        });
      });

      group('single flight', () {
        test('overlapping refreshes of a source run once', () async {
          final gate = Completer<void>();
          h.google.onEvents = (call) async {
            await gate.future;
            return Ok(_full([timedEvent(_gid('e1'))]));
          };

          final a = h.refresh({'cal-1'});
          final b = h.refresh({'cal-1'});
          final c = h.refresh({});
          gate.complete();
          final outcomes = await Future.wait([a, b, c]);

          expect(h.google.eventCalls, hasLength(1));
          expect(outcomes[0], outcomes[1]);
          expect(outcomes[2], outcomes[0]);
        });

        test('another calendar set waits for the running one', () async {
          final gate = Completer<void>();
          final order = <String>[];
          h.google.onEvents = (call) async {
            order.add('start ${call.calendarId}');
            if (call.calendarId == 'a') await gate.future;
            order.add('end ${call.calendarId}');
            return Ok(_full([]));
          };

          final first = h.refresh({'a'});
          final second = h.refresh({'a', 'b'});
          await pumpEventQueue();
          expect(order, ['start a']);
          gate.complete();
          await Future.wait([first, second]);

          expect(order, [
            'start a',
            'end a',
            'start a',
            'end a',
            'start b',
            'end b',
          ]);
        });

        test('a finished refresh can be run again', () async {
          h.serve({
            'cal-1': [_full([]), _delta()],
          });
          await h.refresh({'cal-1'});
          await h.refresh({'cal-1'});
          expect(h.google.eventCalls, hasLength(2));
        });

        test('different sources do not wait for each other', () async {
          final gate = Completer<void>();
          h.google.onEvents = (_) async {
            await gate.future;
            return Ok(_full([]));
          };
          final slow = h.refresh({'cal-1'});
          final fast = await h.refresh({'m1'}, source: _ms);
          expect(fast.anySucceeded, isTrue);
          gate.complete();
          await slow;
        });
      });

      group('writes', () {
        CalendarEvent draft({String calendarId = 'cal-1'}) =>
            timedEvent('draft', calendarId: calendarId, title: 'New');

        test(
          'create: provider call, then write-through to the cache',
          () async {
            h.google.onCreate = (event) =>
                Ok(event.copyWith(id: _gid('new1'), title: 'New'));

            final result = await h.repo.createEvent(_google, draft());

            expect(result.valueOrNull!.id, _gid('new1'));
            expect(h.google.created.single.title, 'New');
            expect((await h.cached({'cal-1'})).map((e) => e.id), [
              _gid('new1'),
            ]);
          },
        );

        test(
          'create in a read-only calendar is forbidden, nothing sent',
          () async {
            final result = await h.repo.createEvent(
              _google,
              timedEvent('draft', isWritable: false),
            );
            expect(result.errorOrNull, isA<ForbiddenFailure>());
            expect(h.google.created, isEmpty);
          },
        );

        test('create for a source without provider is notConfigured', () async {
          final result = await h.repo.createEvent(
            CalendarSource.apple,
            draft(),
          );
          expect(result.errorOrNull, isA<NotConfiguredFailure>());
        });

        test('create failure leaves the cache alone', () async {
          h.google.onCreate = (_) => const Err(AppFailure.offline());
          final result = await h.repo.createEvent(_google, draft());
          expect(result.errorOrNull, isA<OfflineFailure>());
          expect(await h.cached({'cal-1'}), isEmpty);
        });

        test('update: write-through replaces the cached event', () async {
          h.serve({
            'cal-1': [
              _full([timedEvent(_gid('e1'))]),
            ],
          });
          await h.refresh({'cal-1'});

          final result = await h.repo.updateEvent(
            timedEvent(_gid('e1'), title: 'Renamed'),
          );

          expect(result.isOk, isTrue);
          final cached = await h.cached({'cal-1'});
          expect(cached.single.title, 'Renamed');
          expect(h.google.updated.single.id, _gid('e1'));
        });

        test('update with a changed id removes the old row', () async {
          h.serve({
            'cal-1': [
              _full([timedEvent(_gid('e1'))]),
            ],
          });
          await h.refresh({'cal-1'});
          await h.cache.setTravelModeOverride(_gid('e1'), TravelMode.walking);
          h.google.onUpdate = (event) => Ok(event.copyWith(id: _gid('e1b')));

          final result = await h.repo.updateEvent(timedEvent(_gid('e1')));

          expect(result.valueOrNull!.id, _gid('e1b'));
          final cached = await h.cached({'cal-1'});
          expect(cached.map((e) => e.id), [_gid('e1b')]);
          // The local override moves to the new row.
          expect(cached.single.travelModeOverride, TravelMode.walking);
        });

        test(
          'update that moves the event to another calendar is badRequest',
          () async {
            h.serve({
              'cal-1': [
                _full([timedEvent(_gid('e1'))]),
              ],
            });
            await h.refresh({'cal-1'});

            final result = await h.repo.updateEvent(
              timedEvent(_gid('e1'), calendarId: 'cal-2'),
            );

            expect(result.errorOrNull, isA<BadRequestFailure>());
            expect(h.google.updated, isEmpty);
            expect((await h.cached({'cal-1'})).single.calendarId, 'cal-1');
          },
        );

        test('update of an event cached as read-only is forbidden', () async {
          h.serve({
            'cal-1': [
              _full([timedEvent(_gid('e1'), isWritable: false)]),
            ],
          });
          await h.refresh({'cal-1'});
          final result = await h.repo.updateEvent(timedEvent(_gid('e1')));
          expect(result.errorOrNull, isA<ForbiddenFailure>());
          expect(h.google.updated, isEmpty);
        });

        test('update of a read-only event is forbidden', () async {
          final result = await h.repo.updateEvent(
            timedEvent(_gid('e1'), isWritable: false),
          );
          expect(result.errorOrNull, isA<ForbiddenFailure>());
        });

        test('update with an unknown id prefix is badRequest', () async {
          final result = await h.repo.updateEvent(timedEvent('sample-1'));
          expect(result.errorOrNull, isA<BadRequestFailure>());
        });

        test('update failure leaves the cache alone', () async {
          h.serve({
            'cal-1': [
              _full([timedEvent(_gid('e1'))]),
            ],
          });
          await h.refresh({'cal-1'});
          h.google.onUpdate = (_) => const Err(AppFailure.server());

          final result = await h.repo.updateEvent(
            timedEvent(_gid('e1'), title: 'Renamed'),
          );

          expect(result.errorOrNull, isA<ServerFailure>());
          expect((await h.cached({'cal-1'})).single.title, 'Dentist');
        });

        test(
          'a write that needs sign-in again reaches CalendarAccounts',
          () async {
            h.google.onUpdate = (_) => const Err(AppFailure.needsReauth());
            await h.repo.updateEvent(timedEvent(_gid('e1')));
            expect(h.reauth.calls.single.$1, _google);
          },
        );

        test('delete: provider call, then removed from the cache', () async {
          h.serve({
            'cal-1': [
              _full([timedEvent(_gid('e1')), timedEvent(_gid('e2'))]),
            ],
          });
          await h.refresh({'cal-1'});

          final result = await h.repo.deleteEvent(timedEvent(_gid('e1')));

          expect(result.isOk, isTrue);
          expect(h.google.deleted.single.id, _gid('e1'));
          expect((await h.cached({'cal-1'})).map((e) => e.id), [_gid('e2')]);
        });

        test('delete failure keeps the cached event', () async {
          h.serve({
            'cal-1': [
              _full([timedEvent(_gid('e1'))]),
            ],
          });
          await h.refresh({'cal-1'});
          h.google.onDelete = (_) => const Err(AppFailure.offline());

          final result = await h.repo.deleteEvent(timedEvent(_gid('e1')));

          expect(result.errorOrNull, isA<OfflineFailure>());
          expect(await h.cached({'cal-1'}), hasLength(1));
        });

        test('delete of a read-only event is forbidden', () async {
          final result = await h.repo.deleteEvent(
            timedEvent(_gid('e1'), isWritable: false),
          );
          expect(result.errorOrNull, isA<ForbiddenFailure>());
          expect(h.google.deleted, isEmpty);
        });

        test('a provider that throws on write is mapped', () async {
          h.google.onDelete = (_) => throw StateError('boom');
          final result = await h.repo.deleteEvent(timedEvent(_gid('e1')));
          expect(result.errorOrNull, isA<UnknownFailure>());
        });
      });

      group('travel mode override', () {
        test('is local, survives a refresh and an update', () async {
          h.serve({
            'cal-1': [
              _full([timedEvent(_gid('e1'))]),
              _delta(upserts: [timedEvent(_gid('e1'), title: 'Moved')]),
            ],
          });
          await h.refresh({'cal-1'});

          await h.repo.setTravelModeOverride(_gid('e1'), TravelMode.transit);
          expect(
            (await h.cached({'cal-1'})).single.travelModeOverride,
            TravelMode.transit,
          );

          await h.refresh({'cal-1'}, now: _afternoon);
          var event = (await h.cached({'cal-1'})).single;
          expect(event.title, 'Moved');
          expect(event.travelModeOverride, TravelMode.transit);

          await h.repo.updateEvent(timedEvent(_gid('e1'), title: 'Again'));
          event = (await h.cached({'cal-1'})).single;
          expect(event.title, 'Again');
          expect(event.travelModeOverride, TravelMode.transit);
          expect(h.google.updated.single.travelModeOverride, isNull);
        });

        test('null clears it', () async {
          h.serve({
            'cal-1': [
              _full([timedEvent(_gid('e1'))]),
            ],
          });
          await h.refresh({'cal-1'});
          await h.repo.setTravelModeOverride(_gid('e1'), TravelMode.cycling);
          await h.repo.setTravelModeOverride(_gid('e1'), null);
          expect((await h.cached({'cal-1'})).single.travelModeOverride, isNull);
        });

        test('an unknown event id is ignored', () async {
          await h.repo.setTravelModeOverride('nope', TravelMode.walking);
        });
      });

      group('watchEvents', () {
        test('emits the cache now and after each change', () async {
          final emissions = <List<String>>[];
          final sub = h.repo
              .watchEvents(_google, {'cal-1'})
              .listen(
                (events) => emissions.add([for (final e in events) e.id]),
              );
          addTearDown(sub.cancel);
          await pumpEventQueue();
          expect(emissions.last, isEmpty);

          h.serve({
            'cal-1': [
              _full([timedEvent(_gid('e1'))]),
            ],
          });
          await h.refresh({'cal-1'});
          await pumpEventQueue();
          expect(emissions.last, [_gid('e1')]);

          await h.repo.setTravelModeOverride(_gid('e1'), TravelMode.walking);
          await pumpEventQueue();

          h.google.onCreate = (e) => Ok(e.copyWith(id: _gid('e2')));
          await h.repo.createEvent(_google, timedEvent('draft', hour: 16));
          await pumpEventQueue();
          expect(emissions.last, [_gid('e1'), _gid('e2')]);

          await h.repo.deleteEvent(timedEvent(_gid('e1')));
          await pumpEventQueue();
          expect(emissions.last, [_gid('e2')]);
        });

        test('only the requested calendars and source', () async {
          h.serve({
            'cal-1': [
              _full([timedEvent(_gid('e1'))]),
            ],
            'cal-2': [
              _full([timedEvent(_gid('e2', 'cal-2'), calendarId: 'cal-2')]),
            ],
          });
          await h.refresh({'cal-1', 'cal-2'});

          final events = await h.repo.watchEvents(_google, {'cal-2'}).first;
          expect(events.map((e) => e.id), [_gid('e2', 'cal-2')]);
          expect(await h.repo.watchEvents(_ms, {'cal-1'}).first, isEmpty);
          expect(await h.repo.watchEvents(_google, {}).first, isEmpty);
        });
      });

      group('lastSuccess', () {
        test('null before any sync, then the latest sync', () async {
          expect(await h.repo.lastSuccess(_google), isNull);
          h.serve({
            'cal-1': [_full([])],
          });
          await h.refresh({'cal-1'});
          expect(await h.repo.lastSuccess(_google), isNotNull);
          expect(await h.repo.lastSuccess(_ms), isNull);
        });
      });
    });
  }

  group('a broken cache', () {
    late FakeCalendarCache cache;
    late _Harness h;

    setUp(() {
      cache = FakeCalendarCache();
      h = _Harness(cache);
    });

    test('refresh reports a storage failure per calendar', () async {
      cache.failure = const AppFailure.storage();
      final outcome = await h.refresh({'a', 'b'});
      expect(outcome.failures.keys.toSet(), {'a', 'b'});
      expect(outcome.failures.values.every((f) => f is StorageFailure), isTrue);
      expect(outcome.lastSuccessAt, isNull);
    });

    test('a write that reached the provider still succeeds', () async {
      cache.failure = const AppFailure.storage();
      final result = await h.repo.createEvent(_google, timedEvent('draft'));
      expect(result.isOk, isTrue);
    });

    test('setTravelModeOverride does not throw', () async {
      cache.failure = const AppFailure.storage();
      await h.repo.setTravelModeOverride('x', TravelMode.walking);
    });

    test('the watch stream survives an error', () async {
      cache.failure = const AppFailure.storage();
      final events = <List<CalendarEvent>>[];
      final sub = h.repo.watchEvents(_google, {'a'}).listen(events.add);
      addTearDown(sub.cancel);
      await pumpEventQueue();
      expect(events, isEmpty);
    });
  });
}
