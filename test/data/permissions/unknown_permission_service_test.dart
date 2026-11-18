import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service_provider.dart';
import 'package:navigatemyday/data/permissions/unknown_permission_service.dart';

void main() {
  const service = UnknownPermissionService();

  group('Q18: the conservative service for dev and prod', () {
    test('calendar is notDetermined', () async {
      expect(
        await service.calendarStatus(),
        CalendarPermissionState.notDetermined,
      );
    });

    test('location and notifications are not granted', () async {
      expect((await service.locationStatus()).isGranted, isFalse);
      expect((await service.notificationsStatus()).isGranted, isFalse);
      expect(await service.locationStatus(), AppPermissionStatus.notDetermined);
    });

    test('every request returns denied', () async {
      expect(await service.requestCalendar(), CalendarPermissionState.denied);
      expect(await service.requestLocation(), AppPermissionStatus.denied);
      expect(await service.requestNotifications(), AppPermissionStatus.denied);
    });

    test('a request does not change the reported status', () async {
      await service.requestCalendar();
      expect(
        await service.calendarStatus(),
        CalendarPermissionState.notDetermined,
      );
    });

    test('the OS settings cannot be opened', () async {
      expect(await service.openAppSettings(), isFalse);
    });

    test('resume does nothing and emits nothing', () async {
      await service.onAppResumed();
      expect(await service.changes.isEmpty, isTrue);
    });
  });

  group('provider binding', () {
    test('demo binds the fake, dev and prod the unknown service', () {
      expect(
        permissionServiceForFlavor(AppFlavor.demo),
        isA<FakePermissionService>(),
      );
      expect(
        permissionServiceForFlavor(AppFlavor.dev),
        isA<UnknownPermissionService>(),
      );
      expect(
        permissionServiceForFlavor(AppFlavor.prod),
        isA<UnknownPermissionService>(),
      );
    });

    test('the provider follows the current flavor (dev in tests)', () {
      final container = ProviderContainer(retry: noProviderRetry);
      addTearDown(container.dispose);
      expect(
        container.read(permissionServiceProvider),
        isA<UnknownPermissionService>(),
      );
    });

    test('the demo fake grants everything, like the legacy defaults', () async {
      final fake = permissionServiceForFlavor(AppFlavor.demo);
      expect(await fake.calendarStatus(), CalendarPermissionState.fullAccess);
      expect((await fake.locationStatus()).isGranted, isTrue);
      expect((await fake.notificationsStatus()).isGranted, isTrue);
    });
  });
}
