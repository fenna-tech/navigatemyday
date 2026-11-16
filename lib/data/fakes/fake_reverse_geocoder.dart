import 'package:navigatemyday/data/geocoding/address_geocoder.dart';

/// [AddressGeocoder] with canned results, for tests and the demo profile.
///
/// [forwardResults] is keyed by trimmed lowercase text; [reverseResults] by
/// `'lat,lng'` rounded to 4 decimals (see [coordinateKey]). Unknown input
/// yields `null`. Set [delay] to simulate a slow lookup and [throwOnLookup] to
/// simulate a failing one (real geocoders never throw; this lets tests check
/// callers stay safe anyway).
class FakeAddressGeocoder implements AddressGeocoder {
  FakeAddressGeocoder({
    Map<String, GeocodedAddress> forwardResults = const {},
    Map<String, GeocodedAddress> reverseResults = const {},
    this.delay,
    this.throwOnLookup = false,
  }) : forwardResults = {...forwardResults},
       reverseResults = {...reverseResults};

  final Map<String, GeocodedAddress> forwardResults;
  final Map<String, GeocodedAddress> reverseResults;
  Duration? delay;
  bool throwOnLookup;

  /// Texts passed to [forward], in order.
  final List<String> forwardCalls = [];

  /// Coordinates passed to [reverse], in order.
  final List<({double lat, double lng})> reverseCalls = [];

  /// The [reverseResults] key for a coordinate pair.
  static String coordinateKey(double lat, double lng) =>
      '${lat.toStringAsFixed(4)},${lng.toStringAsFixed(4)}';

  @override
  Future<GeocodedAddress?> forward(String text) async {
    forwardCalls.add(text);
    if (delay != null) await Future<void>.delayed(delay!);
    if (throwOnLookup) throw StateError('fake geocoder failure');
    return forwardResults[text.trim().toLowerCase()];
  }

  @override
  Future<GeocodedAddress?> reverse(double lat, double lng) async {
    reverseCalls.add((lat: lat, lng: lng));
    if (delay != null) await Future<void>.delayed(delay!);
    if (throwOnLookup) throw StateError('fake geocoder failure');
    return reverseResults[coordinateKey(lat, lng)];
  }
}
