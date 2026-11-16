// Fakes and sample data for the live ETA tests (M13): a scripted route source,
// a hand-moved clock and a geocoder that finds every address.
import 'dart:async';
import 'dart:math' as math;

import 'package:navigatemyday/data/eta/route_time_source.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

/// A fixed "now" for ETA tests.
final DateTime etaNow = DateTime.utc(2026, 11, 16, 12);

/// Clock a test moves by hand.
class EtaTestClock {
  EtaTestClock([DateTime? start]) : current = start ?? etaNow;

  DateTime current;

  DateTime call() => current;

  void advance(Duration by) => current = current.add(by);
}

/// Origin text and its same-cell / other-cell neighbours (~500 m cells at this
/// latitude; the three same-cell points sit well inside one cell).
const String etaOrigin = '49.2590, -123.1000';
const String etaOriginSameCellA = '49.2593, -123.0990';
const String etaOriginSameCellB = '49.2600, -123.1010';
const String etaOriginOtherCellNorth = '49.2690, -123.1000';
const String etaOriginOtherCellWest = '49.2590, -123.1200';

/// A destination given as plain coordinates (no geocoding needed).
const String etaDestination = '49.3000, -123.0000';

/// One `RouteTimeSource.minutes` call.
class RouteCall {
  RouteCall(this.from, this.to, this.mode);

  final GeoPoint from;
  final GeoPoint to;
  final TravelMode mode;
}

/// [RouteTimeSource] that records calls and answers [answer], throws [error],
/// or (with [manual]) waits until the test completes each call.
class FakeRouteTimeSource implements RouteTimeSource {
  FakeRouteTimeSource({this.answer = 20});

  int? answer;
  Object? error;
  bool manual = false;

  final List<RouteCall> calls = [];

  /// Calls started in manual mode and not yet completed, in start order.
  final List<Completer<int?>> pending = [];

  int _running = 0;

  /// Most calls that were in flight at the same moment.
  int maxRunning = 0;

  @override
  Future<int?> minutes({
    required GeoPoint from,
    required GeoPoint to,
    required TravelMode mode,
  }) async {
    calls.add(RouteCall(from, to, mode));
    _running++;
    maxRunning = math.max(maxRunning, _running);
    try {
      if (manual) {
        final completer = Completer<int?>();
        pending.add(completer);
        return await completer.future;
      }
      final failure = error;
      if (failure != null) throw failure;
      return answer;
    } finally {
      _running--;
    }
  }
}

/// [AddressGeocoder] that finds every text at [point] and counts lookups.
class ConstantGeocoder implements AddressGeocoder {
  ConstantGeocoder([this.point = (latitude: 49.3, longitude: -123.0)]);

  final GeoPoint point;
  final List<String> coordinateCalls = [];

  @override
  Future<GeoPoint?> coordinates(String text) async {
    coordinateCalls.add(text);
    return point;
  }

  @override
  Future<GeocodedAddress?> forward(String text) async => null;

  @override
  Future<GeocodedAddress?> reverse(double lat, double lng) async => null;
}

/// Lets queued microtasks and zero-delay timers run.
Future<void> etaSettle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}
