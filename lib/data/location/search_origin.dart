import 'package:navigatemyday/data/geocoding/geo_point.dart';
import 'package:navigatemyday/data/location/location_service.dart';

/// The user's position as a [GeoPoint] for biasing address search (P-R59),
/// or null when there is none. Never prompts and never throws: no
/// permission, location off or no fix all give null, and search then runs
/// without a bias.
Future<GeoPoint?> searchOriginFrom(LocationService location) async {
  try {
    final position = await location.currentPosition();
    if (position == null) return null;
    return (latitude: position.latitude, longitude: position.longitude);
  } on Object {
    return null;
  }
}
