import 'package:flutter/foundation.dart';
import 'package:navigatemyday/data/maps/maps_launcher.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:url_launcher/url_launcher.dart' as ul;

/// Signature of the function that opens [uri] in an external application.
typedef UrlLaunch = Future<bool> Function(Uri uri);

Future<bool> _launchExternal(Uri uri) =>
    ul.launchUrl(uri, mode: ul.LaunchMode.externalApplication);

String _enc(String value) => Uri.encodeComponent(value);

/// Google Maps directions URL (Maps URLs `dir` action). No `origin` (current
/// location) and no `dir_action=navigate` (no auto-start).
@visibleForTesting
Uri googleDirectionsUri(String address, TravelMode mode) {
  final travelMode = switch (mode) {
    TravelMode.driving => 'driving',
    TravelMode.walking => 'walking',
    TravelMode.transit => 'transit',
    TravelMode.cycling => 'bicycling',
  };
  return Uri(
    scheme: 'https',
    host: 'www.google.com',
    path: '/maps/dir/',
    query: 'api=1&destination=${_enc(address)}&travelmode=$travelMode',
  );
}

/// Apple Maps unified directions URL (`/directions`, `destination`, `mode`).
@visibleForTesting
Uri appleDirectionsUri(String address, TravelMode mode) {
  final modeValue = switch (mode) {
    TravelMode.driving => 'driving',
    TravelMode.walking => 'walking',
    TravelMode.transit => 'transit',
    TravelMode.cycling => 'cycling',
  };
  return Uri(
    scheme: 'https',
    host: 'maps.apple.com',
    path: '/directions',
    query: 'destination=${_enc(address)}&mode=$modeValue',
  );
}

/// Android `geo:` fallback: a search for the address (no travel mode).
@visibleForTesting
Uri geoUri(String address) =>
    Uri(scheme: 'geo', path: '0,0', query: 'q=${_enc(address)}');

/// [MapsLauncher] backed by `url_launcher`: Apple Maps on iOS, Google Maps
/// elsewhere (H-R24). On Android, falls back to a `geo:` intent when the https
/// link cannot be launched. Never throws.
class UrlMapsLauncher implements MapsLauncher {
  UrlMapsLauncher({TargetPlatform? platform, UrlLaunch? launch})
    : _platform = platform ?? defaultTargetPlatform,
      _launch = launch ?? _launchExternal;

  final TargetPlatform _platform;
  final UrlLaunch _launch;

  @override
  Future<bool> openDirections({
    required String address,
    required TravelMode mode,
  }) async {
    final trimmed = address.trim();
    if (trimmed.isEmpty) return false;

    if (_platform == TargetPlatform.iOS) {
      return _tryLaunch(appleDirectionsUri(trimmed, mode));
    }
    if (await _tryLaunch(googleDirectionsUri(trimmed, mode))) return true;
    if (_platform == TargetPlatform.android) {
      return _tryLaunch(geoUri(trimmed));
    }
    return false;
  }

  Future<bool> _tryLaunch(Uri uri) async {
    try {
      return await _launch(uri);
    } catch (_) {
      // PlatformException etc. must not reach the UI (H-R26).
      return false;
    }
  }
}
