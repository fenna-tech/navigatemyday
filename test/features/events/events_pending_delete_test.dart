// The pending delete inside `Events` (V-EV-19, V-EV-20): the hidden event is
// absent from every reader of `eventsProvider` (the list groups, Home, the
// reminder plan), Undo restores all of it, a commit that fails restores it,
// and the state alone decides what a killed app keeps.
//
// Unit tests on the notifier with fake repositories; the toast and the focus
// are in event_delete_flow_test.dart.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/reminder_coordinator.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/fakes/fake_notification_scheduler.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';
import 'package:navigatemyday/data/notifications/reminder_payload.dart';
import 'package:navigatemyday/data/reminders/reminder_copy.dart';
import 'package:navigatemyday/data/reminders/reminder_planner.dart';
import 'package:navigatemyday/data/reminders/reminder_sync.dart';
import 'package:navigatemyday/data/reminders/reminder_sync_provider.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/home_fixtures.dart';

/// Two calendar events today with addresses (so Home and the reminders see
/// them) and one local group event.
final CalendarEvent _a = pendingDeleteFixtureEvent(
  id: 'pd-a',
  title: 'Dentist Appointment',
  hour: 10,
);
final CalendarEvent _b = pendingDeleteFixtureEvent(
  id: 'pd-b',
  title: 'Pharmacy Pickup',
  hour: 13,
);
final CalendarEvent _group = fixtureEvent(
  id: 'pd-group',
  title: 'Care Team Check-in',
  location: 'Oak Clinic',
  startsAt: fixtureDay(0, 15),
  endsAt: fixtureDay(0, 16),
  calendarId: 'group_family_care',
  calendarName: 'Family Care',
  groupName: 'Family Care',
);

/// Remembers the events of the last sync (the reminder plan input); schedules
/// nothing.
class _RecordingSync extends ReminderSync {
  _RecordingSync()
    : super(
        scheduler: FakeNotificationScheduler(),
        eta: const FixedEtaEstimator(),
        clock: MutableClock(eventsFixtureNow),
      );

  List<CalendarEvent> lastEvents = const [];

  @override
  Future<void> sync({
    required List<CalendarEvent> events,
    required AppSettings settings,
    required ReminderCopy copy,
    bool authoritative = true,
  }) async {
    lastEvents = events;
  }
}

/// A provider with its own server copy, apart from the cache: a refresh
/// reads the server when it starts and writes that snapshot into the cache
/// when it ends, as a real fetch does. Set [holdNextRefresh] to keep the next
/// refresh between the two.
class _ServerSnapshotRepository extends FakeCalendarSyncRepository {
  _ServerSnapshotRepository({required List<CalendarEvent> events})
    : _server = {for (final e in events) e.id: e},
      super(events: events);

  final Map<String, CalendarEvent> _server;

  /// The next refresh waits for it after reading its snapshot.
  Completer<void>? holdNextRefresh;

  /// Refreshes that read the server, in order.
  int fetches = 0;

  @override
  Future<Result<void, AppFailure>> deleteEvent(CalendarEvent event) async {
    final result = await super.deleteEvent(event);
    if (result.isOk) _server.remove(event.id);
    return result;
  }

  @override
  Future<SyncOutcome> refresh(
    CalendarSource source,
    Set<String> calendarIds, {
    required DateTime nowUtc,
  }) async {
    fetches++;
    final snapshot = {
      for (final e in _server.values)
        if (calendarIds.contains(e.calendarId)) e.id: e,
    };
    final hold = holdNextRefresh;
    holdNextRefresh = null;
    if (hold != null) await hold.future;
    for (final cached in events) {
      if (calendarIds.contains(cached.calendarId) &&
          !snapshot.containsKey(cached.id)) {
        await super.deleteEvent(cached);
      }
    }
    final cachedIds = {for (final e in events) e.id};
    for (final event in snapshot.values) {
      if (!cachedIds.contains(event.id)) await super.updateEvent(event);
    }
    return super.refresh(source, calendarIds, nowUtc: nowUtc);
  }
}

class _Case {
  _Case({
    List<CalendarEvent> events = const [],
    ScriptedCalendarSyncRepository? repository,
  }) : repo =
           repository ??
           ScriptedCalendarSyncRepository(
             events: events.where((e) => e.groupName == null),
           ) {
    h = HomeHarness(
      events: events,
      overrides: [calendarSyncRepositoryProvider.overrideWithValue(repo)],
    );
  }

  final ScriptedCalendarSyncRepository repo;
  late final HomeHarness h;

  Events get events => h.events;

  List<String> get stateIds => [
    for (final e in h.container.read(eventsProvider)) e.id,
  ];

  List<String> get listIds => [
    for (final g in events.groupedEvents)
      for (final e in g.events) e.id,
  ];

  /// Lets the cache stream and the first refresh finish.
  Future<void> settle() async {
    await pumpEventQueue();
    await pumpEventQueue();
  }
}

Future<_Case> _ready({List<CalendarEvent>? events}) async {
  final c = _Case(events: events ?? [_a, _b]);
  await c.settle();
  return c;
}

void main() {
  group('V-EV-19 hiding', () {
    test('beginPendingDelete removes the event from the published state and '
        'groupedEvents at once, and publishes it', () async {
      final c = await _ready();
      expect(c.stateIds, containsAll(['pd-a', 'pd-b']));
      var publishes = 0;
      c.h.container.listen(eventsProvider, (_, _) => publishes++);

      final result = c.events.beginPendingDelete('pd-a');

      expect(result.isOk, isTrue);
      expect(c.events.pendingDeleteId, 'pd-a');
      expect(c.stateIds, ['pd-b']);
      expect(c.listIds, ['pd-b']);
      expect(c.events.events.map((e) => e.id), ['pd-b']);
      expect(publishes, 1);
      expect(c.repo.deleteCalls, isEmpty, reason: 'nothing is sent yet');
    });

    test(
      'beginPendingDelete removes the event from homeStopsProvider',
      () async {
        final c = await _ready();
        expect(c.h.ids, containsAll(['pd-a', 'pd-b']));

        c.events.beginPendingDelete('pd-a');

        expect(c.h.ids, isNot(contains('pd-a')));
        expect(c.h.ids, contains('pd-b'));

        c.events.undoPendingDelete('pd-a');
        expect(c.h.ids, containsAll(['pd-a', 'pd-b']));
      },
    );

    test('an unknown id answers notFound and a read-only event forbidden, '
        'and nothing becomes pending', () async {
      final readOnly = fixtureEvent(
        id: 'pd-ro',
        title: 'Holiday',
        location: 'Town Hall',
        startsAt: fixtureDay(0, 12),
        endsAt: fixtureDay(0, 13),
        isWritable: false,
      );
      final c = await _ready(events: [_a, readOnly]);

      final unknown = c.events.beginPendingDelete('nope');
      final locked = c.events.beginPendingDelete('pd-ro');

      expect((unknown as Err<void, AppFailure>).error, isA<NotFoundFailure>());
      expect((locked as Err<void, AppFailure>).error, isA<ForbiddenFailure>());
      expect(c.events.pendingDeleteId, isNull);
      expect(c.stateIds, containsAll(['pd-a', 'pd-ro']));
    });

    test('a second begin while one is pending asserts in debug builds '
        '(callers commit first)', () async {
      final c = await _ready();
      c.events.beginPendingDelete('pd-a');
      expect(
        () => c.events.beginPendingDelete('pd-b'),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('V-EV-20 reminders', () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    /// The reminder plan for what the coordinator last handed to the sync:
    /// the event ids with a planned reminder (fixed ETA of 18 minutes).
    Set<String> plannedIds(_RecordingSync sync, HomeHarness h) => {
      for (final r in planReminders(
        events: sync.lastEvents,
        etaMinutesByEventId: {for (final e in sync.lastEvents) e.id: 18},
        leadMinutes: 10,
        nowUtc: h.clock.now().toUtc(),
        copy: AppLocalizationsReminderCopy(l10n),
      ))
        decodeReminderPayload(r.payload)!.eventId,
    };

    testWidgets('the reminder sync that follows a begin gets no hidden event, '
        'so its plan drops the reminder, and Undo plans it again', (
      tester,
    ) async {
      final sync = _RecordingSync();
      // Fake time: the stream and the first refresh settle through pumps.
      final repo = ScriptedCalendarSyncRepository(events: [_a, _b]);
      final h = HomeHarness(
        events: [_a, _b],
        overrides: [
          calendarSyncRepositoryProvider.overrideWithValue(repo),
          reminderSyncProvider.overrideWithValue(sync),
        ],
      );
      await tester.pump();
      await tester.pump();
      final coordinator = h.container.read(reminderCoordinatorProvider)
        ..start(l10n);
      addTearDown(coordinator.stop);
      await tester.pump(const Duration(seconds: 2));
      expect(plannedIds(sync, h), {'pd-a', 'pd-b'});

      h.events.beginPendingDelete('pd-a');
      await tester.pump(
        kReminderSyncDebounce + const Duration(milliseconds: 100),
      );
      expect(sync.lastEvents.map((e) => e.id), ['pd-b']);
      expect(plannedIds(sync, h), {'pd-b'}, reason: 'a is not in the plan');

      h.events.undoPendingDelete('pd-a');
      await tester.pump(
        kReminderSyncDebounce + const Duration(milliseconds: 100),
      );
      expect(plannedIds(sync, h), {'pd-a', 'pd-b'});
    });
  });

  group('V-EV-20 Undo', () {
    test(
      'restores the event with every field, and the list shows it again',
      () async {
        final c = await _ready();
        final before = c.h.container
            .read(eventsProvider)
            .firstWhere((e) => e.id == 'pd-a');
        c.events.beginPendingDelete('pd-a');
        expect(c.events.pendingDeleteEvent, before, reason: 'all fields kept');

        expect(c.events.undoPendingDelete('pd-a'), isTrue);

        expect(c.events.pendingDeleteId, isNull);
        expect(c.events.pendingDeleteEvent, isNull);
        final restored = c.h.container
            .read(eventsProvider)
            .firstWhere((e) => e.id == 'pd-a');
        expect(restored, before);
        expect(restored.travelModeOverride, before.travelModeOverride);
        expect(restored.calendarName, 'Personal');
        expect(restored.colorValue, 0xFF123456);
        expect(c.listIds, ['pd-a', 'pd-b']);
        expect(c.repo.deleteCalls, isEmpty);
      },
    );

    test('answers false for an id that is not the pending one', () async {
      final c = await _ready();
      expect(
        c.events.undoPendingDelete('pd-a'),
        isFalse,
        reason: 'none pending',
      );
      c.events.beginPendingDelete('pd-a');
      expect(c.events.undoPendingDelete('pd-b'), isFalse);
      expect(c.events.pendingDeleteId, 'pd-a');
    });

    test('a commit after Undo does nothing', () async {
      final c = await _ready();
      c.events.beginPendingDelete('pd-a');
      c.events.undoPendingDelete('pd-a');

      final result = await c.events.commitPendingDelete();

      expect(result.isOk, isTrue);
      expect(c.repo.deleteCalls, isEmpty);
      expect(c.stateIds, containsAll(['pd-a', 'pd-b']));
    });
  });

  group('V-EV-20 commit', () {
    test(
      'deletes at the provider and the event leaves the state for good',
      () async {
        final c = await _ready();
        c.events.beginPendingDelete('pd-a');

        final result = await c.events.commitPendingDelete();
        await c.settle();

        expect(result.isOk, isTrue);
        expect(c.repo.deleteCalls.map((e) => e.id), ['pd-a']);
        expect(c.events.pendingDeleteId, isNull);
        expect(c.stateIds, ['pd-b']);
      },
    );

    test('commit with nothing pending answers Ok and calls nothing', () async {
      final c = await _ready();
      final result = await c.events.commitPendingDelete();
      expect(result.isOk, isTrue);
      expect(c.repo.deleteCalls, isEmpty);
    });

    test('begin, commit and begin of another event without awaiting keeps '
        'both hidden, and the second stays pending', () async {
      final c = await _ready();
      c.repo.deleteGate = Completer<void>();

      c.events.beginPendingDelete('pd-a');
      final first = c.events.commitPendingDelete();
      // No await: the commit of a is in flight (the provider has not answered).
      expect(c.events.beginPendingDelete('pd-b').isOk, isTrue);

      expect(c.events.pendingDeleteId, 'pd-b');
      expect(c.stateIds, isEmpty, reason: 'a is committing, b is pending');

      c.repo.deleteGate!.complete();
      final result = await first;
      await c.settle();

      expect(result.isOk, isTrue);
      expect(c.repo.deleteCalls.map((e) => e.id), ['pd-a'], reason: 'b waits');
      expect(c.events.pendingDeleteId, 'pd-b');
      expect(c.stateIds, isEmpty);

      expect(c.events.undoPendingDelete('pd-b'), isTrue);
      expect(c.stateIds, ['pd-b']);
    });

    test(
      'a committing event stays hidden while its commit is in flight',
      () async {
        final c = await _ready();
        c.repo.deleteGate = Completer<void>();
        c.events.beginPendingDelete('pd-a');

        final commit = c.events.commitPendingDelete();
        await c.settle();
        // The cache still holds a, and something republishes the state.
        await c.events.setTravelModeOverride('pd-b', null);
        await c.settle();

        expect(c.events.pendingDeleteId, isNull);
        expect(c.stateIds, ['pd-b']);

        c.repo.deleteGate!.complete();
        await commit;
      },
    );

    test(
      'a failed commit restores the event and returns the failure',
      () async {
        final c = await _ready();
        c.repo.writeFailure = const AppFailure.server();
        c.events.beginPendingDelete('pd-a');
        expect(c.stateIds, ['pd-b']);

        final result = await c.events.commitPendingDelete();
        await c.settle();

        expect((result as Err<void, AppFailure>).error, isA<ServerFailure>());
        expect(c.events.pendingDeleteId, isNull);
        expect(c.stateIds, containsAll(['pd-a', 'pd-b']));
        expect(c.listIds, ['pd-a', 'pd-b']);
      },
    );

    test(
      'a provider that throws is an Err(unknown) and restores the event',
      () async {
        final c = await _ready();
        c.repo.deleteError = StateError('boom');
        c.events.beginPendingDelete('pd-a');

        final result = await c.events.commitPendingDelete();

        expect((result as Err<void, AppFailure>).error, isA<UnknownFailure>());
        expect(c.stateIds, containsAll(['pd-a', 'pd-b']));
      },
    );

    test('an accepted delete stays hidden until the source drops the event, '
        'also when the cache emits again', () async {
      final c = await _ready();
      c.repo.lagDeletes = true;
      c.events.beginPendingDelete('pd-a');

      final result = await c.events.commitPendingDelete();
      await c.settle();
      expect(result.isOk, isTrue);
      expect(c.stateIds, ['pd-b'], reason: 'the cache still holds a');

      // A new cache emission (another write) and a refresh still hold a.
      await c.repo.setTravelModeOverride('pd-b', null);
      await c.events.refresh();
      await c.settle();
      expect(c.stateIds, ['pd-b']);

      await c.repo.applyDeletes();
      await c.settle();
      expect(c.stateIds, ['pd-b'], reason: 'dropped by the source: gone');
    });

    test(
      'a delete committed while an older refresh is in flight runs one '
      'more refresh, and the older snapshot never brings the event back',
      () async {
        final repo = _ServerSnapshotRepository(events: [_a, _b]);
        final h = HomeHarness(
          events: [_a, _b],
          overrides: [calendarSyncRepositoryProvider.overrideWithValue(repo)],
        );
        final events = h.events;
        Future<void> settle() async {
          await pumpEventQueue();
          await pumpEventQueue();
        }

        await settle();
        final published = <List<String>>[];
        h.container.listen(
          eventsProvider,
          (_, next) => published.add([for (final e in next) e.id]),
        );

        // A refresh reads its snapshot (still holding a) and is held there.
        final hold = repo.holdNextRefresh = Completer<void>();
        final fetchesBefore = repo.fetches;
        final refresh = events.refresh();
        await pumpEventQueue();
        expect(repo.fetches, fetchesBefore + 1);

        events.beginPendingDelete('pd-a');
        published.clear();
        final result = await events.commitPendingDelete();
        await settle();
        expect(result.isOk, isTrue);
        expect(repo.events.map((e) => e.id), ['pd-b'], reason: 'deleted');

        hold.complete();
        await refresh;
        await settle();

        expect(
          repo.fetches,
          fetchesBefore + 2,
          reason: 'a refresh that started after the delete',
        );
        expect(repo.events.map((e) => e.id), ['pd-b']);
        expect(
          [for (final e in h.container.read(eventsProvider)) e.id],
          ['pd-b'],
        );
        expect(
          published.where((ids) => ids.contains('pd-a')),
          isEmpty,
          reason: 'never shown again in between',
        );
      },
    );

    test('commit for a local group event deletes it from the local list '
        'and never calls the provider', () async {
      final c = await _ready(events: [_a, _group]);
      expect(c.stateIds, containsAll(['pd-a', 'pd-group']));

      expect(c.events.beginPendingDelete('pd-group').isOk, isTrue);
      expect(c.stateIds, ['pd-a']);
      final result = await c.events.commitPendingDelete();

      expect(result.isOk, isTrue);
      expect(c.repo.deleteCalls, isEmpty);
      expect(c.stateIds, ['pd-a']);
    });

    test('Undo of a local group event shows it again', () async {
      final c = await _ready(events: [_a, _group]);
      c.events.beginPendingDelete('pd-group');
      expect(c.events.undoPendingDelete('pd-group'), isTrue);
      expect(c.stateIds, containsAll(['pd-a', 'pd-group']));
      expect(c.repo.deleteCalls, isEmpty);
    });
  });

  group('V-EV-20 source switch and a killed app', () {
    test(
      'switching the active source drops the pending delete as an Undo',
      () async {
        final c = await _ready();
        c.events.beginPendingDelete('pd-a');

        c.h.settings.setActiveSource(CalendarSource.apple);
        await c.settle();
        expect(c.events.pendingDeleteId, isNull);

        c.h.settings.setActiveSource(CalendarSource.google);
        await c.settle();
        expect(c.stateIds, containsAll(['pd-a', 'pd-b']));
        expect((await c.events.commitPendingDelete()).isOk, isTrue);
        expect(c.repo.deleteCalls, isEmpty, reason: 'nothing left to commit');
      },
    );

    test('changing the calendar choice drops the pending delete', () async {
      final c = await _ready();
      c.events.beginPendingDelete('pd-a');

      c.h.settings.toggleExtraCalendar('google_holidays', enabled: true);
      await c.settle();

      expect(c.events.pendingDeleteId, isNull);
      expect(c.stateIds, containsAll(['pd-a', 'pd-b']));
    });

    test('an in-flight commit stays hidden across a source switch until the '
        'cache no longer holds it', () async {
      final c = await _ready();
      c.repo.deleteGate = Completer<void>();
      c.events.beginPendingDelete('pd-a');
      final commit = c.events.commitPendingDelete();

      c.h.settings.setActiveSource(CalendarSource.apple);
      await c.settle();
      c.h.settings.setActiveSource(CalendarSource.google);
      await c.settle();
      expect(c.stateIds, ['pd-b'], reason: 'the delete is still in flight');

      c.repo.deleteGate!.complete();
      await commit;
      await c.settle();
      expect(c.stateIds, ['pd-b']);
    });

    test(
      'a commit that fails after a source switch still restores the event',
      () async {
        final c = await _ready();
        c.repo.deleteGate = Completer<void>();
        c.repo.writeFailure = const AppFailure.server();
        c.events.beginPendingDelete('pd-a');
        final commit = c.events.commitPendingDelete();

        c.h.settings.setActiveSource(CalendarSource.apple);
        await c.settle();
        c.h.settings.setActiveSource(CalendarSource.google);
        await c.settle();
        expect(c.stateIds, ['pd-b'], reason: 'the delete is still in flight');

        c.repo.deleteGate!.complete();
        final result = await commit;
        await c.settle();

        expect((result as Err<void, AppFailure>).error, isA<ServerFailure>());
        expect(c.stateIds, containsAll(['pd-a', 'pd-b']));
      },
    );

    test('a new container (the app was killed in the window) still has the '
        'event: nothing was sent', () async {
      final c = await _ready();
      c.events.beginPendingDelete('pd-a');
      expect(c.stateIds, ['pd-b']);

      final after = _Case(events: [_a, _b], repository: c.repo);
      await after.settle();

      expect(after.stateIds, containsAll(['pd-a', 'pd-b']));
      expect(after.events.pendingDeleteId, isNull);
      expect(c.repo.deleteCalls, isEmpty);
    });

    test('a killed app keeps a local group event too', () async {
      final c = await _ready(events: [_group]);
      c.events.beginPendingDelete('pd-group');

      final after = _Case(events: [_group]);
      await after.settle();

      expect(after.stateIds, ['pd-group']);
    });
  });
}
