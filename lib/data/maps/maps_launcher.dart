import 'package:navigatemyday/data/travel/travel_mode.dart';

/// Hands a destination off to the device's maps app (Home H-R23, Events R25).
///
/// Implementations never throw: a missing handler or a malformed address is
/// reported as `false` so the UI can show its failure message (H-R26).
abstract interface class MapsLauncher {
  /// Opens directions to [address] using [mode]. The origin is omitted, so the
  /// maps app uses the current location. Does not auto-start navigation.
  ///
  /// Returns `true` when a maps app (or browser) was launched.
  Future<bool> openDirections({
    required String address,
    required TravelMode mode,
  });
}
