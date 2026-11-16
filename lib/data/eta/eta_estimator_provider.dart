import 'package:flutter/foundation.dart';
import 'package:riverpod/riverpod.dart' show Provider, Ref;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/eta/caching_eta_estimator.dart';
import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/eta/no_eta_estimator.dart';
import 'package:navigatemyday/data/eta/route_time_source.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';
import 'package:navigatemyday/data/location/location_service.dart';
import 'package:navigatemyday/data/location/location_service_provider.dart';

part 'eta_estimator_provider.g.dart';

// This file is a Riverpod generator input, so it must not reach plugin code
// (see `build.yaml`). The platform route source and the geocoder are wired in
// by `etaLiveOverrides()` (`eta_live_overrides.dart`) through the plain
// providers below.

/// The platform route-time source (MapKit on iOS, the ORS proxy on Android),
/// wired at the app root by `etaLiveOverrides()`. Null (the default) means no
/// route source: no estimates.
final liveRouteTimeSourceProvider = Provider<RouteTimeSource?>((ref) => null);

/// The app's [AddressGeocoder] as seen by the ETA estimator, wired at the app
/// root by `etaLiveOverrides()` (`addressGeocoderProvider` imports the
/// `geocoding` plugin, which a generator input must not reach). Null (the
/// default) means no estimates.
final liveEtaGeocoderProvider = Provider<AddressGeocoder?>((ref) => null);

/// Picks the [EtaEstimator] for [flavor]: the fixed table in the demo flavor;
/// otherwise the caching estimator over [source] when [source], [location]
/// and [geocoder] are all present, else no estimates (R43, D9).
@visibleForTesting
EtaEstimator etaEstimatorForFlavor(
  AppFlavor flavor, {
  RouteTimeSource? source,
  LocationService? location,
  AddressGeocoder? geocoder,
}) {
  if (flavor == AppFlavor.demo) {
    return const FixedEtaEstimator();
  }
  if (source == null || location == null || geocoder == null) {
    return const NoEtaEstimator();
  }
  return CachingEtaEstimator(
    source: source,
    location: location,
    geocoder: geocoder,
  );
}

/// The [EtaEstimator] used by Events for the current flavor. Tests override
/// it (usually with `FixedEtaEstimator`).
@Riverpod(keepAlive: true)
EtaEstimator etaEstimator(Ref ref) => etaEstimatorForFlavor(
  AppEnv.flavor,
  source: ref.watch(liveRouteTimeSourceProvider),
  location: ref.watch(locationServiceProvider),
  geocoder: ref.watch(liveEtaGeocoderProvider),
);
