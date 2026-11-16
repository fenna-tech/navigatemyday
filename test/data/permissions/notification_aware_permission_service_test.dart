import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/fakes/fake_notification_scheduler.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/permissions/location_aware_permission_service.dart';
import 'package:navigatemyday/data/permissions/notification_aware_permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service_provider.dart';
import 'package:navigatemyday/data/permissions/unknown_permission_service.dart';

import '../../fixtures/location_fixtures.dart';

void main() {
  late FakePermissionService inner;
  late FakeNotificationScheduler scheduler;
  late int changes;

  NotificationAwarePermissionService build(PermissionService base) {
    final s = NotificationAwarePermissionService(
      inner: base,
      notifications: scheduler,
    );
    addTearDown(s.dispose);
    s.changes.listen((_) => changes++);
    return s;
  }

  setUp(() {
    inner = FakePermissionService.undecided();
    scheduler = FakeNotificationScheduler(
      permission: AppPermissionStatus.notDetermined,
      requestResult: AppPermissionStatus.granted,
    );
    changes = 0;
  });

  group('delegation', () {
    test(
      'notificationsStatus reads the scheduler, not the inner service',
      () async {
        final service = build(inner);
        inner.notifications = AppPermissionStatus.granted;
        scheduler.permission = AppPermissionStatus.denied;

        expect(await service.notificationsStatus(), AppPermissionStatus.denied);
      },
    );

    test('requestNotifications asks the scheduler only', () async {
      final service = build(inner);

      expect(await service.requestNotifications(), AppPermissionStatus.granted);
      expect(scheduler.requestCalls, 1);
      expect(inner.requests, isEmpty);
    });

    test('a refused request returns the refusal', () async {
      scheduler.requestResult = AppPermissionStatus.denied;
      final service = build(inner);

      expect(await service.requestNotifications(), AppPermissionStatus.denied);
    });

    test('calendar and location come from the inner service', () async {
      final service = build(inner);
      inner.calendar = CalendarPermissionState.denied;
      inner.location = AppPermissionStatus.granted;
      inner.calendarRequestResult = CalendarPermissionState.fullAccess;
      inner.locationRequestResult = AppPermissionStatus.denied;

      expect(await service.calendarStatus(), CalendarPermissionState.denied);
      expect(await service.locationStatus(), AppPermissionStatus.granted);
      expect(
        await service.requestCalendar(),
        CalendarPermissionState.fullAccess,
      );
      expect(await service.requestLocation(), AppPermissionStatus.denied);
      expect(inner.requests, [
        FakePermissionRequest.calendar,
        FakePermissionRequest.location,
      ]);
      expect(scheduler.requestCalls, 0);
    });

    test('openAppSettings is the inner service\'s', () async {
      final service = build(inner);
      inner.openSettingsResult = false;
      expect(await service.openAppSettings(), isFalse);
      inner.openSettingsResult = true;
      expect(await service.openAppSettings(), isTrue);
      expect(inner.openSettingsCalls, 2);
    });
  });

  group('changes', () {
    test('onAppResumed emits when the status changed while away', () async {
      final service = build(const UnknownPermissionService());
      await service.notificationsStatus(); // notDetermined

      scheduler.permission = AppPermissionStatus.granted; // changed in Settings
      await service.onAppResumed();

      expect(changes, 1);
    });

    test('onAppResumed is silent when the status did not change', () async {
      final service = build(const UnknownPermissionService());
      await service.notificationsStatus();

      await service.onAppResumed();
      await service.onAppResumed();

      expect(changes, 0);
    });

    test('onAppResumed emits nothing until the status was read once', () async {
      final service = build(const UnknownPermissionService());

      scheduler.permission = AppPermissionStatus.granted;
      await service.onAppResumed();

      expect(changes, 0);
    });

    test(
      'onAppResumed tracks the latest status: a change back emits again',
      () async {
        final service = build(const UnknownPermissionService());
        await service.notificationsStatus();

        scheduler.permission = AppPermissionStatus.granted;
        await service.onAppResumed();
        await service.onAppResumed(); // unchanged since
        scheduler.permission = AppPermissionStatus.denied;
        await service.onAppResumed();

        expect(changes, 2);
      },
    );

    test('onAppResumed also resumes the inner service', () async {
      final service = build(inner);

      await service.onAppResumed();

      expect(inner.resumeCalls, 1);
    });

    test('requestNotifications emits when it changed the status', () async {
      final service = build(const UnknownPermissionService());
      await service.notificationsStatus(); // notDetermined

      await service.requestNotifications(); // -> granted

      expect(changes, 1);
    });

    test(
      'requestNotifications is silent when the status stays as read',
      () async {
        scheduler.requestResult = AppPermissionStatus.denied;
        scheduler.permission = AppPermissionStatus.denied;
        final service = build(const UnknownPermissionService());
        await service.notificationsStatus(); // denied

        await service.requestNotifications(); // still denied

        expect(changes, 0);
      },
    );

    test('a repeated identical request emits once', () async {
      final service = build(const UnknownPermissionService());

      await service.requestNotifications();
      await service.requestNotifications();

      expect(changes, 1);
    });

    test('forwards the inner service\'s own changes', () {
      build(inner);

      inner.calendar = CalendarPermissionState.fullAccess;
      expect(changes, 1);
      inner.location = AppPermissionStatus.granted;
      expect(changes, 2);
    });

    test('dispose stops the stream and ignores later inner changes', () async {
      final service = build(inner);

      service.dispose();
      inner.calendar = CalendarPermissionState.denied;

      expect(changes, 0);
      await expectLater(service.changes, emitsDone);
    });
  });

  group('permissionServiceForFlavor with a notification scheduler', () {
    test('demo stays the fake and ignores the scheduler', () {
      final s = permissionServiceForFlavor(
        AppFlavor.demo,
        notifications: scheduler,
      );
      expect(s, isA<FakePermissionService>());
    });

    for (final flavor in [AppFlavor.dev, AppFlavor.prod]) {
      test('${flavor.name} wraps the live service', () {
        final s = permissionServiceForFlavor(
          flavor,
          live: () => inner,
          notifications: scheduler,
        );
        addTearDown((s as NotificationAwarePermissionService).dispose);
        expect(s.inner, same(inner));
      });

      test('${flavor.name} without a scheduler is not wrapped', () {
        final s = permissionServiceForFlavor(flavor, live: () => inner);
        expect(s, same(inner));
      });

      test(
        '${flavor.name} wraps the location layer, notifications outermost',
        () {
          final s = permissionServiceForFlavor(
            flavor,
            live: () => inner,
            location: FakeLocationPermissionSource(),
            notifications: scheduler,
          );
          addTearDown((s as NotificationAwarePermissionService).dispose);
          expect(s.inner, isA<LocationAwarePermissionService>());
          addTearDown((s.inner as LocationAwarePermissionService).dispose);
        },
      );
    }
  });
}
