import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/geocoding/address_geocoder.dart';
import 'package:navigatemyday/data/geocoding/platform_address_geocoder.dart';

// Hand-written (not `@riverpod`) on purpose: the implementation imports the
// `geocoding` plugin (and Flutter), which crashes riverpod_generator's analyzer
// (see build.yaml).

/// The [AddressGeocoder]. Holds the in-memory lookup cache for the app's
/// lifetime. Tests override it with `FakeAddressGeocoder`.
final addressGeocoderProvider = Provider<AddressGeocoder>(
  (ref) => PlatformAddressGeocoder(),
);
