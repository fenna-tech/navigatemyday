// Regression tests for the review fixes to ReminderSync: RM-10 checks the
// planned start time, schedule runs before cancel, and a cancelled call stops
// touching the scheduler.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/notifications/reminder_payload.dart';
import 'package:navigatemyday/data/notifications/scheduled_reminder.dart';
import 'package:navigatemyday/data/reminders/reminder_planner.dart';
import 'package:navigatemyday/data/reminders/reminder_sync.dart';

import '../../fixtures/reminder_fixtures.dart';

void main() {
  late DateTime now;
  late RecordingNotificationScheduler scheduler;
  late RecordingEtaEstimator eta;
  late ReminderSync sync;

  setUp(() {
    now = reminderNow();
    scheduler = RecordingNotificationScheduler();
    eta = RecordingEtaEstimator(fallback: 20);
    sync = ReminderSync(scheduler: scheduler, eta: eta, clock: FixedClock(now));
  });

  DateTime inHours(int h) => now.add(Duration(hours: h));

  Future<void> seedRaw(String eventId, String payload) => scheduler.schedule(
    ScheduledReminder(
      id: reminderIdFor(eventId),
      title: 'old',
      body: 'old body',
      fireAtUtc: inHours(30),
      payload: payload,
    ),
  );

  Future<void> seedPending(String eventId, {required DateTime startsAt}) =>
      seedRaw(
        eventId,
        encodeReminderPayload(eventId: eventId, startsAt: startsAt),
      );

  Future<void> run(
    List<dynamic> events, {
    bool authoritative = true,
    bool Function()? isCancelled,
    bool enabled = true,
  }) => sync.syncCancellable(
    events: events.cast(),
    settings: reminderSettings(enabled: enabled),
    copy: reminderCopy,
    authoritative: authoritative,
    isCancelled: isCancelled,
  );

  group('RM-10 keeps a reminder only for the event\'s current start', () {
    for (final authoritative in [true, false]) {
      final mode = authoritative ? 'authoritative' : 'non-authoritative';

      group(mode, () {
        setUp(() => eta.fallback = null);

        Future<void> runA(DateTime start) => run([
          reminderEvent('a', startsAtUtc: start),
        ], authoritative: authoritative);

        test(
          'a null ETA keeps a pending reminder with the same start',
          () async {
            await seedPending('a', startsAt: inHours(5));

            await runA(inHours(5));

            expect(scheduler.scheduled[reminderIdFor('a')]!.title, 'old');
            expect(
              scheduler.writes,
              isNot(contains('cancel:${reminderIdFor('a')}')),
            );
          },
        );

        test('a null ETA cancels a reminder planned for an earlier start '
            '(the event moved later)', () async {
          await seedPending('a', startsAt: inHours(4));

          await runA(inHours(5));

          expect(scheduler.scheduled, isEmpty);
        });

        test('a null ETA cancels a reminder planned for a later start '
            '(the event moved earlier)', () async {
          await seedPending('a', startsAt: inHours(6));

          await runA(inHours(5));

          expect(scheduler.scheduled, isEmpty);
        });

        test(
          'a start that differs by one millisecond counts as moved',
          () async {
            await seedPending(
              'a',
              startsAt: inHours(5).add(const Duration(milliseconds: 1)),
            );

            await runA(inHours(5));

            expect(scheduler.scheduled, isEmpty);
          },
        );

        test('a null ETA cancels a reminder with an old payload (bare event '
            'id)', () async {
          await seedRaw('a', 'a');

          await runA(inHours(5));

          expect(scheduler.scheduled, isEmpty);
        });

        test(
          'a null ETA cancels a reminder with an undecodable payload',
          () async {
            await seedRaw('a', 'v1|not-a-number|a');

            await runA(inHours(5));

            expect(scheduler.scheduled, isEmpty);
          },
        );

        test('only the stale one of two events is cancelled', () async {
          await seedPending('fresh', startsAt: inHours(5));
          await seedPending('moved', startsAt: inHours(3));

          await run([
            reminderEvent('fresh', startsAtUtc: inHours(5)),
            reminderEvent('moved', startsAtUtc: inHours(6)),
          ], authoritative: authoritative);

          expect(scheduler.scheduled.keys, [reminderIdFor('fresh')]);
        });
      });
    }

    test('with an ETA a moved event is replaced, not cancelled', () async {
      await seedPending('a', startsAt: inHours(4));

      await run([reminderEvent('a', startsAtUtc: inHours(5))]);

      final r = scheduler.scheduled[reminderIdFor('a')]!;
      expect(
        decodeReminderPayload(r.payload)!.startsAtMs,
        inHours(5).millisecondsSinceEpoch,
      );
    });
  });

  group('schedule before cancel', () {
    test('every schedule happens before any cancel', () async {
      await seedPending('stale1', startsAt: inHours(5));
      await seedPending('stale2', startsAt: inHours(5));
      scheduler.ops.clear();

      await run([
        reminderEvent('a', startsAtUtc: inHours(5)),
        reminderEvent('b', startsAtUtc: inHours(6)),
        reminderEvent('c', startsAtUtc: inHours(7)),
      ]);

      final writes = scheduler.writes;
      final lastSchedule = writes.lastIndexWhere(
        (o) => o.startsWith('schedule:'),
      );
      final firstCancel = writes.indexWhere((o) => o.startsWith('cancel'));
      expect(writes.where((o) => o.startsWith('schedule:')), hasLength(3));
      expect(writes.where((o) => o.startsWith('cancel:')), hasLength(2));
      expect(lastSchedule, lessThan(firstCancel));
    });

    test('also in non-authoritative mode', () async {
      await seedPending('gone', startsAt: inHours(5));
      scheduler.ops.clear();

      await run([
        reminderEvent('gone', startsAtUtc: inHours(5), location: null),
        reminderEvent('a', startsAtUtc: inHours(6)),
      ], authoritative: false);

      expect(scheduler.writes, [
        'schedule:${reminderIdFor('a')}',
        'cancel:${reminderIdFor('gone')}',
      ]);
    });

    test(
      'a failure while scheduling leaves the old reminders pending',
      () async {
        await seedPending('old', startsAt: inHours(5));
        scheduler.failScheduleIds = {reminderIdFor('b')};

        await run([
          reminderEvent('a', startsAtUtc: inHours(5)),
          reminderEvent('b', startsAtUtc: inHours(6)),
        ]);

        // 'b' failed: the stale 'old' was not cancelled before the new plan was
        // fully in place.
        expect(scheduler.scheduled.keys, contains(reminderIdFor('old')));
        expect(scheduler.writes.where((o) => o.startsWith('cancel')), isEmpty);
      },
    );
  });

  group('cancellation', () {
    test('a call cancelled before it starts makes no scheduler or estimator '
        'calls', () async {
      await run([
        reminderEvent('a', startsAtUtc: inHours(5)),
      ], isCancelled: () => true);

      expect(scheduler.ops, isEmpty);
      expect(eta.calls, isEmpty);
    });

    test('isCancelled flipping true while ETAs load stops the run before '
        'any read or write', () async {
      var cancelled = false;
      eta.gate = Completer<void>();
      final done = run([
        reminderEvent('a', startsAtUtc: inHours(5)),
      ], isCancelled: () => cancelled);
      await Future<void>.delayed(Duration.zero);
      scheduler.ops.clear();

      cancelled = true;
      eta.gate!.complete();
      await done;

      expect(scheduler.ops, isEmpty);
      expect(scheduler.scheduled, isEmpty);
    });

    test('isCancelled flipping true after the first schedule makes no further '
        'scheduler calls', () async {
      var cancelled = false;
      await seedPending('stale', startsAt: inHours(5));
      scheduler.ops.clear();
      scheduler.onOp = (op) {
        if (op.startsWith('schedule:')) cancelled = true;
      };

      await run([
        reminderEvent('a', startsAtUtc: inHours(5)),
        reminderEvent('b', startsAtUtc: inHours(6)),
        reminderEvent('c', startsAtUtc: inHours(7)),
      ], isCancelled: () => cancelled);

      expect(scheduler.writes, ['schedule:${reminderIdFor('a')}']);
      expect(scheduler.scheduled.keys.toSet(), {
        reminderIdFor('stale'),
        reminderIdFor('a'),
      });
    });

    test(
      'isCancelled flipping true between cancels stops the cancelling',
      () async {
        var cancelled = false;
        await seedPending('stale1', startsAt: inHours(5));
        await seedPending('stale2', startsAt: inHours(5));
        await seedPending('stale3', startsAt: inHours(5));
        scheduler.ops.clear();
        scheduler.onOp = (op) {
          if (op.startsWith('cancel:')) cancelled = true;
        };

        await run(const [], isCancelled: () => cancelled);

        expect(
          scheduler.writes.where((o) => o.startsWith('cancel:')),
          hasLength(1),
        );
        expect(scheduler.scheduled, hasLength(2));
      },
    );

    test('a call that is never cancelled runs to the end', () async {
      await run([
        reminderEvent('a', startsAtUtc: inHours(5)),
      ], isCancelled: () => false);

      expect(scheduler.scheduled.keys, [reminderIdFor('a')]);
    });

    test('a cancelled call does not block the next one', () async {
      await run([
        reminderEvent('a', startsAtUtc: inHours(5)),
      ], isCancelled: () => true);
      await run([reminderEvent('b', startsAtUtc: inHours(6))]);

      expect(scheduler.scheduled.keys, [reminderIdFor('b')]);
    });
  });
}
