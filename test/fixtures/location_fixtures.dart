// A scripted stand-in for the `geolocator` plugin calls (through the
// injectable `GeolocatorPlatformApi`), for the location tests (M13).
import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:navigatemyday/data/location/geolocator_platform_api.dart';
import 'package:navigatemyday/data/location/location_permission_source.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';

/// A `geolocator` [Position] at the given point (default Vancouver-ish).
Position fakePosition({
  double latitude = 49.26,
  double longitude = -123.11,
  DateTime? timestamp,
}) => Position(
  latitude: latitude,
  longitude: longitude,
  timestamp: timestamp ?? DateTime.utc(2026, 11, 16, 12),
  accuracy: 10,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

/// Settable answers and call counters for every [GeolocatorPlatformApi] call.
class FakeGeolocator {
  LocationPermission permission = LocationPermission.whileInUse;

  /// What `requestPermission` changes the permission to.
  LocationPermission afterRequest = LocationPermission.whileInUse;
  bool serviceEnabled = true;
  bool settingsOpened = true;

  Position fix = fakePosition();
  Position? lastKnown;

  Object? permissionError;
  Object? requestError;
  Object? serviceError;
  Object? fixError;
  Object? lastKnownError;
  Object? settingsError;

  /// When set, `getCurrentPosition` waits for it.
  Completer<Position>? manualFix;

  int permissionCalls = 0;
  int requestCalls = 0;
  int positionCalls = 0;
  int lastKnownCalls = 0;
  int settingsCalls = 0;
  final List<LocationSettings> settingsSeen = [];

  late final GeolocatorPlatformApi api = GeolocatorPlatformApi(
    checkPermission: () async {
      permissionCalls++;
      final error = permissionError;
      if (error != null) throw error;
      return permission;
    },
    requestPermission: () async {
      requestCalls++;
      final error = requestError;
      if (error != null) throw error;
      permission = afterRequest;
      return permission;
    },
    isLocationServiceEnabled: () async {
      final error = serviceError;
      if (error != null) throw error;
      return serviceEnabled;
    },
    getCurrentPosition: (settings) async {
      positionCalls++;
      settingsSeen.add(settings);
      final manual = manualFix;
      if (manual != null) return manual.future;
      final error = fixError;
      if (error != null) throw error;
      return fix;
    },
    getLastKnownPosition: () async {
      lastKnownCalls++;
      final error = lastKnownError;
      if (error != null) throw error;
      return lastKnown;
    },
    openAppSettings: () async {
      settingsCalls++;
      final error = settingsError;
      if (error != null) throw error;
      return settingsOpened;
    },
  );
}

/// [LocationPermissionSource] with a settable status and call counters.
class FakeLocationPermissionSource implements LocationPermissionSource {
  FakeLocationPermissionSource({
    this.current = AppPermissionStatus.notDetermined,
    this.afterRequest = AppPermissionStatus.granted,
  });

  /// What [status] returns now.
  AppPermissionStatus current;

  /// What [request] ends with (and sets [current] to).
  AppPermissionStatus afterRequest;

  bool settingsResult = true;
  int statusCalls = 0;
  int requestCalls = 0;
  int settingsCalls = 0;

  @override
  Future<AppPermissionStatus> status() async {
    statusCalls++;
    return current;
  }

  @override
  Future<AppPermissionStatus> request() async {
    requestCalls++;
    current = afterRequest;
    return current;
  }

  @override
  Future<bool> openAppSettings() async {
    settingsCalls++;
    return settingsResult;
  }
}
