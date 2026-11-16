import 'package:navigatemyday/data/location/geo_position.dart';

export 'package:navigatemyday/data/location/geo_position.dart';

/// The device's current position, foreground only.
///
/// Never throws and never shows an OS prompt (the prompt belongs to
/// onboarding and Settings). Returns null when location permission is not
/// granted, location services are off, or no fix arrives in time.
abstract interface class LocationService {
  Future<GeoPosition?> currentPosition();
}

/// A [LocationService] that never has a position (no plugin wired).
class NoLocationService implements LocationService {
  const NoLocationService();

  @override
  Future<GeoPosition?> currentPosition() async => null;
}
