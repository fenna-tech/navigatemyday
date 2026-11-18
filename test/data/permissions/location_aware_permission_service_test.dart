import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/permissions/location_aware_permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service_provider.dart';
import 'package:navigatemyday/data/permissions/unknown_permission_service.dart';

import '../../fixtures/location_fixtures.dart';
import '../../support/override_utils.dart';

void main() {
  late FakePermissionService inner;
  late FakeLocationPermissionSource location;
  late LocationAwarePermissionService service;
  late int changes;

  LocationAwarePermissionService build(PermissionService base) {
    final s = LocationAwarePermissionService(inner: base, location: location);
    addTearDown(s.dispose);
    s.changes.listen((_) => changes++);
    return s;
  }

  setUp(() {
    inner = FakePermissionService.undecided();
    location = FakeLocationPermissionSource();
    changes = 0;
    service = build(inner);
  });

  group('LocationAwarePermissionService delegation', () {
    test('calendar and notifications come from the inner service', () async {
      inner.calendar = CalendarPermissionState.denied;
      inner.notifications = AppPermissionStatus.granted;
      expect(await service.calendarStatus(), CalendarPermissionState.denied);
      expect(await service.notificationsStatus(), AppPermissionStatus.granted);

      inner.calendarRequestResult = CalendarPermissionState.fullAccess;
      inner.notificationsRequestResult = AppPermissionStatus.denied;
      expect(
        await service.requestCalendar(),
        CalendarPermissionState.fullAccess,
      );
      expect(await service.requestNotifications(), AppPermissionStatus.denied);
      expect(inner.requests, [
        FakePermissionRequest.calendar,
        FakePermissionRequest.notifications,
      ]);
    });

    test('location comes from the location source, not the inner', () async {
      inner.location = AppPermissionStatus.granted;
      location.current = AppPermissionStatus.denied;
      expect(await service.locationStatus(), AppPermissionStatus.denied);
    });

    test('requestLocation prompts through the source only', () async {
      location.afterRequest = AppPermissionStatus.granted;
      expect(await service.requestLocation(), AppPermissionStatus.granted);
      expect(location.requestCalls, 1);
      expect(inner.requests, isEmpty);
    });
  });

  group('LocationAwarePermissionService.openAppSettings', () {
    test('uses the inner service when it can open settings', () async {
      inner.openSettingsResult = true;
      expect(await service.openAppSettings(), isTrue);
      expect(location.settingsCalls, 0);
    });

    test('falls back to the location source when the inner cannot', () async {
      inner.openSettingsResult = false;
      location.settingsResult = true;
      expect(await service.openAppSettings(), isTrue);
      expect(location.settingsCalls, 1);
    });

    test('is false when neither can', () async {
      inner.openSettingsResult = false;
      location.settingsResult = false;
      expect(await service.openAppSettings(), isFalse);
    });

    test('the unknown inner service falls back to the source', () async {
      location.settingsResult = true;
      final s = build(const UnknownPermissionService());
      expect(await s.openAppSettings(), isTrue);
    });
  });

  group('LocationAwarePermissionService.changes', () {
    test('emits when requestLocation changes the location status', () async {
      await service.locationStatus(); // notDetermined
      location.afterRequest = AppPermissionStatus.granted;
      await service.requestLocation();
      expect(changes, 1);
    });

    test(
      'does not emit when requestLocation leaves the status as it was',
      () async {
        await service.locationStatus();
        location.afterRequest = AppPermissionStatus.notDetermined;
        await service.requestLocation();
        expect(changes, 0);
      },
    );

    test('a repeated identical request emits once', () async {
      location.afterRequest = AppPermissionStatus.denied;
      await service.requestLocation();
      await service.requestLocation();
      expect(changes, 1);
    });

    test(
      'onAppResumed emits when the location status changed meanwhile',
      () async {
        location.current = AppPermissionStatus.denied;
        await service.locationStatus();

        location.current = AppPermissionStatus.granted; // changed in Settings
        await service.onAppResumed();
        expect(changes, inner.resumeCalls + 1); // inner emits on resume too
      },
    );

    test('onAppResumed is silent when location did not change', () async {
      final s = build(const UnknownPermissionService());
      var seen = 0;
      s.changes.listen((_) => seen++);
      location.current = AppPermissionStatus.granted;
      await s.locationStatus();
      await s.onAppResumed();
      expect(seen, 0);
    });

    test('onAppResumed with no earlier read does not emit', () async {
      final s = build(const UnknownPermissionService());
      var seen = 0;
      s.changes.listen((_) => seen++);
      location.current = AppPermissionStatus.granted;
      await s.onAppResumed();
      expect(seen, 0);
    });

    test(
      'onAppResumed re-reads the location status for later changes',
      () async {
        final s = build(const UnknownPermissionService());
        var seen = 0;
        s.changes.listen((_) => seen++);
        location.current = AppPermissionStatus.denied;
        await s.locationStatus();
        location.current = AppPermissionStatus.granted;
        await s.onAppResumed();
        expect(seen, 1);
        await s.onAppResumed(); // unchanged since
        expect(seen, 1);
      },
    );

    test('onAppResumed also resumes the inner service', () async {
      await service.onAppResumed();
      expect(inner.resumeCalls, 1);
    });

    test('merges the inner service\'s own changes', () async {
      inner.calendar = CalendarPermissionState.fullAccess;
      expect(changes, 1);
      inner.notifications = AppPermissionStatus.granted;
      expect(changes, 2);
    });

    test('dispose stops the stream and ignores later inner changes', () async {
      service.dispose();
      inner.calendar = CalendarPermissionState.denied;
      expect(changes, 0);
      await expectLater(service.changes, emitsDone);
    });
  });

  group('permissionServiceForFlavor with a location source', () {
    test('demo stays the fake and ignores the source', () {
      final s = permissionServiceForFlavor(AppFlavor.demo, location: location);
      expect(s, isA<FakePermissionService>());
    });

    for (final flavor in [AppFlavor.dev, AppFlavor.prod]) {
      test('${flavor.name} wraps the live service', () {
        final live = FakePermissionService();
        final s = permissionServiceForFlavor(
          flavor,
          live: () => live,
          location: location,
        );
        expect(s, isA<LocationAwarePermissionService>());
        expect((s as LocationAwarePermissionService).inner, same(live));
        s.dispose();
      });

      test('${flavor.name} wraps the unknown service without a live one', () {
        final s = permissionServiceForFlavor(flavor, location: location);
        expect(s, isA<LocationAwarePermissionService>());
        expect(
          (s as LocationAwarePermissionService).inner,
          isA<UnknownPermissionService>(),
        );
        s.dispose();
      });

      test('${flavor.name} without a source is not wrapped', () {
        final live = FakePermissionService();
        expect(
          permissionServiceForFlavor(flavor, live: () => live),
          same(live),
        );
        expect(
          permissionServiceForFlavor(flavor),
          isA<UnknownPermissionService>(),
        );
      });
    }
  });

  group('permissionServiceProvider with a location source', () {
    test(
      'binds the location-aware service and disposes it with the container',
      () async {
        final container = ProviderContainer(
          overrides: dedupeOverrides([
            appFlavorProvider.overrideWithValue(AppFlavor.prod),
            liveLocationPermissionProvider.overrideWith((ref) => location),
          ]),
          retry: noProviderRetry,
        );
        final s = container.read(permissionServiceProvider);
        expect(s, isA<LocationAwarePermissionService>());
        location.current = AppPermissionStatus.granted;
        expect(await s.locationStatus(), AppPermissionStatus.granted);

        container.dispose();
        await expectLater(s.changes, emitsDone);
      },
    );

    test('demo keeps the fake whatever the source', () {
      final container = ProviderContainer(
        overrides: dedupeOverrides([
          appFlavorProvider.overrideWithValue(AppFlavor.demo),
          liveLocationPermissionProvider.overrideWith((ref) => location),
        ]),
        retry: noProviderRetry,
      );
      addTearDown(container.dispose);
      expect(
        container.read(permissionServiceProvider),
        isA<FakePermissionService>(),
      );
    });
  });
}
