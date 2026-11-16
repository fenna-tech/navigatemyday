// Leave-by planner rules RM-2 to RM-6 (pure), including DST and time zones.
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/notifications/reminder_payload.dart';
import 'package:navigatemyday/data/notifications/scheduled_reminder.dart';
import 'package:navigatemyday/data/reminders/reminder_planner.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../fixtures/reminder_fixtures.dart';

/// The event id inside a reminder's versioned payload.
String eventIdOf(ScheduledReminder r) =>
    decodeReminderPayload(r.payload)!.eventId;

void main() {
  final now = DateTime.utc(2026, 11, 15, 12);

  List<ScheduledReminder> plan(
    List<dynamic> events, {
    Map<String, int?>? etas,
    int lead = 10,
    DateTime? at,
  }) => planReminders(
    events: events.cast(),
    etaMinutesByEventId:
        etas ?? {for (final e in events) (e as dynamic).id as String: 20},
    leadMinutes: lead,
    nowUtc: at ?? now,
    copy: reminderCopy,
  );

  group('RM-2 events that never get a reminder', () {
    test('an all-day event is skipped', () {
      final e = reminderEvent(
        'a',
        startsAtUtc: now.add(const Duration(hours: 5)),
        isAllDay: true,
      );
      expect(plan([e], etas: {'a': 5}), isEmpty);
    });

    test('a null location is skipped', () {
      final e = reminderEvent(
        'a',
        startsAtUtc: now.add(const Duration(hours: 5)),
        location: null,
      );
      expect(plan([e]), isEmpty);
    });

    test('an empty and a blank location are skipped', () {
      final empty = reminderEvent(
        'a',
        startsAtUtc: now.add(const Duration(hours: 5)),
        location: '',
      );
      final blank = reminderEvent(
        'b',
        startsAtUtc: now.add(const Duration(hours: 5)),
        location: '  \t ',
      );
      expect(plan([empty, blank]), isEmpty);
    });

    test('an event that already started or starts now is skipped', () {
      final past = reminderEvent(
        'past',
        startsAtUtc: now.subtract(const Duration(minutes: 1)),
      );
      final exactlyNow = reminderEvent('now', startsAtUtc: now);
      expect(plan([past, exactlyNow]), isEmpty);
    });

    test('remindableEvents keeps order and drops the same events', () {
      final keep1 = reminderEvent(
        'k1',
        startsAtUtc: now.add(const Duration(hours: 6)),
      );
      final keep2 = reminderEvent(
        'k2',
        startsAtUtc: now.add(const Duration(hours: 2)),
      );
      final allDay = reminderEvent(
        'ad',
        startsAtUtc: now.add(const Duration(hours: 3)),
        isAllDay: true,
      );
      final noLoc = reminderEvent(
        'nl',
        startsAtUtc: now.add(const Duration(hours: 3)),
        location: ' ',
      );
      expect(remindableEvents([keep1, allDay, keep2, noLoc], nowUtc: now), [
        keep1,
        keep2,
      ]);
    });
  });

  group('RM-3 no estimate', () {
    test('a null ETA is skipped', () {
      final e = reminderEvent(
        'a',
        startsAtUtc: now.add(const Duration(hours: 5)),
      );
      expect(plan([e], etas: {'a': null}), isEmpty);
    });

    test('an event missing from the ETA map is skipped', () {
      final e = reminderEvent(
        'a',
        startsAtUtc: now.add(const Duration(hours: 5)),
      );
      expect(plan([e], etas: {}), isEmpty);
    });

    test('a zero ETA still gets a reminder', () {
      final e = reminderEvent(
        'a',
        startsAtUtc: now.add(const Duration(hours: 5)),
      );
      expect(plan([e], etas: {'a': 0}), hasLength(1));
    });
  });

  group('RM-4 fire time', () {
    test('fireAt is start minus ETA minus lead', () {
      final start = now.add(const Duration(hours: 5));
      final e = reminderEvent('a', startsAtUtc: start);
      final r = plan([e], etas: {'a': 25}, lead: 15).single;
      expect(r.fireAtUtc, start.subtract(const Duration(minutes: 40)));
      expect(r.fireAtUtc.isUtc, isTrue);
    });

    test('fireAt equal to now is skipped (no late alerts)', () {
      final e = reminderEvent(
        'a',
        startsAtUtc: now.add(const Duration(minutes: 30)),
      );
      expect(plan([e], etas: {'a': 20}, lead: 10), isEmpty);
    });

    test('fireAt one second after now is kept', () {
      final e = reminderEvent(
        'a',
        startsAtUtc: now.add(const Duration(minutes: 30, seconds: 1)),
      );
      expect(plan([e], etas: {'a': 20}, lead: 10), hasLength(1));
    });

    test('fireAt in the past is skipped', () {
      final e = reminderEvent(
        'a',
        startsAtUtc: now.add(const Duration(minutes: 20)),
      );
      expect(plan([e], etas: {'a': 20}, lead: 10), isEmpty);
    });

    test('only the late event is dropped when several are planned', () {
      final late = reminderEvent(
        'late',
        startsAtUtc: now.add(const Duration(minutes: 25)),
      );
      final ok = reminderEvent(
        'ok',
        startsAtUtc: now.add(const Duration(hours: 3)),
      );
      expect(plan([late, ok]).map((r) => eventIdOf(r)), ['ok']);
    });
  });

  group('RM-5 window and cap', () {
    test('an event exactly 48 h away is inside the window', () {
      final e = reminderEvent(
        'edge',
        startsAtUtc: now.add(const Duration(hours: 48)),
      );
      expect(plan([e]), hasLength(1));
      expect(remindableEvents([e], nowUtc: now), [e]);
    });

    test('an event one second past 48 h is outside the window', () {
      final e = reminderEvent(
        'far',
        startsAtUtc: now.add(const Duration(hours: 48, seconds: 1)),
      );
      expect(plan([e]), isEmpty);
      expect(remindableEvents([e], nowUtc: now), isEmpty);
    });

    test('more than 32 candidates keep the 32 earliest by fire time', () {
      final events = [
        // Built latest first, so the sort has to reorder them.
        for (var i = 60; i >= 1; i--)
          reminderEvent(
            'e$i',
            startsAtUtc: now.add(Duration(hours: 1, minutes: i)),
          ),
      ];
      final reminders = plan(events);
      expect(kMaxReminders, 32);
      expect(reminders, hasLength(32));
      expect(eventIdOf(reminders.first), 'e1');
      expect(eventIdOf(reminders.last), 'e32');
      expect(reminders.map((r) => eventIdOf(r)), isNot(contains('e33')));
    });

    test('exactly 32 candidates are all kept', () {
      final events = [
        for (var i = 1; i <= 32; i++)
          reminderEvent(
            'e$i',
            startsAtUtc: now.add(Duration(hours: 1, minutes: i)),
          ),
      ];
      expect(plan(events), hasLength(32));
    });

    test('the cap ranks by fire time, not by start time', () {
      // A later event with a long trip fires before an earlier short one.
      final events = [
        for (var i = 1; i <= 32; i++)
          reminderEvent(
            'e$i',
            startsAtUtc: now.add(Duration(hours: 2, minutes: i)),
          ),
        reminderEvent('long', startsAtUtc: now.add(const Duration(hours: 40))),
      ];
      final etas = {
        for (final e in events) e.id: 10,
        'long': 38 * 60 + 5, // fires 1 h 45 min from now, after e5
      };
      final reminders = plan(events, etas: etas);
      expect(reminders, hasLength(32));
      final payloads = reminders.map((r) => eventIdOf(r)).toList();
      // e<i> fires at 1 h 40 min + i; 'long' at 1 h 45 min: after e5.
      expect(payloads.indexOf('long'), 5);
      expect(payloads, isNot(contains('e32')));
    });
  });

  group('RM-6 id and payload', () {
    test('reminderIdFor matches known FNV-1a 32-bit values, 31-bit masked', () {
      expect(reminderIdFor(''), 18652613); // 0x811c9dc5 & 0x7fffffff
      expect(reminderIdFor('a'), 1678518572); // 0xe40c292c -> 0x640c292c
      expect(reminderIdFor('foobar'), 1067252072); // 0xbf9cf968 -> 0x3f9cf968
    });

    test('reminderIdFor is stable and always positive', () {
      for (final id in ['event-1', 'x' * 500, 'café \u{1F600}', '']) {
        expect(reminderIdFor(id), reminderIdFor(id));
        expect(reminderIdFor(id), greaterThanOrEqualTo(0));
        expect(reminderIdFor(id), lessThanOrEqualTo(0x7fffffff));
      }
    });

    test('different event ids get different notification ids', () {
      expect(reminderIdFor('event-1'), isNot(reminderIdFor('event-2')));
    });

    test('the reminder id is reminderIdFor(event id) and the payload is the '
        'event id', () {
      final e = reminderEvent(
        'abc-123',
        startsAtUtc: now.add(const Duration(hours: 5)),
      );
      final r = plan([e]).single;
      expect(r.id, reminderIdFor('abc-123'));
      expect(
        r.payload,
        encodeReminderPayload(eventId: 'abc-123', startsAt: e.startsAt),
      );
      expect(eventIdOf(r), 'abc-123');
    });

    test('the same event twice yields one reminder', () {
      final e = reminderEvent(
        'dup',
        startsAtUtc: now.add(const Duration(hours: 5)),
      );
      expect(plan([e, e]), hasLength(1));
    });
  });

  group('ordering', () {
    test('the result is sorted by fire time, then by event id', () {
      final start = now.add(const Duration(hours: 6));
      final events = [
        reminderEvent('b', startsAtUtc: start),
        reminderEvent('a', startsAtUtc: start),
        reminderEvent('early', startsAtUtc: now.add(const Duration(hours: 3))),
        reminderEvent('late', startsAtUtc: now.add(const Duration(hours: 9))),
      ];
      expect(plan(events).map((r) => eventIdOf(r)), [
        'early',
        'a',
        'b',
        'late',
      ]);
    });
  });

  group('copy', () {
    test('title and body come from the English copy, location trimmed', () {
      final e = reminderEvent(
        'a',
        title: 'Dentist',
        location: '  12 Main St  ',
        startsAtUtc: now.add(const Duration(hours: 5)),
      );
      final r = plan([e], etas: {'a': 25}, lead: 20).single;
      expect(r.title, 'Leave in 20 min for Dentist');
      expect(r.body, '25 min trip to 12 Main St');
    });

    test('the copy uses the lead time and ETA of each event', () {
      final a = reminderEvent(
        'a',
        title: 'A',
        startsAtUtc: now.add(const Duration(hours: 5)),
      );
      final b = reminderEvent(
        'b',
        title: 'B',
        startsAtUtc: now.add(const Duration(hours: 6)),
      );
      final rs = plan([a, b], etas: {'a': 5, 'b': 45}, lead: 5);
      expect(rs[0].body, startsWith('5 min trip'));
      expect(rs[1].body, startsWith('45 min trip'));
      expect(rs[1].title, 'Leave in 5 min for B');
    });
  });

  group('RM-4 across DST and time zones', () {
    setUpAll(tzdata.initializeTimeZones);

    /// The UTC instant of [t] (a zoned time), as the app stores it.
    DateTime utcOf(tz.TZDateTime t) => DateTime.fromMillisecondsSinceEpoch(
      t.millisecondsSinceEpoch,
      isUtc: true,
    );

    ScheduledReminder planFor(
      DateTime start, {
      required int eta,
      required int lead,
      required DateTime at,
    }) {
      final e = reminderEvent('dst', startsAtUtc: start);
      return planReminders(
        events: [e],
        etaMinutesByEventId: {'dst': eta},
        leadMinutes: lead,
        nowUtc: at,
        copy: reminderCopy,
      ).single;
    }

    test('New York spring forward: the 02:30 wall time on 2026-03-08 does '
        'not shift fireAt', () {
      final ny = tz.getLocation('America/New_York');
      // 02:30 does not exist that day; whichever instant the zone database
      // picks, the planner must subtract exactly eta + lead from it.
      final start = utcOf(tz.TZDateTime(ny, 2026, 3, 8, 2, 30));
      final r = planFor(
        start,
        eta: 35,
        lead: 10,
        at: start.subtract(const Duration(days: 1)),
      );
      expect(r.fireAtUtc, start.subtract(const Duration(minutes: 45)));
      expect(start.difference(r.fireAtUtc), const Duration(minutes: 45));
    });

    test('New York spring forward: an event after the gap fires an absolute '
        '90 minutes earlier, on the other side of the offset change', () {
      final ny = tz.getLocation('America/New_York');
      final start = utcOf(tz.TZDateTime(ny, 2026, 3, 8, 3, 30)); // EDT
      expect(start, DateTime.utc(2026, 3, 8, 7, 30));
      final r = planFor(
        start,
        eta: 80,
        lead: 10,
        at: start.subtract(const Duration(days: 1)),
      );
      expect(r.fireAtUtc, DateTime.utc(2026, 3, 8, 6, 0));
      // Wall-clock arithmetic would give 02:00 local (03:00 EDT = 07:00Z).
      final local = tz.TZDateTime.from(r.fireAtUtc, ny);
      expect((local.hour, local.minute), (1, 0));
      expect(local.timeZoneOffset, const Duration(hours: -5)); // EST
    });

    test(
      'New York fall back: the repeated 01:30 hour does not shift fireAt',
      () {
        final ny = tz.getLocation('America/New_York');
        // 2026-11-01 06:30Z is the second 01:30 (EST); 05:30Z the first (EDT).
        final secondOccurrence = DateTime.utc(2026, 11, 1, 6, 30);
        expect(
          tz.TZDateTime.from(secondOccurrence, ny).timeZoneOffset,
          const Duration(hours: -5),
        );
        final r = planFor(
          secondOccurrence,
          eta: 50,
          lead: 10,
          at: secondOccurrence.subtract(const Duration(days: 1)),
        );
        expect(r.fireAtUtc, DateTime.utc(2026, 11, 1, 5, 30));
        // Same wall time, one hour earlier on the clock face: 01:30 EDT.
        final local = tz.TZDateTime.from(r.fireAtUtc, ny);
        expect((local.hour, local.minute), (1, 30));
        expect(local.timeZoneOffset, const Duration(hours: -4)); // EDT
      },
    );

    test('London spring forward: an event at 02:30 BST fires an absolute '
        'duration earlier', () {
      final london = tz.getLocation('Europe/London');
      // 2026-03-29: 01:00 GMT jumps to 02:00 BST.
      final start = utcOf(tz.TZDateTime(london, 2026, 3, 29, 2, 30));
      expect(start, DateTime.utc(2026, 3, 29, 1, 30));
      final r = planFor(
        start,
        eta: 80,
        lead: 10,
        at: start.subtract(const Duration(days: 1)),
      );
      expect(r.fireAtUtc, DateTime.utc(2026, 3, 29, 0, 0));
      final local = tz.TZDateTime.from(r.fireAtUtc, london);
      expect((local.hour, local.minute), (0, 0)); // GMT
    });

    test('the same instant planned from New York and London gives equal '
        'reminders', () {
      final ny = tz.getLocation('America/New_York');
      final london = tz.getLocation('Europe/London');
      final instant = DateTime.utc(2026, 3, 8, 7, 30);
      final fromNy = utcOf(tz.TZDateTime.from(instant, ny));
      final fromLondon = utcOf(tz.TZDateTime.from(instant, london));
      final at = instant.subtract(const Duration(days: 1));
      expect(
        planFor(fromNy, eta: 30, lead: 10, at: at),
        planFor(fromLondon, eta: 30, lead: 10, at: at),
      );
    });

    test('the 48 h window is an absolute duration across a DST change', () {
      final ny = tz.getLocation('America/New_York');
      // "Now" is Saturday 12:00 EST; 48 absolute hours later is Monday
      // 13:00 EDT, not 12:00.
      final at = utcOf(tz.TZDateTime(ny, 2026, 3, 7, 12));
      final edge = reminderEvent(
        'edge',
        startsAtUtc: utcOf(tz.TZDateTime(ny, 2026, 3, 9, 13)),
      );
      final past = reminderEvent(
        'past',
        startsAtUtc: utcOf(tz.TZDateTime(ny, 2026, 3, 9, 13, 1)),
      );
      expect(remindableEvents([edge, past], nowUtc: at), [edge]);
    });
  });
}
