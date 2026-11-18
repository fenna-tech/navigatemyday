// The notification scheduler contract as the fakes honour it, the no-op
// scheduler, flavor wiring and the ScheduledReminder value. The real
// `LocalNotificationScheduler` needs the platform plugin and is covered on
// device.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/fakes/fake_notification_scheduler.dart';
import 'package:navigatemyday/data/notifications/no_notification_scheduler.dart';
import 'package:navigatemyday/data/notifications/notification_scheduler_provider.dart';
import 'package:navigatemyday/data/notifications/scheduled_reminder.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';

ScheduledReminder reminder(
  int id, {
  Duration fromNow = const Duration(hours: 2),
  String title = 'Leave in 10 min for A',
}) => ScheduledReminder(
  id: id,
  title: title,
  body: '20 min trip to 12 Main St',
  fireAtUtc: DateTime.now().toUtc().add(fromNow),
  payload: 'event-$id',
);

void main() {
  group('FakeNotificationScheduler', () {
    late FakeNotificationScheduler scheduler;

    setUp(() => scheduler = FakeNotificationScheduler());

    test('schedule stores the reminder and lists its id as pending', () async {
      await scheduler.schedule(reminder(1));
      await scheduler.schedule(reminder(2));

      expect(await scheduler.pendingIds(), {1, 2});
    });

    test('schedule with an existing id replaces it', () async {
      await scheduler.schedule(reminder(1, title: 'first'));
      await scheduler.schedule(reminder(1, title: 'second'));

      expect(scheduler.scheduled, hasLength(1));
      expect(scheduler.scheduled[1]!.title, 'second');
    });

    test('schedule skips a reminder that is not in the future', () async {
      await scheduler.schedule(
        reminder(1, fromNow: const Duration(seconds: -1)),
      );

      expect(await scheduler.pendingIds(), isEmpty);
    });

    test('cancel removes one id; cancelAll removes all', () async {
      await scheduler.schedule(reminder(1));
      await scheduler.schedule(reminder(2));
      await scheduler.schedule(reminder(3));

      await scheduler.cancel(2);
      expect(await scheduler.pendingIds(), {1, 3});
      await scheduler.cancelAll();
      expect(await scheduler.pendingIds(), isEmpty);
    });

    test('cancel of an unknown id is harmless', () async {
      await expectLater(scheduler.cancel(99), completes);
    });

    test('status is granted by default and never prompts', () async {
      expect(await scheduler.status(), AppPermissionStatus.granted);
      expect(scheduler.requestCalls, 0);
    });

    test('request stores and returns the scripted result', () async {
      final refusing = FakeNotificationScheduler(
        permission: AppPermissionStatus.notDetermined,
        requestResult: AppPermissionStatus.denied,
      );

      expect(await refusing.request(), AppPermissionStatus.denied);
      expect(await refusing.status(), AppPermissionStatus.denied);
      expect(refusing.requestCalls, 1);
    });

    test('takeLaunchPayload returns the payload once', () async {
      scheduler.launchPayload = 'event-7';

      expect(await scheduler.takeLaunchPayload(), 'event-7');
      expect(await scheduler.takeLaunchPayload(), isNull);
    });

    test('the tap handler registered by initialize receives taps', () async {
      final taps = <String>[];
      await scheduler.initialize(onTap: taps.add);

      scheduler.simulateTap('event-3');

      expect(taps, ['event-3']);
    });

    test('initialize without a handler keeps the earlier one', () async {
      final taps = <String>[];
      await scheduler.initialize(onTap: taps.add);
      await scheduler.initialize();

      scheduler.simulateTap('event-3');

      expect(taps, ['event-3']);
    });
  });

  group('NoNotificationScheduler', () {
    const scheduler = NoNotificationScheduler();

    test('permission is denied and a request does not change that', () async {
      expect(await scheduler.status(), AppPermissionStatus.denied);
      expect(await scheduler.request(), AppPermissionStatus.denied);
    });

    test('every call is a no-op', () async {
      await scheduler.initialize(onTap: (_) {});
      await scheduler.schedule(reminder(1));
      await scheduler.cancel(1);
      await scheduler.cancelAll();

      expect(await scheduler.pendingIds(), isEmpty);
      expect(await scheduler.takeLaunchPayload(), isNull);
    });
  });

  group('notificationSchedulerProvider', () {
    ProviderContainer containerFor(
      AppFlavor flavor, {
      List<Override> extra = const [],
    }) {
      final c = ProviderContainer(
        overrides: [appFlavorProvider.overrideWithValue(flavor), ...extra],
        retry: noProviderRetry,
      );
      addTearDown(c.dispose);
      return c;
    }

    test('demo uses the in-memory fake', () {
      final c = containerFor(AppFlavor.demo);

      expect(
        c.read(notificationSchedulerProvider),
        isA<FakeNotificationScheduler>(),
      );
    });

    test('demo ignores a live scheduler', () {
      final live = FakeNotificationScheduler();
      final c = containerFor(
        AppFlavor.demo,
        extra: [liveNotificationSchedulerProvider.overrideWithValue(live)],
      );

      expect(c.read(notificationSchedulerProvider), isNot(same(live)));
    });

    for (final flavor in [AppFlavor.dev, AppFlavor.prod]) {
      test('${flavor.name} without a live scheduler is the no-op one', () {
        final c = containerFor(flavor);

        expect(
          c.read(notificationSchedulerProvider),
          isA<NoNotificationScheduler>(),
        );
      });

      test('${flavor.name} uses the live scheduler when wired', () {
        final live = FakeNotificationScheduler();
        final c = containerFor(
          flavor,
          extra: [liveNotificationSchedulerProvider.overrideWithValue(live)],
        );

        expect(c.read(notificationSchedulerProvider), same(live));
      });
    }
  });

  group('ScheduledReminder', () {
    ScheduledReminder make({DateTime? at}) => ScheduledReminder(
      id: 1,
      title: 't',
      body: 'b',
      fireAtUtc: at ?? DateTime.utc(2026, 11, 15, 12),
      payload: 'p',
    );

    test('equal fields are equal', () {
      expect(make(), make());
      expect(make().hashCode, make().hashCode);
    });

    test('a different field is not equal', () {
      expect(
        make(),
        isNot(
          make(
            at: DateTime.utc(2026, 11, 15, 12).add(const Duration(minutes: 1)),
          ),
        ),
      );
    });

    test('a local (non-UTC) fire time is rejected', () {
      expect(
        () => make(at: DateTime(2026, 11, 15, 12)),
        throwsA(isA<AssertionError>()),
      );
    });
  });
}
