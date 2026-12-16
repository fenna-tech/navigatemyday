import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:navigatemyday/data/maps/maps_app_preference.dart';
import 'package:navigatemyday/data/maps/maps_launcher.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:url_launcher/url_launcher.dart' as ul;

/// Signature of the function that opens [uri] in an external application.
typedef UrlLaunch = Future<bool> Function(Uri uri);

Future<bool> _launchExternal(Uri uri) =>
    ul.launchUrl(uri, mode: ul.LaunchMode.externalApplication);

String _enc(String value) => Uri.encodeComponent(value);

/// Google Maps directions URL (Maps URLs `dir` action). No `origin` (current
/// location). [autoStart] appends `dir_action=navigate`, so Maps starts
/// guidance; off opens the route preview (B11). [placeId] (a Google place
/// id) adds `destination_place_id`, which Maps prefers over the
/// `destination` text, so a business opens as itself; a blank id is left out.
@visibleForTesting
Uri googleDirectionsUri(
  String address,
  TravelMode mode, {
  bool autoStart = false,
  String? placeId,
}) {
  final id = placeId?.trim() ?? '';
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
    query:
        'api=1&destination=${_enc(address)}'
        '${id.isEmpty ? '' : '&destination_place_id=${_enc(id)}'}'
        '&travelmode=$travelMode'
        '${autoStart ? '&dir_action=navigate' : ''}',
  );
}

/// Apple Maps unified directions URL (`/directions`, `destination`, `mode`).
/// Documented for iOS 18.4 and later. Without [autoStart] it appends `start=0`
/// (route preview); with it the `start` parameter is omitted, so Maps starts
/// guidance (B11; to be verified on a device).
@visibleForTesting
Uri appleDirectionsUri(
  String address,
  TravelMode mode, {
  bool autoStart = false,
}) {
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
    query:
        'destination=${_enc(address)}&mode=$modeValue'
        '${autoStart ? '' : '&start=0'}',
  );
}

/// Apple Maps legacy directions URL (`daddr`, `dirflg`) for iOS below 18.4.
/// Legacy has no cycling flag, so cycling omits `dirflg` (Maps default).
/// Legacy has no auto-start option: it always shows the route preview (B11).
@visibleForTesting
Uri appleLegacyDirectionsUri(String address, TravelMode mode) {
  final flag = switch (mode) {
    TravelMode.driving => 'd',
    TravelMode.walking => 'w',
    TravelMode.transit => 'r',
    TravelMode.cycling => null,
  };
  return Uri(
    scheme: 'https',
    host: 'maps.apple.com',
    path: '/',
    query: 'daddr=${_enc(address)}${flag == null ? '' : '&dirflg=$flag'}',
  );
}

/// True when [version] (e.g. `Version 18.4 (Build 22E240)`) is iOS 18.4 or
/// later. Unparseable input is `false`, so callers use the legacy URL.
@visibleForTesting
bool supportsUnifiedMapsUrls(String version) {
  final m = RegExp(r'(\d+)(?:\.(\d+))?').firstMatch(version);
  if (m == null) return false;
  final major = int.parse(m.group(1)!);
  final minor = int.tryParse(m.group(2) ?? '') ?? 0;
  return major > 18 || (major == 18 && minor >= 4);
}

/// Android `geo:` fallback: a search for the address (no travel mode).
@visibleForTesting
Uri geoUri(String address) =>
    Uri(scheme: 'geo', path: '0,0', query: 'q=${_enc(address)}');

/// [MapsLauncher] backed by `url_launcher`. Honors the user's Maps preference
/// where the platform offers it (iOS: Apple Maps or Google Maps); otherwise
/// Apple Maps on iOS and Google Maps elsewhere (H-R24, Settings S-R30, Q1).
/// On Android, falls back to a `geo:` intent when the https link cannot be
/// launched. Never throws.
class UrlMapsLauncher implements MapsLauncher {
  UrlMapsLauncher({
    TargetPlatform? platform,
    UrlLaunch? launch,
    this._osVersion,
  }) : _platform = platform ?? defaultTargetPlatform,
       _launch = launch ?? _launchExternal;

  final TargetPlatform _platform;
  final String? _osVersion;
  final UrlLaunch _launch;

  /// The https directions URL [openDirections] opens first for [address],
  /// [mode] and [app] on this launcher's platform (Apple Maps unified or
  /// legacy form by iOS version, else Google Maps). Pure: nothing is launched.
  /// Returns `null` for a blank address. The Android `geo:` fallback is not
  /// included. [autoStart] reaches the Google and Apple unified forms only;
  /// [googlePlaceId] reaches the Google form only.
  Uri? directionsUri({
    required String address,
    required TravelMode mode,
    MapsAppPreference? app,
    bool autoStart = false,
    String? googlePlaceId,
  }) {
    final trimmed = address.trim();
    if (trimmed.isEmpty) return null;
    final effective = MapsAppPreference.resolve(_platform, app);
    if (effective == MapsAppPreference.appleMaps) {
      return supportsUnifiedMapsUrls(_readOsVersion())
          ? appleDirectionsUri(trimmed, mode, autoStart: autoStart)
          : appleLegacyDirectionsUri(trimmed, mode);
    }
    return googleDirectionsUri(
      trimmed,
      mode,
      autoStart: autoStart,
      placeId: googlePlaceId,
    );
  }

  @override
  Future<bool> openDirections({
    required String address,
    required TravelMode mode,
    MapsAppPreference? app,
    bool autoStart = false,
    String? googlePlaceId,
  }) async {
    final uri = directionsUri(
      address: address,
      mode: mode,
      app: app,
      autoStart: autoStart,
      googlePlaceId: googlePlaceId,
    );
    if (uri == null) return false;
    if (uri.host == 'maps.apple.com') return _tryLaunch(uri);
    if (await _tryLaunch(uri)) return true;
    if (_platform == TargetPlatform.android) {
      return _tryLaunch(geoUri(address.trim()));
    }
    return false;
  }

  /// The injected version, else the real one; unreadable gives `''` (legacy).
  String _readOsVersion() {
    try {
      return _osVersion ?? Platform.operatingSystemVersion;
    } catch (_) {
      return '';
    }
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
