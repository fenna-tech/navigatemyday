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
    DateTime Function()? now,
  }) : _fromText = placemarksFromText ?? _defaultFromText,
       _fromCoordinates = placemarksFromCoordinates ?? _defaultFromCoordinates,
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
  final DateTime Function() _now;

  // Insertion-ordered; re-inserted on hit so the first key is least recent.
  final LinkedHashMap<String, _Entry> _cache = LinkedHashMap();

  static Future<List<geo.Placemark>> _defaultFromText(String text) =>
      geo.Geocoding().placemarkFromAddress(text);

  static Future<List<geo.Placemark>> _defaultFromCoordinates(
    double lat,
    double lng,
  ) => geo.Geocoding().placemarkFromCoordinates(lat, lng);

  @override
  Future<GeocodedAddress?> forward(String text) {
    final key = 't:${text.trim().toLowerCase()}';
    if (text.trim().isEmpty) return Future<GeocodedAddress?>.value();
    return _lookup(key, () => _fromText(text.trim()));
  }

  @override
  Future<GeocodedAddress?> reverse(double lat, double lng) {
    final key = 'c:${lat.toStringAsFixed(4)},${lng.toStringAsFixed(4)}';
    return _lookup(key, () => _fromCoordinates(lat, lng));
  }

  Future<GeocodedAddress?> _lookup(
    String key,
    Future<List<geo.Placemark>> Function() fetch,
  ) async {
    final hit = _cache.remove(key);
    if (hit != null) {
      final expired =
          hit.address == null && _now().difference(hit.at) > missTtl;
      if (!expired) {
        _cache[key] = hit;
        return hit.address;
      }
    }
    GeocodedAddress? result;
    try {
      final placemarks = await fetch().timeout(timeout);
      result = placemarks.isEmpty ? null : _map(placemarks.first);
    } on Object catch (e) {
      debugPrint('Geocoder lookup failed: ${e.runtimeType}');
      return null; // Not cached: the failure may be transient (offline).
    }
    _cache[key] = _Entry(result, _now());
    while (_cache.length > maxEntries) {
      _cache.remove(_cache.keys.first);
    }
    return result;
  }
}

class _Entry {
  _Entry(this.address, this.at);
  final GeocodedAddress? address;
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
