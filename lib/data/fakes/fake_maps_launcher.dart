import 'package:navigatemyday/data/maps/maps_launcher.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

/// Records [openDirections] calls and returns a settable [result].
class FakeMapsLauncher implements MapsLauncher {
  FakeMapsLauncher({this.result = true});

  /// What [openDirections] returns (`false` simulates "could not open").
  bool result;

  /// Calls in order, as `(address, mode)`.
  final List<({String address, TravelMode mode})> calls = [];

  @override
  Future<bool> openDirections({
    required String address,
    required TravelMode mode,
  }) async {
    calls.add((address: address, mode: mode));
    return result;
  }
}
