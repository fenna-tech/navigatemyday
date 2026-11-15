import 'package:navigatemyday/data/maps/maps_app_preference.dart';
import 'package:navigatemyday/data/maps/maps_launcher.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

/// Records [openDirections] calls and returns a settable [result].
class FakeMapsLauncher implements MapsLauncher {
  FakeMapsLauncher({this.result = true});

  /// What [openDirections] returns (`false` simulates "could not open").
  bool result;

  /// Calls in order, as `(address, mode)`.
  final List<({String address, TravelMode mode})> calls = [];

  /// The `app` argument of each call, parallel to [calls]; null when the
  /// caller passed none (Settings S-R30).
  final List<MapsAppPreference?> apps = [];

  @override
  Future<bool> openDirections({
    required String address,
    required TravelMode mode,
    MapsAppPreference? app,
  }) async {
    calls.add((address: address, mode: mode));
    apps.add(app);
    return result;
  }
}
