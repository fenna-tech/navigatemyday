import 'package:navigatemyday/data/travel/travel_mode.dart';

/// A point on Earth in WGS-84 degrees.
typedef GeoPoint = ({double latitude, double longitude});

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
