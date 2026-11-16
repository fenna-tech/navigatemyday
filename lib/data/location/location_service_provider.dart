import 'package:flutter/foundation.dart';
import 'package:riverpod/riverpod.dart' show Provider;

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/data/fakes/fake_location_service.dart';
import 'package:navigatemyday/data/location/location_service.dart';

/// The real position service, wired at the app root by
/// `locationLiveOverrides()` (`location_live_overrides.dart`): `geolocator`
/// cannot be imported from a file a Riverpod generator input reaches (see
/// `build.yaml`). Null (the default) means no position. Dev and prod only.
final liveLocationServiceProvider = Provider<LocationService?>((ref) => null);

/// Picks the [LocationService] for [flavor]: a fixed position in the demo
/// flavor; otherwise [live], or one that never has a position.
@visibleForTesting
LocationService locationServiceForFlavor(
  AppFlavor flavor, {
  LocationService? live,
}) {
  if (flavor == AppFlavor.demo) return FakeLocationService();
  return live ?? const NoLocationService();
}

/// The [LocationService] for the current flavor. Kept for the session.
///
/// A plain `Provider` rather than codegen: `build.yaml` does not list this
/// file as a Riverpod generator input (PM may add it and convert).
final locationServiceProvider = Provider<LocationService>(
  (ref) => locationServiceForFlavor(
    ref.watch(appFlavorProvider),
    live: ref.watch(liveLocationServiceProvider),
  ),
);
