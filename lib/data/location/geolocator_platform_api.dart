import 'package:geolocator/geolocator.dart';

/// The `Geolocator` static calls the data layer uses, as injectable function
/// fields so tests can fake them.
class GeolocatorPlatformApi {
  const GeolocatorPlatformApi({
    this.checkPermission = Geolocator.checkPermission,
    this.requestPermission = Geolocator.requestPermission,
    this.isLocationServiceEnabled = Geolocator.isLocationServiceEnabled,
    this.getCurrentPosition = _getCurrentPosition,
    this.getLastKnownPosition = _getLastKnownPosition,
    this.openAppSettings = Geolocator.openAppSettings,
  });

  final Future<LocationPermission> Function() checkPermission;
  final Future<LocationPermission> Function() requestPermission;
  final Future<bool> Function() isLocationServiceEnabled;
  final Future<Position> Function(LocationSettings settings) getCurrentPosition;
  final Future<Position?> Function() getLastKnownPosition;
  final Future<bool> Function() openAppSettings;

  static Future<Position> _getCurrentPosition(LocationSettings settings) =>
      Geolocator.getCurrentPosition(locationSettings: settings);

  static Future<Position?> _getLastKnownPosition() =>
      Geolocator.getLastKnownPosition();
}
