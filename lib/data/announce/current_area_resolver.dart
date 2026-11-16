import 'dart:async';

import 'package:navigatemyday/data/geocoding/address_geocoder.dart';
import 'package:navigatemyday/data/location/location_service.dart';

/// Longest an announcement waits for the user's area.
const currentAreaBudget = Duration(milliseconds: 1500);

/// How long a resolved area is reused.
const currentAreaTtl = Duration(minutes: 30);

/// The user's current locality, province/state and country, from the device
/// position reverse-geocoded.
///
/// Never prompts for permission and never throws: null when there is no
/// position (no permission, services off, no fix) or no geocoder result.
/// Results are cached for [currentAreaTtl]; concurrent calls share one lookup.
class CurrentAreaResolver {
  CurrentAreaResolver(
    this._location,
    this._geocoder, {
    DateTime Function()? now,
    this._ttl = currentAreaTtl,
    this._missTtl = const Duration(minutes: 1),
  }) : _now = now ?? DateTime.now;

  final LocationService _location;
  final AddressGeocoder _geocoder;
  final DateTime Function() _now;
  final Duration _ttl;
  final Duration _missTtl;

  GeocodedAddress? _cached;
  DateTime? _cachedAt;
  DateTime? _missAt;
  Future<GeocodedAddress?>? _inFlight;

  /// The user's area, or null when unknown.
  Future<GeocodedAddress?> currentArea() {
    final at = _cachedAt;
    if (_cached != null && at != null && _now().difference(at) < _ttl) {
      return Future.value(_cached);
    }
    final missAt = _missAt;
    if (missAt != null && _now().difference(missAt) < _missTtl) {
      return Future.value();
    }
    return _inFlight ??= _resolve().whenComplete(() => _inFlight = null);
  }

  /// [currentArea], but null after [budget]. The lookup keeps running so the
  /// cache is warm for the next call.
  Future<GeocodedAddress?> currentAreaWithin([
    Duration budget = currentAreaBudget,
  ]) async {
    try {
      return await currentArea().timeout(budget);
    } on Object {
      return null;
    }
  }

  Future<GeocodedAddress?> _resolve() async {
    try {
      final position = await _location.currentPosition();
      if (position == null) {
        _missAt = _now();
        return null;
      }
      final found = await _geocoder.reverse(
        position.latitude,
        position.longitude,
      );
      if (found != null) {
        _cached = found;
        _cachedAt = _now();
        _missAt = null;
      } else {
        _missAt = _now();
      }
      return found;
    } on Object {
      return null;
    }
  }
}
