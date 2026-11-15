import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';

void main() {
  test('starts granted, like the legacy in-memory defaults', () async {
    final fake = FakePermissionService();
    expect(await fake.calendarStatus(), CalendarPermissionState.fullAccess);
    expect(await fake.locationStatus(), AppPermissionStatus.granted);
    expect(await fake.notificationsStatus(), AppPermissionStatus.granted);
  });

  test('undecided starts with nothing granted', () async {
    final fake = FakePermissionService.undecided();
    expect(await fake.calendarStatus(), CalendarPermissionState.notDetermined);
    expect(await fake.locationStatus(), AppPermissionStatus.notDetermined);
    expect(await fake.notificationsStatus(), AppPermissionStatus.notDetermined);
  });

  test(
    'S-R13: a request stores and returns the result, and is recorded',
    () async {
      final fake = FakePermissionService.undecided();
      expect(await fake.requestLocation(), AppPermissionStatus.granted);
      expect(await fake.locationStatus(), AppPermissionStatus.granted);
      expect(await fake.requestNotifications(), AppPermissionStatus.granted);
      expect(await fake.requestCalendar(), CalendarPermissionState.fullAccess);
      expect(fake.requests, [
        FakePermissionRequest.location,
        FakePermissionRequest.notifications,
        FakePermissionRequest.calendar,
      ]);
    },
  );

  test('Q8: a refused request leaves the status denied', () async {
    final fake = FakePermissionService.undecided()
      ..locationRequestResult = AppPermissionStatus.denied
      ..calendarRequestResult = CalendarPermissionState.denied;
    expect(await fake.requestLocation(), AppPermissionStatus.denied);
    expect(await fake.requestCalendar(), CalendarPermissionState.denied);
    expect(await fake.locationStatus(), AppPermissionStatus.denied);
    expect(await fake.calendarStatus(), CalendarPermissionState.denied);
  });

  test(
    'S-R37: openAppSettings is recorded and returns the set result',
    () async {
      final fake = FakePermissionService();
      expect(await fake.openAppSettings(), isTrue);
      fake.openSettingsResult = false;
      expect(await fake.openAppSettings(), isFalse);
      expect(fake.openSettingsCalls, 2);
    },
  );

  test(
    'S-R37: changing a status emits on changes; the same value does not',
    () async {
      final fake = FakePermissionService();
      var emissions = 0;
      final sub = fake.changes.listen((_) => emissions++);
      addTearDown(sub.cancel);

      fake.calendar = CalendarPermissionState.denied;
      expect(emissions, 1);
      fake.calendar = CalendarPermissionState.denied;
      expect(emissions, 1);
      fake.location = AppPermissionStatus.denied;
      fake.notifications = AppPermissionStatus.denied;
      expect(emissions, 3);
    },
  );

  test(
    'S-R37: the resume hook is counted and emits so listeners re-read',
    () async {
      final fake = FakePermissionService();
      var emissions = 0;
      final sub = fake.changes.listen((_) => emissions++);
      addTearDown(sub.cancel);

      await fake.onAppResumed();
      expect(fake.resumeCalls, 1);
      expect(emissions, 1);
    },
  );

  test(
    'a status set after the user changed it in the OS settings is read',
    () async {
      final fake = FakePermissionService.undecided();
      await fake.openAppSettings();
      fake.calendar = CalendarPermissionState.fullAccess;
      await fake.onAppResumed();
      expect(await fake.calendarStatus(), CalendarPermissionState.fullAccess);
    },
  );

  test('dispose closes the stream and later changes do not throw', () async {
    final fake = FakePermissionService()..dispose();
    expect(
      () => fake.calendar = CalendarPermissionState.denied,
      returnsNormally,
    );
    await fake.onAppResumed();
  });
}
