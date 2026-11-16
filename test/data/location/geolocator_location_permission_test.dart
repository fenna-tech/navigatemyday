import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:navigatemyday/data/location/geolocator_location_permission.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';

import '../../fixtures/location_fixtures.dart';

void main() {
  late FakeGeolocator geo;
  late GeolocatorLocationPermission permission;

  setUp(() {
    geo = FakeGeolocator();
    permission = GeolocatorLocationPermission(api: geo.api);
  });

  group('GeolocatorLocationPermission.status mapping', () {
    const expected = {
      LocationPermission.denied: AppPermissionStatus.notDetermined,
      LocationPermission.deniedForever: AppPermissionStatus.denied,
      LocationPermission.whileInUse: AppPermissionStatus.granted,
      LocationPermission.always: AppPermissionStatus.granted,
      LocationPermission.unableToDetermine: AppPermissionStatus.notDetermined,
    };
    for (final entry in expected.entries) {
      test('${entry.key.name} is ${entry.value.name}', () async {
        geo.permission = entry.key;
        expect(await permission.status(), entry.value);
      });
    }

    test('never prompts', () async {
      geo.permission = LocationPermission.denied;
      await permission.status();
      expect(geo.requestCalls, 0);
    });

    test('a throwing check is notDetermined', () async {
      geo.permissionError = StateError('boom');
      expect(await permission.status(), AppPermissionStatus.notDetermined);
    });
  });

  group('GeolocatorLocationPermission.request', () {
    test('prompts when the user has not decided (denied)', () async {
      geo.permission = LocationPermission.denied;
      geo.afterRequest = LocationPermission.whileInUse;
      expect(await permission.request(), AppPermissionStatus.granted);
      expect(geo.requestCalls, 1);
    });

    test('a refusal at the prompt is denied, not notDetermined', () async {
      geo.permission = LocationPermission.denied;
      geo.afterRequest = LocationPermission.denied;
      expect(await permission.request(), AppPermissionStatus.denied);
    });

    test('a refusal with "do not ask again" is denied', () async {
      geo.permission = LocationPermission.denied;
      geo.afterRequest = LocationPermission.deniedForever;
      expect(await permission.request(), AppPermissionStatus.denied);
    });

    test('while-in-use or always at the prompt is granted', () async {
      geo.permission = LocationPermission.denied;
      geo.afterRequest = LocationPermission.always;
      expect(await permission.request(), AppPermissionStatus.granted);
    });

    for (final already in [
      LocationPermission.whileInUse,
      LocationPermission.always,
      LocationPermission.deniedForever,
      LocationPermission.unableToDetermine,
    ]) {
      test('does not prompt when already ${already.name}', () async {
        geo.permission = already;
        await permission.request();
        expect(geo.requestCalls, 0);
      });
    }

    test('already granted stays granted', () async {
      geo.permission = LocationPermission.whileInUse;
      expect(await permission.request(), AppPermissionStatus.granted);
    });

    test('already deniedForever stays denied', () async {
      geo.permission = LocationPermission.deniedForever;
      expect(await permission.request(), AppPermissionStatus.denied);
    });

    test('a throwing check gives denied', () async {
      geo.permissionError = StateError('boom');
      expect(await permission.request(), AppPermissionStatus.denied);
    });

    test('a throwing prompt gives denied', () async {
      geo.permission = LocationPermission.denied;
      geo.requestError = StateError('boom');
      expect(await permission.request(), AppPermissionStatus.denied);
    });
  });

  group('GeolocatorLocationPermission.openAppSettings', () {
    test('passes the result through', () async {
      geo.settingsOpened = true;
      expect(await permission.openAppSettings(), isTrue);
      geo.settingsOpened = false;
      expect(await permission.openAppSettings(), isFalse);
    });

    test('a throwing call is false', () async {
      geo.settingsError = StateError('boom');
      expect(await permission.openAppSettings(), isFalse);
    });
  });
}
