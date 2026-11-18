// The Events notifier over the calendar sync repository: the merge of the
// cached calendar events with the local group events, resubscribing, when a
// refresh runs, and the asynchronous mutations.
//
// The repository is the in-memory fake with its real asynchronous streams
// (not the synchronous one the legacy rule tests use), so these tests see the
// timing the app sees.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';
import '../../support/override_utils.dart';

/// The fake repository with a record of the watch and refresh calls, and a
/// gate and failures to script refreshes.
class _ScriptedRepository extends FakeCalendarSyncRepository {
  _ScriptedRepository({super.events});

  final List<({CalendarSource source, Set<String> ids})> watches = [];
  final List<({CalendarSource source, Set<String> ids})> started = [];

  /// Refreshes running right now, and the most there ever were at once.
  int inFlight = 0;
  int maxInFlight = 0;

  /// When set, every refresh waits for it after doing its work.
  Completer<void>? gate;

  /// When set, a refresh throws it.
  Object? throwOnRefresh;

  @override
  Stream<List<CalendarEvent>> watchEvents(
    CalendarSource source,
    Set<String> calendarIds,
  ) {
    watches.add((source: source, ids: Set.of(calendarIds)));
    return super.watchEvents(source, calendarIds);
  }

  @override
  Future<SyncOutcome> refresh(
    CalendarSource source,
    Set<String> calendarIds, {
    required DateTime nowUtc,
  }) async {
    started.add((source: source, ids: Set.of(calendarIds)));
    inFlight++;
    maxInFlight = math.max(maxInFlight, inFlight);
    try {
      final error = throwOnRefresh;
      if (error != null) throw error;
      final outcome = await super.refresh(source, calendarIds, nowUtc: nowUtc);
      final pending = gate;
      if (pending != null) await pending.future;
      return outcome;
    } finally {
      inFlight--;
    }
  }
}

CalendarEvent _event(
  String id, {
  String calendarId = 'google_primary',
  String calendarName = 'Primary',
  int hour = 10,
  bool isWritable = true,
  String? groupName,
  TravelMode? travelModeOverride,
}) => fixtureEvent(
  id: id,
  startsAt: fixtureDay(0, hour),
  endsAt: fixtureDay(0, hour + 1),
  calendarId: calendarId,
  calendarName: calendarName,
  isWritable: isWritable,
  groupName: groupName,
  travelModeOverride: travelModeOverride,
);

class _MutableClock implements Clock {
  _MutableClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;
}

class _Harness {
  _Harness({
    Iterable<CalendarEvent> calendarEvents = const [],
    Iterable<CalendarEvent> groupEvents = const [],
    CalendarConnection connection = CalendarConnection.connected,
    AppSettings? settings,
  }) {
    clock = _MutableClock(eventsFixtureNow);
    repository = _ScriptedRepository(events: calendarEvents);
    calendar = fxCalendar(
      events: groupEvents,
      repository: repository,
      accounts: {
        ...fxConnectedAccounts(),
        CalendarSource.google: fxStatus(CalendarSource.google, connection),
      },
    );
    container = ProviderContainer(
      overrides: dedupeOverrides([
        ...fxSettingsOverrides(settings: settings ?? fxDemoSettings()),
        clockProvider.overrideWithValue(clock),
        ...calendar.overrides,
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
    container.listen(eventsProvider, (_, _) => notifications++);
  }

  late final _MutableClock clock;
  late final _ScriptedRepository repository;
  late final FxCalendar calendar;
  late final ProviderContainer container;
  int notifications = 0;

  Events get events => container.read(eventsProvider.notifier);
  List<String> get ids => [
    for (final e in container.read(eventsProvider)) e.id,
  ];
  SettingsNotifier get settings =>
      container.read(settingsNotifierProvider.notifier);

  /// Lets streams, microtasks and the refresh started at build finish.
  Future<void> settle() async {
    for (var i = 0; i < 6; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }
}

void main() {
  group('Events state (stream merge)', () {
    test('is the chosen calendars cached events plus the local group events, '
        'by calendar and not by source', () async {
      final h = _Harness(
        calendarEvents: [
          _event('primary', hour: 9),
          _event('family', calendarId: 'google_family', hour: 10),
          _event('holidays', calendarId: 'google_holidays', hour: 11),
          _event('outlook', calendarId: 'ms_calendar', hour: 12),
        ],
        groupEvents: [
          _event('care', calendarId: 'group_family_care', groupName: 'Care'),
        ],
      );
      expect(h.ids, ['care']); // the stream has not delivered yet
      await h.settle();
      expect(h.ids, unorderedEquals(['primary', 'family', 'care']));
    });

    test('republishes when the repository changes', () async {
      final h = _Harness(calendarEvents: [_event('primary')]);
      await h.settle();
      final before = h.notifications;

      await h.repository.createEvent(
        CalendarSource.google,
        _event('new-one', hour: 14),
      );
      await h.settle();

      expect(h.ids, hasLength(2));
      expect(h.notifications, greaterThan(before));
    });

    test(
      'a local group event wins over a calendar event with the same id',
      () async {
        final h = _Harness(
          calendarEvents: [_event('same', hour: 9)],
          groupEvents: [
            _event(
              'same',
              hour: 15,
              calendarId: 'group_family_care',
              groupName: 'Care',
            ),
          ],
        );
        await h.settle();
        final matches = h.container
            .read(eventsProvider)
            .where((e) => e.id == 'same')
            .toList();
        expect(matches, hasLength(1));
        expect(matches.single.groupName, 'Care');
      },
    );

    test('is unmodifiable and a new instance on every publish', () async {
      final h = _Harness(calendarEvents: [_event('primary')]);
      await h.settle();
      final first = h.container.read(eventsProvider);
      expect(() => first.add(_event('x')), throwsUnsupportedError);

      await h.events.setTravelModeOverride('primary', TravelMode.walking);
      await h.settle();
      expect(identical(h.container.read(eventsProvider), first), isFalse);
    });

    test(
      'setEvents replaces only the local list, not calendar events',
      () async {
        final h = _Harness(
          calendarEvents: [_event('primary')],
          groupEvents: [_event('old-group', groupName: 'Care')],
        );
        await h.settle();

        h.events.setEvents([_event('new-group', groupName: 'Care')]);

        expect(h.ids, unorderedEquals(['primary', 'new-group']));
      },
    );
  });

  group('Events subscription', () {
    test(
      'subscribes to the active source with the primary and extra ids',
      () async {
        final h = _Harness();
        await h.settle();
        expect(h.repository.watches.last.source, CalendarSource.google);
        expect(h.repository.watches.last.ids, {
          'google_primary',
          'google_family',
        });
      },
    );

    test('resubscribes with the new ids when the extra calendars change, '
        'showing the added calendar', () async {
      final h = _Harness(
        calendarEvents: [
          _event('primary'),
          _event('holidays', calendarId: 'google_holidays', isWritable: false),
        ],
      );
      await h.settle();
      expect(h.ids, ['primary']);

      h.settings.toggleExtraCalendar('google_holidays', enabled: true);
      await h.settle();

      expect(h.repository.watches.last.ids, contains('google_holidays'));
      expect(h.ids, unorderedEquals(['primary', 'holidays']));

      h.settings.toggleExtraCalendar('google_holidays', enabled: false);
      await h.settle();
      expect(h.ids, ['primary']);
    });

    test('resubscribes to the new source and drops the old events when the '
        'source changes', () async {
      final h = _Harness(
        calendarEvents: [
          _event('google-one'),
          _event('outlook-one', calendarId: 'ms_calendar'),
        ],
      );
      await h.settle();
      expect(h.ids, ['google-one']);

      h.settings.setActiveSource(CalendarSource.microsoft);
      // The old source's events are gone at once, before the new stream.
      expect(h.ids, isEmpty);
      await h.settle();

      expect(h.repository.watches.last.source, CalendarSource.microsoft);
      expect(h.ids, ['outlook-one']);
    });

    test(
      'a settings change that keeps the calendars does not resubscribe',
      () async {
        final h = _Harness(calendarEvents: [_event('primary')]);
        await h.settle();
        final watches = h.repository.watches.length;
        final refreshes = h.repository.started.length;

        h.settings.setUse24HourTime(true);
        await h.settle();

        expect(h.repository.watches, hasLength(watches));
        expect(h.repository.started, hasLength(refreshes));
      },
    );

    test('with no calendar chosen it subscribes to nothing and refresh '
        'returns null', () async {
      final h = _Harness(settings: fxFreshSettings());
      await h.settle();
      expect(h.repository.watches, isEmpty);
      expect(await h.events.refresh(), isNull);
      expect(h.repository.started, isEmpty);
    });

    test('stops listening to the repository when disposed', () async {
      final h = _Harness(calendarEvents: [_event('primary')]);
      await h.settle();
      final notifications = h.notifications;

      h.container.dispose();
      await h.repository.createEvent(CalendarSource.google, _event('late'));
      await h.settle();

      expect(h.notifications, notifications);
    });
  });

  group('Events refresh triggers', () {
    test('refreshes once when built for a connected source', () async {
      final h = _Harness();
      await h.settle();
      expect(h.repository.started, hasLength(1));
      expect(h.repository.started.single.source, CalendarSource.google);
      expect(h.repository.started.single.ids, {
        'google_primary',
        'google_family',
      });
    });

    for (final connection in [
      CalendarConnection.signedOut,
      CalendarConnection.connecting,
      CalendarConnection.needsReauth,
      CalendarConnection.denied,
      CalendarConnection.notConfigured,
      CalendarConnection.unavailable,
    ]) {
      test('does not refresh while the source is ${connection.name}, and '
          'refresh returns null', () async {
        final h = _Harness(connection: connection);
        await h.settle();
        expect(await h.events.refresh(), isNull);
        expect(h.repository.started, isEmpty);
        expect(h.events.lastOutcome, isNull);
      });
    }

    test('refreshes when the active source connects', () async {
      final h = _Harness(connection: CalendarConnection.signedOut);
      await h.settle();
      expect(h.repository.started, isEmpty);

      h.calendar.accounts.setConnection(
        CalendarSource.google,
        CalendarConnection.connected,
      );
      await h.settle();

      expect(h.repository.started, hasLength(1));
    });

    test('does not refresh when another source connects', () async {
      final h = _Harness(connection: CalendarConnection.signedOut);
      await h.settle();

      h.calendar.accounts.setConnection(
        CalendarSource.microsoft,
        CalendarConnection.needsReauth,
      );
      h.calendar.accounts.setConnection(
        CalendarSource.microsoft,
        CalendarConnection.connected,
      );
      await h.settle();

      expect(h.repository.started, isEmpty);
    });

    test('refreshes the new calendars when the choice changes', () async {
      final h = _Harness();
      await h.settle();

      h.settings.toggleExtraCalendar('google_holidays', enabled: true);
      await h.settle();

      expect(h.repository.started, hasLength(2));
      expect(h.repository.started.last.ids, contains('google_holidays'));
    });

    test('refreshes the new source when the source changes', () async {
      final h = _Harness();
      await h.settle();

      h.settings.setActiveSource(CalendarSource.microsoft);
      await h.settle();

      expect(h.repository.started.last.source, CalendarSource.microsoft);
      expect(h.repository.started.last.ids, {'ms_calendar', 'ms_projects'});
    });

    test('refreshes when "now" moves (resume, local midnight)', () async {
      final h = _Harness();
      await h.settle();
      expect(h.repository.started, hasLength(1));

      h.clock.current = fixtureDay(1, 0, 0, 1);
      h.container.read(currentNowProvider.notifier).refresh();
      await h.settle();

      expect(h.repository.started, hasLength(2));
      expect(h.events.now, fixtureDay(1, 0, 0, 1));
    });

    test(
      'refreshes after a successful write, not after a failed one',
      () async {
        final h = _Harness(calendarEvents: [_event('primary')]);
        await h.settle();
        final base = h.repository.started.length;

        h.repository.writeFailure = const AppFailure.offline();
        expect((await h.events.addEvent(_event('x'))).isErr, isTrue);
        await h.settle();
        expect(h.repository.started, hasLength(base));

        h.repository.writeFailure = null;
        expect((await h.events.addEvent(_event('x'))).isOk, isTrue);
        await h.settle();
        expect(h.repository.started, hasLength(base + 1));

        expect((await h.events.deleteEvent('primary')).isOk, isTrue);
        await h.settle();
        expect(h.repository.started, hasLength(base + 2));
      },
    );

    test('refresh passes the clock now in UTC', () async {
      final h = _Harness();
      await h.settle();
      expect(
        await h.repository.lastSuccess(CalendarSource.google),
        eventsFixtureNow.toUtc(),
      );
    });
  });

  group('Events refresh single flight', () {
    test(
      'a call while one runs joins it: one repository call, one result',
      () async {
        final h = _Harness();
        h.repository.gate = Completer<void>();
        await h.settle();
        expect(h.repository.started, hasLength(1)); // the one from build

        final a = h.events.refresh();
        final b = h.events.refresh();
        expect(identical(a, b), isTrue);

        h.repository.gate!.complete();
        final outcomes = await Future.wait([a, b]);

        expect(outcomes.first, isNotNull);
        expect(outcomes.first, same(outcomes.last));
        expect(h.repository.started, hasLength(1));
        expect(h.repository.maxInFlight, 1);
      },
    );

    test('a choice change while one runs is followed by one more run, never '
        'two at once', () async {
      final h = _Harness();
      h.repository.gate = Completer<void>();
      await h.settle();
      expect(h.repository.started, hasLength(1));

      h.settings.toggleExtraCalendar('google_holidays', enabled: true);
      await h.settle();
      // Still the first run: the second waits for it.
      expect(h.repository.started, hasLength(1));

      h.repository.gate!.complete();
      await h.settle();

      expect(h.repository.started, hasLength(2));
      expect(h.repository.started.last.ids, contains('google_holidays'));
      expect(h.repository.maxInFlight, 1);
    });

    test('a new refresh can start once the last one finished', () async {
      final h = _Harness();
      await h.settle();
      await h.events.refresh();
      await h.events.refresh();
      expect(h.repository.started, hasLength(3));
    });
  });

  group('Events lastOutcome and lastSuccessAt', () {
    test(
      'are null before a refresh finished and set after a successful one',
      () async {
        final h = _Harness();
        expect(h.events.lastOutcome, isNull);
        expect(h.events.lastSuccessAt, isNull);
        await h.settle();

        final outcome = h.events.lastOutcome!;
        expect(outcome.failures, isEmpty);
        expect(outcome.anySucceeded, isTrue);
        expect(h.events.lastSuccessAt, outcome.lastSuccessAt);
        expect(h.events.lastSuccessAt!.isUtc, isTrue);
      },
    );

    test(
      'a failed refresh keeps the failures and the previous success time',
      () async {
        final h = _Harness();
        await h.settle();
        final success = h.events.lastSuccessAt;
        expect(success, isNotNull);

        h.repository.refreshFailure = const AppFailure.offline();
        final outcome = await h.events.refresh();

        expect(outcome!.failures.values, everyElement(isA<OfflineFailure>()));
        expect(h.events.lastOutcome, same(outcome));
        expect(h.events.lastSuccessAt, success);
      },
    );

    test(
      'refresh publishes the state so listeners see the new outcome',
      () async {
        final h = _Harness();
        await h.settle();
        final before = h.notifications;
        h.repository.refreshFailure = const AppFailure.timeout();

        await h.events.refresh();

        expect(h.notifications, greaterThan(before));
      },
    );

    test('are cleared when the source or the choice changes', () async {
      final h = _Harness();
      await h.settle();
      expect(h.events.lastOutcome, isNotNull);

      h.repository.gate = Completer<void>();
      h.settings.setActiveSource(CalendarSource.microsoft);

      expect(h.events.lastOutcome, isNull);
      expect(h.events.lastSuccessAt, isNull);
      h.repository.gate!.complete();
    });

    test(
      'a refresh that throws returns null and keeps the last outcome',
      () async {
        final h = _Harness();
        await h.settle();
        final outcome = h.events.lastOutcome;

        h.repository.throwOnRefresh = StateError('boom');
        expect(await h.events.refresh(), isNull);
        expect(h.events.lastOutcome, same(outcome));
      },
    );
  });

  group('Events.addEvent', () {
    test('a calendar event is created at the active source with the id the '
        'provider assigns', () async {
      final h = _Harness();
      await h.settle();
      final draft = _event('temp-id', hour: 13);

      final result = await h.events.addEvent(draft);

      final saved = (result as Ok<CalendarEvent, AppFailure>).value;
      expect(saved.id, isNot('temp-id'));
      expect(saved.id, startsWith('demo-google-'));
      expect(h.repository.events.map((e) => e.id), [saved.id]);
      await h.settle();
      expect(h.ids, [saved.id]);
    });

    test(
      'a group event stays local: kept id, nothing sent to the provider',
      () async {
        final h = _Harness();
        await h.settle();
        final group = _event(
          'group-1',
          calendarId: 'group_family_care',
          groupName: 'Care',
        );

        final result = await h.events.addEvent(group);

        expect(result, Ok<CalendarEvent, AppFailure>(group));
        expect(h.ids, ['group-1']);
        expect(h.repository.events, isEmpty);
      },
    );

    test('a provider failure is returned and changes nothing', () async {
      final h = _Harness();
      await h.settle();
      h.repository.writeFailure = const AppFailure.offline();
      final before = h.notifications;

      final result = await h.events.addEvent(_event('x'));

      expect(
        (result as Err<CalendarEvent, AppFailure>).error,
        isA<OfflineFailure>(),
      );
      expect(h.ids, isEmpty);
      expect(h.notifications, before);
    });

    test('a read-only event is refused as forbidden', () async {
      final h = _Harness();
      await h.settle();
      final result = await h.events.addEvent(_event('ro', isWritable: false));
      expect(
        (result as Err<CalendarEvent, AppFailure>).error,
        isA<ForbiddenFailure>(),
      );
    });
  });

  group('Events.updateEvent', () {
    test('a calendar event is updated at the provider', () async {
      final h = _Harness(calendarEvents: [_event('primary')]);
      await h.settle();

      final result = await h.events.updateEvent(
        h.container.read(eventsProvider).single.copyWith(title: 'Renamed'),
      );
      await h.settle();

      expect(result.isOk, isTrue);
      expect(h.repository.events.single.title, 'Renamed');
      expect(h.container.read(eventsProvider).single.title, 'Renamed');
    });

    test('a group event is updated in the local list', () async {
      final h = _Harness(
        groupEvents: [
          _event('g', groupName: 'Care', calendarId: 'group_family_care'),
        ],
      );
      await h.settle();

      final result = await h.events.updateEvent(
        h.container.read(eventsProvider).single.copyWith(title: 'Renamed'),
      );

      expect(result.isOk, isTrue);
      expect(h.container.read(eventsProvider).single.title, 'Renamed');
      expect(h.repository.events, isEmpty);
    });

    test('an unknown group event is notFound and changes nothing', () async {
      final h = _Harness();
      await h.settle();
      final before = h.notifications;

      final result = await h.events.updateEvent(
        _event('nope', groupName: 'Care', calendarId: 'group_family_care'),
      );

      expect(
        (result as Err<CalendarEvent, AppFailure>).error,
        isA<NotFoundFailure>(),
      );
      expect(h.notifications, before);
    });

    test('a read-only calendar event is forbidden', () async {
      final h = _Harness(calendarEvents: [_event('ro', isWritable: false)]);
      await h.settle();
      final result = await h.events.updateEvent(
        h.container.read(eventsProvider).single.copyWith(title: 'x'),
      );
      expect(
        (result as Err<CalendarEvent, AppFailure>).error,
        isA<ForbiddenFailure>(),
      );
      expect(h.repository.events.single.title, 'ro');
    });

    test(
      'moving an event to another calendar is rejected as badRequest',
      () async {
        final h = _Harness(calendarEvents: [_event('primary')]);
        await h.settle();
        final result = await h.events.updateEvent(
          h.container
              .read(eventsProvider)
              .single
              .copyWith(calendarId: 'google_family', calendarName: 'Family'),
        );
        expect(
          (result as Err<CalendarEvent, AppFailure>).error,
          isA<BadRequestFailure>(),
        );
        expect(h.repository.events.single.calendarId, 'google_primary');
      },
    );
  });

  group('Events.deleteEvent', () {
    test('an unknown id is notFound', () async {
      final h = _Harness(calendarEvents: [_event('primary')]);
      await h.settle();
      final result = await h.events.deleteEvent('nope');
      expect((result as Err<void, AppFailure>).error, isA<NotFoundFailure>());
      expect(h.repository.events, hasLength(1));
    });

    test('a read-only event is forbidden and kept', () async {
      final h = _Harness(calendarEvents: [_event('ro', isWritable: false)]);
      await h.settle();
      final result = await h.events.deleteEvent('ro');
      expect((result as Err<void, AppFailure>).error, isA<ForbiddenFailure>());
      expect(h.repository.events, hasLength(1));
    });

    test(
      'a calendar event is deleted at the provider and leaves the list',
      () async {
        final h = _Harness(calendarEvents: [_event('primary')]);
        await h.settle();
        final result = await h.events.deleteEvent('primary');
        await h.settle();
        expect(result.isOk, isTrue);
        expect(h.repository.events, isEmpty);
        expect(h.ids, isEmpty);
      },
    );

    test(
      'a group event is deleted locally without touching the provider',
      () async {
        final h = _Harness(
          calendarEvents: [_event('primary')],
          groupEvents: [
            _event('g', groupName: 'Care', calendarId: 'group_family_care'),
          ],
        );
        await h.settle();
        final result = await h.events.deleteEvent('g');
        expect(result.isOk, isTrue);
        expect(h.ids, ['primary']);
        expect(h.repository.events.map((e) => e.id), ['primary']);
      },
    );

    test('a provider failure is returned and the event stays', () async {
      final h = _Harness(calendarEvents: [_event('primary')]);
      await h.settle();
      h.repository.writeFailure = const AppFailure.server();
      final result = await h.events.deleteEvent('primary');
      expect((result as Err<void, AppFailure>).error, isA<ServerFailure>());
      expect(h.ids, ['primary']);
    });
  });

  group('Events.setTravelModeOverride', () {
    test(
      'for a calendar event it goes to the repository, not the local list',
      () async {
        final h = _Harness(calendarEvents: [_event('primary')]);
        await h.settle();

        await h.events.setTravelModeOverride('primary', TravelMode.cycling);
        await h.settle();

        expect(
          h.repository.events.single.travelModeOverride,
          TravelMode.cycling,
        );
        expect(
          h.container.read(eventsProvider).single.travelModeOverride,
          TravelMode.cycling,
        );
      },
    );

    test('for a group event it stays in the local list', () async {
      final h = _Harness(
        calendarEvents: [_event('primary')],
        groupEvents: [
          _event('g', groupName: 'Care', calendarId: 'group_family_care'),
        ],
      );
      await h.settle();

      await h.events.setTravelModeOverride('g', TravelMode.walking);

      final group = h.container
          .read(eventsProvider)
          .firstWhere((e) => e.id == 'g');
      expect(group.travelModeOverride, TravelMode.walking);
      expect(h.repository.events.single.travelModeOverride, isNull);
    });

    test('null clears an override', () async {
      final h = _Harness(
        calendarEvents: [
          _event('primary', travelModeOverride: TravelMode.transit),
        ],
      );
      await h.settle();
      await h.events.setTravelModeOverride('primary', null);
      await h.settle();
      expect(
        h.container.read(eventsProvider).single.travelModeOverride,
        isNull,
      );
    });

    test('an unknown id does nothing', () async {
      final h = _Harness(calendarEvents: [_event('primary')]);
      await h.settle();
      final before = h.notifications;

      await h.events.setTravelModeOverride('nope', TravelMode.walking);
      await h.settle();

      expect(h.notifications, before);
      expect(h.repository.events.single.travelModeOverride, isNull);
    });
  });
}
