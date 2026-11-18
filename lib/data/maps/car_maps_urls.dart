import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:navigatemyday/data/maps/maps_app_preference.dart';
import 'package:navigatemyday/data/maps/url_maps_launcher.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

/// The URLs CarPlay opens for one destination: [carUrl] first, then
/// [carFallbackUrl] (when not null) if the app behind [carUrl] is not
/// installed.
typedef CarUrls = ({String carUrl, String? carFallbackUrl});

/// Builds the CarPlay URLs for an address and the user's maps app; matches
/// [CarMapsUrls.build]. [autoStart] is the auto-start navigation setting.
/// Returns `null` for a blank address (drop the entry).
typedef CarUrlsBuilder = CarUrls? Function(
  String address,
  MapsAppPreference app, {
  bool autoStart,
});

/// CarPlay hand-off URLs (M10): always driving mode, iOS only. Documented in
/// `docs/integrations/maps.md` ("CarPlay hand-off"). Pure: nothing is launched.
///
/// - Google Maps: `comgooglemaps://?daddr=<enc>&directionsmode=driving`, with
///   the Apple Maps driving URL as the fallback (Google Maps may not be
///   installed).
/// - Otherwise: the Apple Maps driving URL, no fallback.
///
/// The auto-start navigation setting (B11, S-R49) applies to the Apple Maps
/// URLs (the Apple `carUrl` and the Apple `carFallbackUrl`): on iOS 18.4+
/// `&start=0` is added iff auto-start is off; the legacy form has no such
/// option. The `comgooglemaps://` URL has no auto-start option and is unchanged.
class CarMapsUrls {
  /// [osVersion] is injectable for tests (see [UrlMapsLauncher]); it decides
  /// between Apple's unified (iOS 18.4+) and legacy URL forms.
  CarMapsUrls({String? osVersion})
    : _launcher = UrlMapsLauncher(
        platform: TargetPlatform.iOS,
        osVersion: osVersion,
      );

  final UrlMapsLauncher _launcher;

  /// The Google Maps iOS URL scheme directions URL (driving).
  static String googleCarUrl(String address) =>
      'comgooglemaps://?daddr=${Uri.encodeComponent(address)}'
      '&directionsmode=driving';

  CarUrls? build(
    String address,
    MapsAppPreference app, {
    bool autoStart = false,
  }) {
    final trimmed = address.trim();
    if (trimmed.isEmpty) return null;
    final apple = _launcher.directionsUri(
      address: trimmed,
      mode: TravelMode.driving,
      app: MapsAppPreference.appleMaps,
      autoStart: autoStart,
    );
    if (apple == null) return null;
    if (app == MapsAppPreference.googleMaps) {
      return (carUrl: googleCarUrl(trimmed), carFallbackUrl: apple.toString());
    }
    return (carUrl: apple.toString(), carFallbackUrl: null);
  }
}
