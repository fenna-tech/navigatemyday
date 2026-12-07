// ReminderSync rules RM-1, RM-7 to RM-10, the authoritative and
// non-authoritative modes, and call serialization.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_notification_scheduler.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/notifications/reminder_payload.dart';
import 'package:navigatemyday/data/notifications/scheduled_reminder.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/reminders/reminder_planner.dart';
import 'package:navigatemyday/data/reminders/reminder_sync.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

import '../../fixtures/reminder_fixtures.dart';

/// Counts status reads and can fail any call.
class _ObservedScheduler extends FakeNotificationScheduler {
  int statusCalls = 0;
  bool failPending = false;

  @override
  Future<AppPermissionStatus> status() {
    statusCalls++;
    return super.status();
  }

  @override
  Future<Set<int>> pendingIds() {
    if (failPending) throw StateError('boom');
    return super.pendingIds();
  }
}

void main() {
  late DateTime now;
  late _ObservedScheduler scheduler;
  late RecordingEtaEstimator eta;
  late ReminderSync sync;

  setUp(() {
    now = reminderNow();
    scheduler = _ObservedScheduler();
    eta = RecordingEtaEstimator(fallback: 20);
    sync = ReminderSync(scheduler: scheduler, eta: eta, clock: FixedClock(now));
  });

  DateTime inHours(int h) => now.add(Duration(hours: h));

  /// A pending reminder for [eventId], as an earlier sync would have left it,
  /// planned for an event starting at [startsAt] (default: in 5 hours, the
  /// start most tests give their events).
  Future<void> seedPending(
    String eventId, {
    String title = 'old',
    DateTime? startsAt,
  }) => scheduler.schedule(
    ScheduledReminder(
      id: reminderIdFor(eventId),
      title: title,
      body: 'old body',
      fireAtUtc: inHours(30),
      payload: encodeReminderPayload(
        eventId: eventId,
        startsAt: startsAt ?? inHours(5),
      ),
    ),
  );

  Set<int> idsOf(Iterable<String> eventIds) => {
    for (final id in eventIds) reminderIdFor(id),
  };

  Future<void> run(
    List<dynamic> events, {
    bool authoritative = true,
    int lead = 10,
    bool enabled = true,
    TravelMode mode = TravelMode.driving,
  }) => sync.sync(
    events: events.cast(),
    settings: reminderSettings(enabled: enabled, leadMinutes: lead, mode: mode),
    copy: reminderCopy,
    authoritative: authoritative,
  );

  group('RM-1 toggle off', () {
    test('cancels every pending reminder and schedules none', () async {
      await seedPending('old1');
      await seedPending('old2');
      await run([reminderEvent('a', startsAtUtc: inHours(5))], enabled: false);
      expect(scheduler.scheduled, isEmpty);
    });

    test('does not check permission and does not estimate', () async {
      await seedPending('old1');
      await run([reminderEvent('a', startsAtUtc: inHours(5))], enabled: false);
      expect(scheduler.statusCalls, 0);
      expect(scheduler.requestCalls, 0);
      expect(eta.calls, isEmpty);
    });

    test('cancels even when notification permission is denied', () async {
      scheduler.permission = AppPermissionStatus.denied;
      await seedPending('old1');
      await run(const [], enabled: false);
      expect(scheduler.scheduled, isEmpty);
    });

    test('cancels even in non-authoritative mode', () async {
      await seedPending('unknown');
      await run(const [], enabled: false, authoritative: false);
      expect(scheduler.scheduled, isEmpty);
    });
  });

  group('RM-8 permission not granted', () {
    for (final status in [
      AppPermissionStatus.denied,
      AppPermissionStatus.notDetermined,
    ]) {
      test('$status schedules nothing, never prompts and leaves pending '
          'reminders alone', () async {
        scheduler.permission = status;
        await seedPending('old');
        await run([reminderEvent('a', startsAtUtc: inHours(5))]);
        expect(scheduler.scheduled.keys, [reminderIdFor('old')]);
        expect(scheduler.requestCalls, 0);
        expect(eta.calls, isEmpty);
      });
    }

    test('granted schedules the reminder', () async {
      await run([reminderEvent('a', startsAtUtc: inHours(5))]);
      expect(scheduler.scheduled.keys, [reminderIdFor('a')]);
    });
  });

  group('planning through the sync', () {
    test('schedules start - ETA - lead with the English copy', () async {
      final start = inHours(5);
      eta.fallback = 25;
      await run([
        reminderEvent('a', title: 'Dentist', startsAtUtc: start),
      ], lead: 15);
      final r = scheduler.scheduled[reminderIdFor('a')]!;
      expect(r.fireAtUtc, start.subtract(const Duration(minutes: 40)));
      expect(r.title, 'Leave in 15 min for Dentist');
      expect(r.body, '25 min trip to 12 Main St');
      expect(r.payload, encodeReminderPayload(eventId: 'a', startsAt: start));
    });

    test('only events that pass RM-2 and the window are estimated', () async {
      await run([
        reminderEvent('ok', startsAtUtc: inHours(5)),
        reminderEvent('allday', startsAtUtc: inHours(5), isAllDay: true),
        reminderEvent('noloc', startsAtUtc: inHours(5), location: null),
        reminderEvent('blank', startsAtUtc: inHours(5), location: ' '),
        reminderEvent(
          'past',
          startsAtUtc: now.subtract(const Duration(hours: 1)),
        ),
        reminderEvent('far', startsAtUtc: inHours(49)),
      ]);
      expect(eta.calls, hasLength(1));
      expect(scheduler.scheduled.keys, [reminderIdFor('ok')]);
    });

    test('the clock decides what is in the window', () async {
      final later = ReminderSync(
        scheduler: scheduler,
        eta: eta,
        clock: FixedClock(now.add(const Duration(hours: 10))),
      );
      await later.sync(
        events: [reminderEvent('a', startsAtUtc: inHours(5))], // now past
        settings: reminderSettings(),
        copy: reminderCopy,
      );
      expect(scheduler.scheduled, isEmpty);
    });
  });

  group('RM-9 travel mode and location', () {
    test('an override mode is preferred over the default', () async {
      await run([
        reminderEvent(
          'a',
          startsAtUtc: inHours(5),
          travelModeOverride: TravelMode.walking,
        ),
      ], mode: TravelMode.transit);
      expect(eta.calls.single.mode, TravelMode.walking);
    });

    test('the default mode is used when there is no override', () async {
      await run([
        reminderEvent('a', startsAtUtc: inHours(5)),
      ], mode: TravelMode.cycling);
      expect(eta.calls.single.mode, TravelMode.cycling);
    });

    test('each event gets its own mode', () async {
      await run([
        reminderEvent(
          'a',
          startsAtUtc: inHours(5),
          travelModeOverride: TravelMode.walking,
        ),
        reminderEvent('b', startsAtUtc: inHours(6)),
      ]);
      expect(eta.calls.map((c) => c.mode), [
        TravelMode.walking,
        TravelMode.driving,
      ]);
    });

    test('the location passed to the estimator is trimmed', () async {
      await run([
        reminderEvent('a', startsAtUtc: inHours(5), location: '  1 Elm St \n'),
      ]);
      expect(eta.calls.single.destination, '1 Elm St');
      expect(
        scheduler.scheduled.values.single.body,
        endsWith('trip to 1 Elm St'),
      );
    });

    test('B14-T5: the estimator gets the coordinates, the reminder keeps the '
        'place name, and the 12-minute answer sets the time', () async {
      eta = RecordingEtaEstimator(answers: {'41.9, 12.5': 12});
      sync = ReminderSync(
        scheduler: scheduler,
        eta: eta,
        clock: FixedClock(now),
      );
      final start = inHours(5);
      await run([
        reminderEvent(
          'a',
          startsAtUtc: start,
          location: 'Cafe Roma',
          latitude: 41.9,
          longitude: 12.5,
        ),
      ]);
      expect(eta.calls.single.destination, '41.9, 12.5');
      final r = scheduler.scheduled[reminderIdFor('a')]!;
      expect(r.body, endsWith('trip to Cafe Roma'));
      expect(r.fireAtUtc, start.subtract(const Duration(minutes: 22)));
    });

    test('the event start is passed to the estimator', () async {
      final start = inHours(5);
      await run([reminderEvent('a', startsAtUtc: start)]);
      expect(eta.calls.single.eventStart, start);
    });
  });

  group('RM-7 reschedule', () {
    test(
      'a changed start time replaces the reminder under the same id',
      () async {
        await run([reminderEvent('a', startsAtUtc: inHours(5))]);
        final first = scheduler.scheduled[reminderIdFor('a')]!;

        await run([reminderEvent('a', startsAtUtc: inHours(8))]);
        final second = scheduler.scheduled[reminderIdFor('a')]!;

        expect(scheduler.scheduled, hasLength(1));
        expect(
          second.fireAtUtc.difference(first.fireAtUtc),
          const Duration(hours: 3),
        );
      },
    );

    test('a changed lead time reschedules', () async {
      await run([reminderEvent('a', startsAtUtc: inHours(5))], lead: 10);
      final first = scheduler.scheduled[reminderIdFor('a')]!;
      await run([reminderEvent('a', startsAtUtc: inHours(5))], lead: 30);
      final second = scheduler.scheduled[reminderIdFor('a')]!;
      expect(
        first.fireAtUtc.difference(second.fireAtUtc),
        const Duration(minutes: 20),
      );
      expect(second.title, contains('30 min'));
    });

    test('a removed event is cancelled', () async {
      await run([
        reminderEvent('a', startsAtUtc: inHours(5)),
        reminderEvent('b', startsAtUtc: inHours(6)),
      ]);
      expect(scheduler.scheduled.keys.toSet(), idsOf(['a', 'b']));

      await run([reminderEvent('b', startsAtUtc: inHours(6))]);
      expect(scheduler.scheduled.keys, [reminderIdFor('b')]);
    });

    test('an empty event list cancels everything when authoritative', () async {
      await run([reminderEvent('a', startsAtUtc: inHours(5))]);
      await run(const []);
      expect(scheduler.scheduled, isEmpty);
    });

    test('a pending id that is not in the plan is cancelled when '
        'authoritative', () async {
      await seedPending('stranger');
      await run([reminderEvent('a', startsAtUtc: inHours(5))]);
      expect(scheduler.scheduled.keys, [reminderIdFor('a')]);
    });

    test('an event that became all-day is cancelled', () async {
      await run([reminderEvent('a', startsAtUtc: inHours(5))]);
      await run([reminderEvent('a', startsAtUtc: inHours(5), isAllDay: true)]);
      expect(scheduler.scheduled, isEmpty);
    });

    test('an event that lost its location is cancelled', () async {
      await run([reminderEvent('a', startsAtUtc: inHours(5))]);
      await run([reminderEvent('a', startsAtUtc: inHours(5), location: null)]);
      expect(scheduler.scheduled, isEmpty);
    });

    test('an event moved beyond the 48 h window is cancelled', () async {
      await run([reminderEvent('a', startsAtUtc: inHours(5))]);
      await run([reminderEvent('a', startsAtUtc: inHours(60))]);
      expect(scheduler.scheduled, isEmpty);
    });

    test('running twice with the same input is idempotent', () async {
      final events = [reminderEvent('a', startsAtUtc: inHours(5))];
      await run(events);
      final first = Map.of(scheduler.scheduled);
      await run(events);
      expect(scheduler.scheduled, first);
    });
  });

  group('RM-10 no estimate keeps the pending reminder', () {
    test('authoritative: a null ETA keeps the existing reminder', () async {
      await run([reminderEvent('a', startsAtUtc: inHours(5))]);
      final before = scheduler.scheduled[reminderIdFor('a')]!;
      eta.fallback = null;

      await run([reminderEvent('a', startsAtUtc: inHours(5))]);
      expect(scheduler.scheduled[reminderIdFor('a')], before);
    });

    test('non-authoritative: a null ETA keeps the existing reminder', () async {
      await run([reminderEvent('a', startsAtUtc: inHours(5))]);
      final before = scheduler.scheduled[reminderIdFor('a')]!;
      eta.fallback = null;

      await run([
        reminderEvent('a', startsAtUtc: inHours(5)),
      ], authoritative: false);
      expect(scheduler.scheduled[reminderIdFor('a')], before);
    });

    test('a null ETA with nothing pending schedules nothing', () async {
      eta.fallback = null;
      await run([reminderEvent('a', startsAtUtc: inHours(5))]);
      expect(scheduler.scheduled, isEmpty);
    });

    test('a null ETA for one event does not stop the others', () async {
      eta.answers = {'1 Bad St': null};
      await seedPending('bad');
      await run([
        reminderEvent('bad', startsAtUtc: inHours(5), location: '1 Bad St'),
        reminderEvent('good', startsAtUtc: inHours(6), location: '2 Good St'),
      ]);
      expect(scheduler.scheduled.keys.toSet(), idsOf(['bad', 'good']));
      expect(scheduler.scheduled[reminderIdFor('bad')]!.title, 'old');
    });

    test('a throwing estimator is treated as a null ETA', () async {
      await seedPending('a');
      eta.throwing = {'12 Main St'};
      await run([reminderEvent('a', startsAtUtc: inHours(5))]);
      expect(scheduler.scheduled[reminderIdFor('a')]!.title, 'old');
    });

    test('a throwing estimator does not stop the other events', () async {
      eta.throwing = {'1 Bad St'};
      await run([
        reminderEvent('bad', startsAtUtc: inHours(5), location: '1 Bad St'),
        reminderEvent('good', startsAtUtc: inHours(6), location: '2 Good St'),
      ]);
      expect(scheduler.scheduled.keys, [reminderIdFor('good')]);
    });

    test(
      'an event that no longer qualifies is cancelled even with no ETA',
      () async {
        await seedPending('a');
        eta.fallback = null;
        await run([
          reminderEvent('a', startsAtUtc: inHours(5), location: null),
        ]);
        expect(scheduler.scheduled, isEmpty);
      },
    );
  });

  group('non-authoritative mode', () {
    test('never cancels an id that belongs to no listed event', () async {
      await seedPending('group-event');
      await run([
        reminderEvent('a', startsAtUtc: inHours(5)),
      ], authoritative: false);
      expect(scheduler.scheduled.keys.toSet(), idsOf(['group-event', 'a']));
    });

    test('with no events at all it cancels nothing', () async {
      await seedPending('group-event');
      await run(const [], authoritative: false);
      expect(scheduler.scheduled.keys, [reminderIdFor('group-event')]);
    });

    test('still schedules and replaces planned reminders', () async {
      await seedPending('a', title: 'old');
      await run([
        reminderEvent('a', title: 'Fresh', startsAtUtc: inHours(5)),
      ], authoritative: false);
      expect(
        scheduler.scheduled[reminderIdFor('a')]!.title,
        'Leave in 10 min for Fresh',
      );
    });

    test(
      'cancels the reminder of a listed event that no longer qualifies',
      () async {
        for (final id in ['allday', 'noloc', 'blank', 'moved', 'past']) {
          await seedPending(id);
        }
        await seedPending('unlisted');
        await run([
          reminderEvent('allday', startsAtUtc: inHours(5), isAllDay: true),
          reminderEvent('noloc', startsAtUtc: inHours(5), location: null),
          reminderEvent('blank', startsAtUtc: inHours(5), location: '  '),
          reminderEvent('moved', startsAtUtc: inHours(70)),
          reminderEvent(
            'past',
            startsAtUtc: now.subtract(const Duration(hours: 1)),
          ),
        ], authoritative: false);
        expect(scheduler.scheduled.keys, [reminderIdFor('unlisted')]);
      },
    );

    test('RM-1 still applies', () async {
      await seedPending('unlisted');
      await run(const [], authoritative: false, enabled: false);
      expect(scheduler.scheduled, isEmpty);
    });

    test('RM-8 still applies', () async {
      scheduler.permission = AppPermissionStatus.denied;
      await run([
        reminderEvent('a', startsAtUtc: inHours(5)),
      ], authoritative: false);
      expect(scheduler.scheduled, isEmpty);
    });
  });

  group('serialization', () {
    test('with two overlapping calls the last one wins', () async {
      eta.gate = Completer<void>();
      final first = run([reminderEvent('a', startsAtUtc: inHours(5))]);
      final second = run([reminderEvent('b', startsAtUtc: inHours(6))]);

      // Let the first call reach its (blocked) ETA fetch.
      await Future<void>.delayed(Duration.zero);
      eta.gate!.complete();
      await Future.wait([first, second]);

      expect(scheduler.scheduled.keys, [reminderIdFor('b')]);
    });

    test('calls superseded before they start never touch the estimator or '
        'the scheduler', () async {
      final first = run([reminderEvent('a', startsAtUtc: inHours(5))]);
      final middle = run([reminderEvent('m', startsAtUtc: inHours(6))]);
      final last = run([
        reminderEvent('z', startsAtUtc: inHours(7), location: '9 Last St'),
      ]);
      await Future.wait([first, middle, last]);

      expect(eta.calls.map((c) => c.destination), ['9 Last St']);
      expect(scheduler.scheduled.keys, [reminderIdFor('z')]);
    });

    test('a call superseded while it fetches ETAs applies nothing', () async {
      eta.gate = Completer<void>();
      final first = run([reminderEvent('a', startsAtUtc: inHours(5))]);
      // Let the first call reach its (blocked) ETA fetch, then supersede it.
      await Future<void>.delayed(Duration.zero);
      expect(eta.calls, hasLength(1));
      await seedPending('keep-me');
      final second = run([
        reminderEvent('b', startsAtUtc: inHours(6)),
      ], authoritative: false);
      eta.gate!.complete();
      await Future.wait([first, second]);

      // Had the first applied its (authoritative) plan it would have
      // cancelled 'keep-me' and scheduled 'a'.
      expect(scheduler.scheduled.keys.toSet(), idsOf(['keep-me', 'b']));
    });

    test('a superseding toggle-off cancels what an earlier call would have '
        'scheduled', () async {
      eta.gate = Completer<void>();
      final first = run([reminderEvent('a', startsAtUtc: inHours(5))]);
      final off = run(const [], enabled: false);

      await Future<void>.delayed(Duration.zero);
      eta.gate!.complete();
      await Future.wait([first, off]);

      expect(scheduler.scheduled, isEmpty);
    });

    test('calls that do not overlap each apply in turn', () async {
      await run([reminderEvent('a', startsAtUtc: inHours(5))]);
      await run([reminderEvent('b', startsAtUtc: inHours(6))]);
      expect(scheduler.scheduled.keys, [reminderIdFor('b')]);
    });
  });

  group('failures', () {
    test('a failing scheduler completes without throwing', () async {
      scheduler.failPending = true;
      await expectLater(
        run([reminderEvent('a', startsAtUtc: inHours(5))]),
        completes,
      );
    });

    test('a failure in one call does not block the next', () async {
      scheduler.failPending = true;
      await run([reminderEvent('a', startsAtUtc: inHours(5))]);
      scheduler.failPending = false;
      await run([reminderEvent('b', startsAtUtc: inHours(6))]);
      expect(scheduler.scheduled.keys, [reminderIdFor('b')]);
    });
  });
}
