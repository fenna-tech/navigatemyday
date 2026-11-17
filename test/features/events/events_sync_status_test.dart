// What the last refresh says about the Events list (V-EV-21, V-EV-5, V-SYS-4,
// V-SYS-5, V-SYS-11): `Events.syncStatus`, `isRefreshing` (published when a run
// starts and ends) and the skeleton predicate `isFirstLoad`.
//
// Unit tests on the notifier with a scripted repository; the banners and the
// skeleton as widgets are in events_page_test.dart.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/models/events_sync_status.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/home_fixtures.dart';

final CalendarEvent _visit = pendingDeleteFixtureEvent(
  id: 'visit',
  title: 'Dentist Visit',
);

const _adminConsent = AppFailure.forbidden(
  serverCode: 'admin_consent_required',
);

class _Case {
  _Case({
    List<CalendarEvent> events = const [],
    ScriptedCalendarSyncRepository? repository,
    CalendarConnection connection = CalendarConnection.connected,
  }) : repo = repository ?? ScriptedCalendarSyncRepository(events: events) {
    h = HomeHarness(
      events: events,
      connection: connection,
      overrides: [calendarSyncRepositoryProvider.overrideWithValue(repo)],
    );
  }

  final ScriptedCalendarSyncRepository repo;
  late final HomeHarness h;

  Events get events => h.events;

  Future<void> settle() async {
    await pumpEventQueue();
    await pumpEventQueue();
  }
}

/// The status after one refresh that reports [failures] (a calendar id to its
/// failure).
Future<EventsSyncStatus> _statusFor(Map<String, AppFailure> failures) async {
  final c = _Case(events: [_visit]);
  c.repo.failuresByCalendar = failures;
  await c.settle();
  await c.events.refresh();
  return c.events.syncStatus;
}

void main() {
  group('V-SYS-5 each failure kind maps to a status', () {
    final cases = <String, (AppFailure, EventsSyncStatus)>{
      'offline': (const AppFailure.offline(), EventsSyncStatus.offline),
      'timeout': (const AppFailure.timeout(), EventsSyncStatus.offline),
      'needsReauth': (
        const AppFailure.needsReauth(),
        EventsSyncStatus.needsReauth,
      ),
      'unauthorized': (
        const AppFailure.unauthorized(),
        EventsSyncStatus.needsReauth,
      ),
      'signedOut': (const AppFailure.signedOut(), EventsSyncStatus.needsReauth),
      'forbidden with admin_consent_required': (
        _adminConsent,
        EventsSyncStatus.adminConsent,
      ),
      'forbidden (any other)': (
        const AppFailure.forbidden(),
        EventsSyncStatus.denied,
      ),
      'forbidden with another server code': (
        const AppFailure.forbidden(serverCode: 'quota'),
        EventsSyncStatus.denied,
      ),
      'server': (const AppFailure.server(), EventsSyncStatus.failed),
      'unknown': (const AppFailure.unknown(), EventsSyncStatus.failed),
      'invalidResponse': (
        const AppFailure.invalidResponse(),
        EventsSyncStatus.failed,
      ),
      'notFound': (const AppFailure.notFound(), EventsSyncStatus.failed),
    };
    for (final entry in cases.entries) {
      test('${entry.key} gives ${entry.value.$2.name}', () async {
        expect(await _statusFor({'cal': entry.value.$1}), entry.value.$2);
      });
    }

    test('no failure at all is ok', () async {
      final c = _Case(events: [_visit]);
      await c.settle();
      expect(c.events.lastOutcome, isNotNull);
      expect(c.events.syncStatus, EventsSyncStatus.ok);
    });
  });

  group('V-SYS-4 mixed failures', () {
    test(
      'offline wins only when every failure is offline or a timeout',
      () async {
        expect(
          await _statusFor({
            'a': const AppFailure.offline(),
            'b': const AppFailure.timeout(),
          }),
          EventsSyncStatus.offline,
        );
        expect(
          await _statusFor({
            'a': const AppFailure.offline(),
            'b': const AppFailure.server(),
          }),
          EventsSyncStatus.failed,
          reason: 'one non-offline failure makes it a sync failure',
        );
      },
    );

    test('priority is needsReauth, then adminConsent, then denied, then '
        'failed', () async {
      const order = <AppFailure>[
        AppFailure.needsReauth(),
        _adminConsent,
        AppFailure.forbidden(),
        AppFailure.server(),
        AppFailure.offline(),
      ];
      const expected = [
        EventsSyncStatus.needsReauth,
        EventsSyncStatus.adminConsent,
        EventsSyncStatus.denied,
        EventsSyncStatus.failed,
        EventsSyncStatus.offline,
      ];
      for (var i = 0; i < order.length; i++) {
        // Every failure from i on is present: the first one wins.
        final failures = {
          for (var j = i; j < order.length; j++) 'cal$j': order[j],
        };
        expect(await _statusFor(failures), expected[i], reason: 'from $i');
      }
      // Insertion order does not matter.
      expect(
        await _statusFor({
          'a': const AppFailure.server(),
          'b': const AppFailure.offline(),
          'c': _adminConsent,
          'd': const AppFailure.forbidden(),
        }),
        EventsSyncStatus.adminConsent,
      );
    });
  });

  group('V-SYS-11 offline detection from the last refresh', () {
    test('ok before any refresh finished', () async {
      final repo = ScriptedCalendarSyncRepository(events: [_visit])
        ..refreshGate = Completer<void>();
      final c = _Case(repository: repo, events: [_visit]);
      await c.settle();

      expect(c.events.lastOutcome, isNull);
      expect(c.events.syncStatus, EventsSyncStatus.ok);
      repo.refreshGate!.complete();
      await c.settle();
    });

    test('offline clears on the next successful refresh, and a success also '
        'clears a sync failure', () async {
      final c = _Case(events: [_visit]);
      c.repo.failuresByCalendar = {'cal': const AppFailure.offline()};
      await c.settle();
      await c.events.refresh();
      expect(c.events.syncStatus, EventsSyncStatus.offline);

      c.repo.failuresByCalendar = {'cal': const AppFailure.server()};
      await c.events.refresh();
      expect(c.events.syncStatus, EventsSyncStatus.failed);

      c.repo.failuresByCalendar = null;
      await c.events.refresh();
      expect(c.events.syncStatus, EventsSyncStatus.ok);
    });

    test('a refresh of another source or calendar choice does not carry the '
        'old failure over', () async {
      final c = _Case(events: [_visit]);
      c.repo.failuresByCalendar = {'cal': const AppFailure.offline()};
      await c.settle();
      await c.events.refresh();
      expect(c.events.syncStatus, EventsSyncStatus.offline);

      c.repo.failuresByCalendar = null;
      c.h.settings.toggleExtraCalendar('google_holidays', enabled: true);
      // The choice changed: the outcome of the earlier choice is dropped.
      expect(c.events.lastOutcome, isNull);
      expect(c.events.syncStatus, EventsSyncStatus.ok);
      await c.settle();
      expect(c.events.syncStatus, EventsSyncStatus.ok);
    });
  });

  group('V-EV-4 isRefreshing', () {
    test('is republished when a refresh starts and when it ends', () async {
      final repo = ScriptedCalendarSyncRepository(events: [_visit])
        ..refreshGate = Completer<void>();
      final c = _Case(repository: repo, events: [_visit]);
      final seen = <bool>[];
      c.h.container.listen(eventsProvider, (_, _) {
        seen.add(c.events.isRefreshing);
      });
      await c.settle();
      expect(c.events.isRefreshing, isTrue, reason: 'the build refresh runs');
      expect(seen, contains(true));

      repo.refreshGate!.complete();
      await c.settle();

      expect(c.events.isRefreshing, isFalse);
      expect(seen.last, isFalse, reason: 'the end is published too');
    });

    test(
      'a refresh that returns at once (not connected) never sets it',
      () async {
        final c = _Case(
          events: [_visit],
          connection: CalendarConnection.signedOut,
        );
        var sawRefreshing = false;
        c.h.container.listen(eventsProvider, (_, _) {
          sawRefreshing = sawRefreshing || c.events.isRefreshing;
        });
        await c.settle();
        final outcome = await c.events.refresh();

        expect(outcome, isNull);
        expect(sawRefreshing, isFalse);
        expect(c.events.isRefreshing, isFalse);
        expect(c.repo.refreshes, isEmpty);
      },
    );

    test('a second call while one runs joins it (single flight)', () async {
      final repo = ScriptedCalendarSyncRepository(events: [_visit])
        ..refreshGate = Completer<void>();
      final c = _Case(repository: repo, events: [_visit]);
      await c.settle();
      final again = c.events.refresh();
      repo.refreshGate!.complete();
      await again;
      await c.settle();
      expect(repo.refreshes, hasLength(1));
    });
  });

  group('V-EV-5 isFirstLoad', () {
    test(
      'is true while the cache has not emitted and the list is empty',
      () async {
        final repo = ScriptedCalendarSyncRepository(events: [_visit])
          ..streamGate = Completer<void>();
        final c = _Case(repository: repo, events: [_visit]);
        await c.settle();

        expect(c.events.hasLoadedCache, isFalse);
        expect(c.events.events, isEmpty);
        expect(c.events.isFirstLoad, isTrue);

        repo.streamGate!.complete();
        await c.settle();
        expect(c.events.hasLoadedCache, isTrue);
        expect(c.events.isFirstLoad, isFalse);
      },
    );

    test('is true for an empty cache while the first refresh runs, false '
        'once it finished (also when it failed)', () async {
      final repo = ScriptedCalendarSyncRepository()
        ..refreshGate = Completer<void>()
        ..failuresByCalendar = {'cal': const AppFailure.offline()};
      final c = _Case(repository: repo);
      await c.settle();

      expect(c.events.hasLoadedCache, isTrue);
      expect(c.events.isRefreshing, isTrue);
      expect(c.events.hasSyncedOnce, isFalse);
      expect(c.events.isFirstLoad, isTrue);

      repo.refreshGate!.complete();
      await c.settle();
      expect(c.events.hasSyncedOnce, isTrue);
      expect(c.events.isFirstLoad, isFalse);
    });

    test(
      'is false with cached events even while the first refresh runs',
      () async {
        final repo = ScriptedCalendarSyncRepository(events: [_visit])
          ..refreshGate = Completer<void>();
        final c = _Case(repository: repo, events: [_visit]);
        await c.settle();

        expect(c.events.isRefreshing, isTrue);
        expect(c.events.hasSyncedOnce, isFalse);
        expect(c.events.events, isNotEmpty);
        expect(c.events.isFirstLoad, isFalse);
        repo.refreshGate!.complete();
        await c.settle();
      },
    );

    test('is false when nothing is refreshing and the cache is empty '
        '(not connected, or the sync is done)', () async {
      final c = _Case(connection: CalendarConnection.signedOut);
      await c.settle();
      expect(c.events.isFirstLoad, isFalse);

      final done = _Case();
      await done.settle();
      expect(done.events.hasSyncedOnce, isTrue);
      expect(done.events.isFirstLoad, isFalse);
    });

    test('hiding the only event leaves an empty list without the '
        'skeleton', () async {
      final c = _Case(events: [_visit]);
      await c.settle();
      expect(c.events.hasSyncedOnce, isTrue);

      c.events.beginPendingDelete('visit');

      expect(c.events.events, isEmpty);
      expect(c.events.isFirstLoad, isFalse);
    });

    test('is true again for a new calendar choice until its cache and its '
        'first sync arrive', () async {
      final repo = ScriptedCalendarSyncRepository();
      final c = _Case(repository: repo);
      await c.settle();
      expect(c.events.isFirstLoad, isFalse);

      repo.streamGate = Completer<void>();
      c.h.settings.toggleExtraCalendar('google_holidays', enabled: true);
      expect(c.events.hasSyncedOnce, isFalse);
      expect(c.events.isFirstLoad, isTrue);

      repo.streamGate!.complete();
      await c.settle();
      expect(c.events.isFirstLoad, isFalse);
    });
  });
}
