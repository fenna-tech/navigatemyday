import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/calendars/apple/eventkit_channel.dart';
import 'package:navigatemyday/data/calendars/apple/models/eventkit_models.dart';
import 'package:navigatemyday/data/calendars/calendar_live_overrides.dart';
import 'package:navigatemyday/data/fakes/fake_eventkit_api.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/permissions/eventkit_permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service_provider.dart';
import 'package:navigatemyday/data/permissions/unknown_permission_service.dart';
import 'package:flutter/foundation.dart' show TargetPlatform;

import '../../support/override_utils.dart';

void main() {
  late FakeEventKitApi api;
  late EventKitPermissionService service;

  setUp(() {
    api = FakeEventKitApi(status: EventKitAuthStatus.notDetermined);
    service = EventKitPermissionService(api: api);
  });

  tearDown(() => service.dispose());

  group('calendar status', () {
    test('maps every EventKit status', () async {
      final expected = {
        EventKitAuthStatus.fullAccess: CalendarPermissionState.fullAccess,
        EventKitAuthStatus.writeOnly: CalendarPermissionState.writeOnly,
        EventKitAuthStatus.denied: CalendarPermissionState.denied,
        EventKitAuthStatus.restricted: CalendarPermissionState.denied,
        EventKitAuthStatus.notDetermined: CalendarPermissionState.notDetermined,
      };
      for (final entry in expected.entries) {
        api.status = entry.key;
        expect(
          await service.calendarStatus(),
          entry.value,
          reason: '${entry.key}',
        );
      }
    });

    test('reading never prompts', () async {
      await service.calendarStatus();
      expect(api.calls, ['authorizationStatus']);
    });

    test('a failing channel is notDetermined, never granted', () async {
      api.failures['authorizationStatus'] = const EventKitException(
        EventKitErrorCode.unavailable,
      );
      expect(
        await service.calendarStatus(),
        CalendarPermissionState.notDetermined,
      );
    });
  });

  group('requestCalendar', () {
    test('asks EventKit and returns the result', () async {
      api.requestResult = EventKitAuthStatus.fullAccess;
      expect(
        await service.requestCalendar(),
        CalendarPermissionState.fullAccess,
      );
      expect(api.calls, ['requestFullAccess']);
    });

    test('a refusal is denied', () async {
      api.requestResult = EventKitAuthStatus.denied;
      expect(await service.requestCalendar(), CalendarPermissionState.denied);
    });

    test('add-events-only is reported as such', () async {
      api.requestResult = EventKitAuthStatus.writeOnly;
      expect(
        await service.requestCalendar(),
        CalendarPermissionState.writeOnly,
      );
    });

    test('a failing channel is denied', () async {
      api.failures['requestFullAccess'] = const EventKitException(
        EventKitErrorCode.failed,
      );
      expect(await service.requestCalendar(), CalendarPermissionState.denied);
    });

    test('emits on changes when the state changed', () async {
      var emitted = 0;
      final sub = service.changes.listen((_) => emitted++);
      addTearDown(sub.cancel);
      await service.calendarStatus(); // baseline: notDetermined
      api.requestResult = EventKitAuthStatus.fullAccess;
      await service.requestCalendar();
      expect(emitted, 1);
      await service.requestCalendar(); // unchanged
      expect(emitted, 1);
    });
  });

  group('onAppResumed', () {
    test('emits only when the OS state changed', () async {
      var emitted = 0;
      final sub = service.changes.listen((_) => emitted++);
      addTearDown(sub.cancel);

      await service.calendarStatus();
      await service.onAppResumed();
      expect(emitted, 0);

      api.status = EventKitAuthStatus.fullAccess; // changed in iOS Settings
      await service.onAppResumed();
      expect(emitted, 1);
      await service.onAppResumed();
      expect(emitted, 1);
    });

    test('a failing channel emits nothing', () async {
      var emitted = 0;
      final sub = service.changes.listen((_) => emitted++);
      addTearDown(sub.cancel);
      api.failures['authorizationStatus'] = const EventKitException(
        EventKitErrorCode.failed,
      );
      await service.onAppResumed();
      expect(emitted, 0);
    });
  });

  group('not yet real', () {
    test('location and notifications stay unknown', () async {
      expect(await service.locationStatus(), AppPermissionStatus.notDetermined);
      expect(await service.requestLocation(), AppPermissionStatus.denied);
      expect(
        await service.notificationsStatus(),
        AppPermissionStatus.notDetermined,
      );
      expect(await service.requestNotifications(), AppPermissionStatus.denied);
    });
  });

  group('openAppSettings', () {
    test('opens through the injected opener', () async {
      final opener = EventKitPermissionService(
        api: api,
        openSettings: () async => true,
      );
      addTearDown(opener.dispose);
      expect(await opener.openAppSettings(), isTrue);
    });

    test('an opener that throws is false', () async {
      final opener = EventKitPermissionService(
        api: api,
        openSettings: () async => throw StateError('no'),
      );
      addTearDown(opener.dispose);
      expect(await opener.openAppSettings(), isFalse);
    });
  });

  group('provider binding', () {
    test('unwired dev and prod (and non-iOS) keep the unknown service', () {
      for (final flavor in [AppFlavor.dev, AppFlavor.prod]) {
        expect(
          permissionServiceForFlavor(flavor),
          isA<UnknownPermissionService>(),
        );
      }
      final container = ProviderContainer(retry: noProviderRetry);
      addTearDown(container.dispose);
      expect(
        container.read(permissionServiceProvider),
        isA<UnknownPermissionService>(),
      );
    });

    test('demo binds the fake even when a live service is given', () {
      final service = permissionServiceForFlavor(
        AppFlavor.demo,
        live: () => throw StateError('not for demo'),
      );
      expect(service, isA<FakePermissionService>());
      (service as FakePermissionService).dispose();
    });

    test('the iOS live override binds the EventKit service', () async {
      final fake = FakeEventKitApi(status: EventKitAuthStatus.fullAccess);
      final container = ProviderContainer(
        overrides: calendarLiveOverrides(
          platform: TargetPlatform.iOS,
          eventKit: fake,
        ),
        retry: noProviderRetry,
      );
      addTearDown(container.dispose);

      final service = container.read(permissionServiceProvider);

      expect(service, isA<EventKitPermissionService>());
      expect(
        await service.calendarStatus(),
        CalendarPermissionState.fullAccess,
      );
    });

    test('other platforms keep the unknown service', () {
      final container = ProviderContainer(
        overrides: calendarLiveOverrides(platform: TargetPlatform.android),
        retry: noProviderRetry,
      );
      addTearDown(container.dispose);
      expect(
        container.read(permissionServiceProvider),
        isA<UnknownPermissionService>(),
      );
    });

    test('the demo flavor keeps the fake whatever is wired', () {
      final container = ProviderContainer(
        overrides: dedupeOverrides([
          ...calendarLiveOverrides(
            platform: TargetPlatform.iOS,
            eventKit: FakeEventKitApi(),
          ),
          appFlavorProvider.overrideWithValue(AppFlavor.demo),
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
