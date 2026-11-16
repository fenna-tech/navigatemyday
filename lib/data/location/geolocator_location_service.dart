import 'package:geolocator/geolocator.dart';

import 'package:navigatemyday/data/http/single_flight.dart';
import 'package:navigatemyday/data/location/geolocator_platform_api.dart';
import 'package:navigatemyday/data/location/location_service.dart';

/// [LocationService] backed by `geolocator`. Reads the permission without
/// prompting; caches the last fix for [cacheDuration]; concurrent calls share
/// one lookup.
class GeolocatorLocationService implements LocationService {
  GeolocatorLocationService({
    this._api = const GeolocatorPlatformApi(),
    DateTime Function()? now,
    this.cacheDuration = const Duration(minutes: 2),
  }) : _now = now ?? DateTime.now;

  final GeolocatorPlatformApi _api;
  final DateTime Function() _now;
  final Duration cacheDuration;

  final SingleFlight<GeoPosition?> _flight = SingleFlight<GeoPosition?>();
  GeoPosition? _cached;
  DateTime? _cachedAt;

  @override
  Future<GeoPosition?> currentPosition() {
    final cached = _cached;
    final at = _cachedAt;
    if (cached != null && at != null && _now().difference(at) < cacheDuration) {
      return Future.value(cached);
    }
    return _flight.run(_lookup);
  }

  Future<GeoPosition?> _lookup() async {
    try {
      final permission = await _api.checkPermission();
      final granted =
          permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
      if (!granted) return null;
      if (!await _api.isLocationServiceEnabled()) return null;

      Position? position;
      try {
        position = await _api.getCurrentPosition(
          const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 10),
          ),
        );
      } catch (_) {
        try {
          position = await _api.getLastKnownPosition();
        } catch (_) {
          position = null;
        }
      }
      if (position == null) return null;
      final fix = GeoPosition(
        latitude: position.latitude,
        longitude: position.longitude,
        timestamp: position.timestamp.toUtc(),
      );
      _cached = fix;
      _cachedAt = _now();
      return fix;
    } catch (_) {
      return null;
    }
  }
}
