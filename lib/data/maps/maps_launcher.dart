import 'package:navigatemyday/data/maps/maps_app_preference.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

/// Hands a destination off to the device's maps app (Home H-R23, Events R25).
///
/// Implementations never throw: a missing handler or a malformed address is
/// reported as `false` so the UI can show its failure message (H-R26).
abstract interface class MapsLauncher {
  /// Opens directions to [address] using [mode]. The origin is omitted, so the
  /// maps app uses the current location.
  ///
  /// [autoStart] asks the maps app to start guidance instead of showing the
  /// route preview (Settings S-R48, B11). It applies to the Google Maps and
  /// Apple Maps (iOS 18.4+) URLs only; Apple Maps below 18.4 and the Android
  /// `geo:` fallback always preview.
  ///
  /// [app] is the user's Maps preference (Settings S-R30). `null` keeps the
  /// platform default (Apple Maps on iOS, Google Maps elsewhere); a value the
  /// platform cannot open (Apple Maps on Android) also falls back to the
  /// platform default (S-R31).
  ///
  /// [googlePlaceId] is the saved place's Google place id, when it has one.
  /// Google Maps then opens that exact place (`destination_place_id`), with
  /// [address] as the fallback if the id is unknown to it. Apple Maps and the
  /// Android `geo:` fallback use [address] only: Google place ids mean
  /// nothing to them.
  ///
  /// Returns `true` when a maps app (or browser) was launched.
  Future<bool> openDirections({
    required String address,
    required TravelMode mode,
    MapsAppPreference? app,
    bool autoStart = false,
    String? googlePlaceId,
  });
}
