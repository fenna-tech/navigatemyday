import 'package:navigatemyday/data/location/location_service.dart';

/// [LocationService] with a settable position. Demo flavor and tests only.
class FakeLocationService implements LocationService {
  FakeLocationService({GeoPosition? position}) : position = position ?? fixed;

  /// Vancouver City Hall.
  static final GeoPosition fixed = GeoPosition(
    latitude: 49.2609,
    longitude: -123.1139,
    timestamp: DateTime.utc(2026, 1, 1),
  );

  /// What [currentPosition] returns; null simulates "no location".
  GeoPosition? position;

  @override
  Future<GeoPosition?> currentPosition() async => position;
}
