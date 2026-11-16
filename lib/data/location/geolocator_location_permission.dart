import 'package:geolocator/geolocator.dart';

import 'package:navigatemyday/data/location/geolocator_platform_api.dart';
import 'package:navigatemyday/data/location/location_permission_source.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';

/// Foreground location permission through `geolocator`, as an
/// [AppPermissionStatus]. Never throws.
class GeolocatorLocationPermission implements LocationPermissionSource {
  GeolocatorLocationPermission({this._api = const GeolocatorPlatformApi()});

  final GeolocatorPlatformApi _api;

  @override
  Future<AppPermissionStatus> status() async {
    try {
      return _map(await _api.checkPermission());
    } catch (_) {
      return AppPermissionStatus.notDetermined;
    }
  }

  @override
  Future<AppPermissionStatus> request() async {
    try {
      var permission = await _api.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await _api.requestPermission();
      }
      final result = _map(permission);
      // After a request, a plain `denied` means the user refused.
      return result == AppPermissionStatus.notDetermined &&
              permission == LocationPermission.denied
          ? AppPermissionStatus.denied
          : result;
    } catch (_) {
      return AppPermissionStatus.denied;
    }
  }

  @override
  Future<bool> openAppSettings() async {
    try {
      return await _api.openAppSettings();
    } catch (_) {
      return false;
    }
  }

  static AppPermissionStatus _map(LocationPermission permission) =>
      switch (permission) {
        LocationPermission.denied => AppPermissionStatus.notDetermined,
        LocationPermission.deniedForever => AppPermissionStatus.denied,
        LocationPermission.whileInUse ||
        LocationPermission.always => AppPermissionStatus.granted,
        LocationPermission.unableToDetermine =>
          AppPermissionStatus.notDetermined,
      };
}
