import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/eta/route_time_source.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';
import 'package:navigatemyday/data/geocoding/coordinates.dart';
import 'package:navigatemyday/data/location/location_service.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

/// [EtaEstimator] over a platform [RouteTimeSource]: resolves the origin
/// (current position or an address) and the destination to coordinates, then
/// asks the source, with caching so screens can ask freely.
///
/// Rules (as the Swift app's `TravelEstimator`, M13):
/// - Results are reused for [resultTtl] (10 min) per (destination, mode,
///   ~500 m origin cell). Within [soonWindow] (30 min) of the event start,
///   or after it, only [soonTtl] (2 min). An unknown result (null) is
///   remembered [soonTtl] too, so a failing proxy is not hammered.
/// - Destination coordinates are cached [geocodeTtl] (24 h); a failed lookup
///   only [geocodeMissTtl] (2 min): the geocoder returns null for "not found"
///   and for transient failures (timeout, offline, rate limit) alike, so a
///   long miss would hide the leave-by for an hour (B9).
/// - Identical in-flight requests (and identical geocodes) share one future.
/// - At most [maxConcurrent] `source.minutes` calls run at once; the rest
///   wait in FIFO order.
/// - At most one geocoder call runs at a time (Apple rate-limits geocoding);
///   the rest wait in FIFO order. Coordinate texts never take the slot.
///
/// Never throws: any error is a null estimate. No address or coordinate is
/// logged.
class CachingEtaEstimator implements EtaEstimator {
  CachingEtaEstimator({
    required this._source,
    required this._location,
    required this._geocoder,
    DateTime Function()? now,
    this.maxConcurrent = 3,
    this.sourceTimeout = const Duration(seconds: 15),
  }) : _now = now ?? DateTime.now;

  static const Duration resultTtl = Duration(minutes: 10);
  static const Duration soonTtl = Duration(minutes: 2);
  static const Duration soonWindow = Duration(minutes: 30);
  static const Duration geocodeTtl = Duration(hours: 24);
  static const Duration geocodeMissTtl = Duration(minutes: 2);

  /// Size of an origin cell in degrees of latitude (~500 m).
  static const double _cellDegrees = 0.0045;
  static const int _maxEntries = 256;

  final RouteTimeSource _source;
  final LocationService _location;
  final AddressGeocoder _geocoder;
  final DateTime Function() _now;

  /// Most `source.minutes` calls in flight at once.
  final int maxConcurrent;

  /// Longest one `source.minutes` call may take; a timeout is a null estimate.
  final Duration sourceTimeout;

  final LinkedHashMap<_Key, _Timed<int?>> _results = LinkedHashMap();
  final Map<_Key, Future<int?>> _resultsInFlight = {};
  final LinkedHashMap<String, _Timed<GeoPoint?>> _points = LinkedHashMap();
  final Map<String, Future<GeoPoint?>> _pointsInFlight = {};

  int _running = 0;
  final Queue<Completer<void>> _waiting = Queue();

  bool _geocoding = false;
  final Queue<Completer<void>> _geocodeWaiting = Queue();

  @override
  Future<int?> estimateMinutes({
    String? origin,
    required String destination,
    required TravelMode mode,
    DateTime? eventStart,
  }) async {
    try {
      final destinationKey = destination.trim().toLowerCase();
      if (destinationKey.isEmpty) return null;

      final GeoPoint? from;
      if (origin == null) {
        final position = await _location.currentPosition();
        from = position == null
            ? null
            : (latitude: position.latitude, longitude: position.longitude);
      } else {
        from = await _resolve(origin);
      }
      if (from == null) return null;

      final key = (
        destinationKey,
        mode,
        _latCell(from.latitude),
        _lngCell(from.latitude, from.longitude),
      );

      final hit = _results[key];
      if (hit != null && _fresh(hit, _resultTtl(hit.value, eventStart))) {
        return hit.value;
      }

      final running = _resultsInFlight[key];
      if (running != null) return await running;

      final future = _compute(key, from, destination.trim(), mode);
      _resultsInFlight[key] = future;
      try {
        return await future;
      } finally {
        _resultsInFlight.remove(key);
      }
    } on Object {
      return null;
    }
  }

  Future<int?> _compute(
    _Key key,
    GeoPoint from,
    String destination,
    TravelMode mode,
  ) async {
    try {
      final to = await _resolve(destination);
      if (to == null) return null;
      await _acquire();
      int? minutes;
      try {
        minutes = await _source
            .minutes(from: from, to: to, mode: mode)
            .timeout(sourceTimeout);
      } on TimeoutException {
        minutes = null;
      } finally {
        _release();
      }
      _put(_results, key, _Timed(minutes, _now()));
      return minutes;
    } on Object {
      return null;
    }
  }

  Duration _resultTtl(int? value, DateTime? eventStart) {
    if (value == null) return soonTtl;
    if (eventStart != null && eventStart.difference(_now()) <= soonWindow) {
      return soonTtl;
    }
    return resultTtl;
  }

  bool _fresh(_Timed<Object?> entry, Duration ttl) =>
      _now().difference(entry.at) < ttl;

  /// Coordinates for [text]: a plain "lat, lng" pair is used as is, anything
  /// else goes through the geocoder (cached, single-flight).
  Future<GeoPoint?> _resolve(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final pair = parseCoordinates(trimmed);
    if (pair != null) return (latitude: pair.lat, longitude: pair.lng);

    final key = trimmed.toLowerCase();
    final hit = _points[key];
    if (hit != null &&
        _fresh(hit, hit.value == null ? geocodeMissTtl : geocodeTtl)) {
      return hit.value;
    }
    final running = _pointsInFlight[key];
    if (running != null) return running;

    final future = _geocode(key, trimmed);
    _pointsInFlight[key] = future;
    try {
      return await future;
    } finally {
      _pointsInFlight.remove(key);
    }
  }

  Future<GeoPoint?> _geocode(String key, String text) async {
    GeoPoint? point;
    try {
      await _acquireGeocode();
      try {
        point = await _geocoder.coordinates(text);
      } finally {
        _releaseGeocode();
      }
    } on Object {
      // A thrown lookup is treated as transient: not cached.
      return null;
    }
    _put(_points, key, _Timed(point, _now()));
    return point;
  }

  Future<void> _acquireGeocode() {
    if (!_geocoding) {
      _geocoding = true;
      return Future<void>.value();
    }
    final waiter = Completer<void>();
    _geocodeWaiting.add(waiter);
    return waiter.future;
  }

  void _releaseGeocode() {
    if (_geocodeWaiting.isNotEmpty) {
      // The slot passes straight to the next waiter (FIFO).
      _geocodeWaiting.removeFirst().complete();
    } else {
      _geocoding = false;
    }
  }

  Future<void> _acquire() {
    if (_running < maxConcurrent) {
      _running++;
      return Future<void>.value();
    }
    final waiter = Completer<void>();
    _waiting.add(waiter);
    return waiter.future;
  }

  void _release() {
    if (_waiting.isNotEmpty) {
      // The permit passes straight to the next waiter (FIFO).
      _waiting.removeFirst().complete();
    } else {
      _running--;
    }
  }

  void _put<K, V>(LinkedHashMap<K, V> map, K key, V value) {
    map.remove(key);
    map[key] = value;
    while (map.length > _maxEntries) {
      map.remove(map.keys.first);
    }
  }

  static int _latCell(double lat) => (lat / _cellDegrees).floor();

  static int _lngCell(double lat, double lng) {
    final cosLat = math.max(math.cos(lat * math.pi / 180), 0.01);
    return (lng / (_cellDegrees / cosLat)).floor();
  }
}

typedef _Key = (String, TravelMode, int, int);

class _Timed<T> {
  const _Timed(this.value, this.at);
  final T value;
  final DateTime at;
}
