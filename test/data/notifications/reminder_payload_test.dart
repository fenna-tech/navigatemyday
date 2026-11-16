// The versioned reminder payload `v1|<startsAtMs>|<eventId>` and how the
// scheduler fakes hand it to the tap handler.
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_notification_scheduler.dart';
import 'package:navigatemyday/data/notifications/no_notification_scheduler.dart';
import 'package:navigatemyday/data/notifications/reminder_payload.dart';
import 'package:navigatemyday/data/notifications/scheduled_reminder.dart';

void main() {
  final start = DateTime.utc(2026, 11, 15, 14, 30);

  group('encode and decode', () {
    test('round-trips the event id and the start time', () {
      final decoded = decodeReminderPayload(
        encodeReminderPayload(eventId: 'google:cal:abc', startsAt: start),
      );

      expect(decoded!.eventId, 'google:cal:abc');
      expect(decoded.startsAtMs, start.millisecondsSinceEpoch);
    });

    test('round-trips an event id that contains the separator', () {
      for (final id in ['a|b', 'a|b|c|', '|', '||x', 'v1|1|nested', 'a b|c']) {
        final decoded = decodeReminderPayload(
          encodeReminderPayload(eventId: id, startsAt: start),
        );

        expect(decoded!.eventId, id, reason: id);
        expect(decoded.startsAtMs, start.millisecondsSinceEpoch, reason: id);
      }
    });

    test('a local start time encodes the same UTC milliseconds', () {
      final local = start.toLocal();

      expect(
        encodeReminderPayload(eventId: 'x', startsAt: local),
        encodeReminderPayload(eventId: 'x', startsAt: start),
      );
    });

    test('uses the v1 format', () {
      expect(
        encodeReminderPayload(eventId: 'x', startsAt: start),
        'v1|${start.millisecondsSinceEpoch}|x',
      );
    });

    test('a start before the epoch round-trips', () {
      final early = DateTime.utc(1960);

      final decoded = decodeReminderPayload(
        encodeReminderPayload(eventId: 'x', startsAt: early),
      );

      expect(decoded!.startsAtMs, early.millisecondsSinceEpoch);
    });
  });

  group('an undecodable or old payload passes through as the event id', () {
    for (final payload in [
      'plain-event-id',
      'google:cal:abc',
      '',
      'v1|notanumber|x',
      'v1|123',
      'v1|123|',
      'v1||x',
      'v2|123|x',
      'v1',
    ]) {
      test('"$payload"', () {
        final decoded = decodeReminderPayload(payload);

        expect(decoded!.eventId, payload);
        expect(decoded.startsAtMs, isNull);
      });
    }

    test('null decodes to null', () {
      expect(decodeReminderPayload(null), isNull);
    });
  });

  group('FakeNotificationScheduler', () {
    late FakeNotificationScheduler scheduler;

    setUp(() => scheduler = FakeNotificationScheduler());

    test('simulateTap delivers the bare event id', () async {
      final taps = <String>[];
      await scheduler.initialize(onTap: taps.add);

      scheduler.simulateTap(
        encodeReminderPayload(eventId: 'ev|1', startsAt: start),
      );

      expect(taps, ['ev|1']);
    });

    test('simulateTap passes an old payload through as the event id', () async {
      final taps = <String>[];
      await scheduler.initialize(onTap: taps.add);

      scheduler.simulateTap('old-event-id');

      expect(taps, ['old-event-id']);
    });

    test('takeLaunchPayload delivers the bare event id, once', () async {
      scheduler.launchPayload = encodeReminderPayload(
        eventId: 'ev|1',
        startsAt: start,
      );

      expect(await scheduler.takeLaunchPayload(), 'ev|1');
      expect(await scheduler.takeLaunchPayload(), isNull);
    });

    test('takeLaunchPayload passes an old payload through', () async {
      scheduler.launchPayload = 'old-event-id';

      expect(await scheduler.takeLaunchPayload(), 'old-event-id');
    });

    test('takeLaunchPayload is null when the app was not launched by a '
        'notification', () async {
      expect(await scheduler.takeLaunchPayload(), isNull);
    });

    test(
      'pendingPayloads returns the raw payload of each pending reminder',
      () async {
        final payload = encodeReminderPayload(eventId: 'a', startsAt: start);
        await scheduler.schedule(
          ScheduledReminder(
            id: 7,
            title: 't',
            body: 'b',
            fireAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
            payload: payload,
          ),
        );

        expect(await scheduler.pendingPayloads(), {7: payload});
      },
    );
  });

  test('NoNotificationScheduler has no pending payloads', () async {
    expect(await const NoNotificationScheduler().pendingPayloads(), isEmpty);
  });
}
