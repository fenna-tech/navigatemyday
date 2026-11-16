import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:geocoding/geocoding.dart' as geo;

import 'package:navigatemyday/data/geocoding/address_geocoder.dart';

/// [AddressGeocoder] on the `geocoding` package (iOS CLGeocoder, Android
/// Geocoder). No API key and no location permission.
///
/// Each call has its own [timeout] (default 3 s); any error or timeout yields
/// `null` and only the exception type is logged, never the address. Results
/// are cached in memory (LRU, [maxEntries]); misses (`null`) are cached for
/// [missTtl] so a bad address is not looked up again on every tap.
class PlatformAddressGeocoder implements AddressGeocoder {
  PlatformAddressGeocoder({
    this.timeout = const Duration(seconds: 3),
    this.missTtl = const Duration(minutes: 10),
    this.maxEntries = 100,
    Future<List<geo.Placemark>> Function(String text)? placemarksFromText,
    Future<List<geo.Placemark>> Function(double lat, double lng)?
    placemarksFromCoordinates,
    Future<List<geo.Location>> Function(String text)? locationsFromText,
    DateTime Function()? now,
  }) : _fromText = placemarksFromText ?? _defaultFromText,
       _fromCoordinates = placemarksFromCoordinates ?? _defaultFromCoordinates,
       _locationsFromText = locationsFromText ?? _defaultLocationsFromText,
       _now = now ?? DateTime.now;

  /// Budget per lookup.
  final Duration timeout;

  /// How long an empty result is remembered.
  final Duration missTtl;

  /// LRU capacity.
  final int maxEntries;
  final Future<List<geo.Placemark>> Function(String text) _fromText;
  final Future<List<geo.Placemark>> Function(double lat, double lng)
  _fromCoordinates;
  final Future<List<geo.Location>> Function(String text) _locationsFromText;
  final DateTime Function() _now;

  // Insertion-ordered; re-inserted on hit so the first key is least recent.
  final LinkedHashMap<String, _Entry<Object>> _cache = LinkedHashMap();

  static Future<List<geo.Placemark>> _defaultFromText(String text) =>
      geo.Geocoding().placemarkFromAddress(text);

  static Future<List<geo.Placemark>> _defaultFromCoordinates(
    double lat,
    double lng,
  ) => geo.Geocoding().placemarkFromCoordinates(lat, lng);

  static Future<List<geo.Location>> _defaultLocationsFromText(String text) =>
      geo.Geocoding().locationFromAddress(text);

  @override
  Future<GeocodedAddress?> forward(String text) {
    final key = 't:${text.trim().toLowerCase()}';
    if (text.trim().isEmpty) return Future<GeocodedAddress?>.value();
    return _lookup<GeocodedAddress>(key, () async {
      final placemarks = await _fromText(text.trim());
      return placemarks.isEmpty ? null : _map(placemarks.first);
    });
  }

  @override
  Future<GeocodedAddress?> reverse(double lat, double lng) {
    final key = 'c:${lat.toStringAsFixed(4)},${lng.toStringAsFixed(4)}';
    return _lookup<GeocodedAddress>(key, () async {
      final placemarks = await _fromCoordinates(lat, lng);
      return placemarks.isEmpty ? null : _map(placemarks.first);
    });
  }

  @override
  Future<GeoPoint?> coordinates(String text) {
    if (text.trim().isEmpty) return Future<GeoPoint?>.value();
    final key = 'll:${text.trim().toLowerCase()}';
    return _lookup<GeoPoint>(key, () async {
      final locations = await _locationsFromText(text.trim());
      if (locations.isEmpty) return null;
      final first = locations.first;
      return (latitude: first.latitude, longitude: first.longitude);
    });
  }

  Future<T?> _lookup<T extends Object>(
    String key,
    Future<T?> Function() fetch,
  ) async {
    final hit = _cache.remove(key);
    if (hit != null) {
      final expired = hit.value == null && _now().difference(hit.at) > missTtl;
      if (!expired) {
        _cache[key] = hit;
        return hit.value as T?;
      }
    }
    T? result;
    try {
      result = await fetch().timeout(timeout);
    } on Object catch (e) {
      debugPrint('Geocoder lookup failed: ${e.runtimeType}');
      return null; // Not cached: the failure may be transient (offline).
    }
    _cache[key] = _Entry<Object>(result, _now());
    while (_cache.length > maxEntries) {
      _cache.remove(_cache.keys.first);
    }
    return result;
  }
}

class _Entry<T extends Object> {
  _Entry(this.value, this.at);
  final T? value;
  final DateTime at;
}

String? _clean(String? s) {
  final t = s?.trim();
  return t == null || t.isEmpty ? null : t;
}

GeocodedAddress _map(geo.Placemark p) => GeocodedAddress(
  // `geocoding` 5 has no sub-premise (unit) field; units come from the text.
  streetNumber: _clean(p.subThoroughfare),
  street: _clean(p.thoroughfare),
  city: _clean(p.locality) ?? _clean(p.subAdministrativeArea),
  province: _clean(p.administrativeArea),
  postalCode: _clean(p.postalCode),
  country: _clean(p.country),
  isoCountryCode: _clean(p.isoCountryCode),
);
