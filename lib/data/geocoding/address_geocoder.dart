import 'package:navigatemyday/data/geocoding/geo_point.dart';
import 'package:navigatemyday/data/geocoding/models/geocoded_address.dart';

export 'package:navigatemyday/data/geocoding/geo_point.dart';
export 'package:navigatemyday/data/geocoding/models/geocoded_address.dart';

/// Looks up structured address parts with the phone's own geocoder.
///
/// Implementations never throw and never block longer than their budget: a
/// failure, a timeout or "nothing found" is `null`, and callers fall back to
/// rules on the raw text.
abstract interface class AddressGeocoder {
  /// Forward lookup: free-form address [text] to its parts.
  Future<GeocodedAddress?> forward(String text);

  /// Reverse lookup: coordinates to the address there.
  Future<GeocodedAddress?> reverse(double lat, double lng);

  /// Forward lookup: free-form address [text] to its coordinates, or null when
  /// nothing is found or the lookup fails. Never throws.
  Future<GeoPoint?> coordinates(String text);
}
