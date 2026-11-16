import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/announce/current_area_resolver.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder_provider.dart';
import 'package:navigatemyday/data/location/location_service_provider.dart';

// Hand-written (not `@riverpod`) per build.yaml.

/// The [CurrentAreaResolver]; kept for the session so its cache survives.
final currentAreaResolverProvider = Provider<CurrentAreaResolver>(
  (ref) => CurrentAreaResolver(
    ref.watch(locationServiceProvider),
    ref.watch(addressGeocoderProvider),
  ),
);
