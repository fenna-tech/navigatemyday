import 'package:navigatemyday/data/geocoding/geo_point.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

export 'package:navigatemyday/data/geocoding/geo_point.dart';

/// Travel minutes between two coordinates for one platform routing engine
/// (Apple MapKit on iOS, the fenna.tech ORS proxy on Android).
///
/// Never throws. Returns null when there is no estimate (unsupported mode,
/// no route, network or upstream failure, rate limited).
abstract interface class RouteTimeSource {
  Future<int?> minutes({
    required GeoPoint from,
    required GeoPoint to,
    required TravelMode mode,
  });
}
