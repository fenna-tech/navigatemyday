import 'package:flutter/services.dart';
import 'package:navigatemyday/data/eta/route_time_source.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

/// iOS route-time source backed by Apple MapKit (`MKDirections`, traffic-aware
/// for driving) over the `nmd/eta` method channel.
///
/// The native side is `ios/Runner/EtaChannel.swift`; keep the two in step.
/// `estimate` takes `{fromLat, fromLng, toLat, toLng, mode}` (`mode` is the
/// [TravelMode] enum name) and returns whole minutes or null.
///
/// Never throws: channel errors, a missing native handler (any non-iOS
/// platform, tests) and results of the wrong type all become null.
class MapKitRouteTimeSource implements RouteTimeSource {
  MapKitRouteTimeSource({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  static const channelName = 'nmd/eta';

  final MethodChannel _channel;

  @override
  Future<int?> minutes({
    required GeoPoint from,
    required GeoPoint to,
    required TravelMode mode,
  }) async {
    try {
      final result = await _channel.invokeMethod<Object?>('estimate', {
        'fromLat': from.latitude,
        'fromLng': from.longitude,
        'toLat': to.latitude,
        'toLng': to.longitude,
        'mode': mode.name,
      });
      return result is int ? result : null;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    } catch (_) {
      return null;
    }
  }
}
