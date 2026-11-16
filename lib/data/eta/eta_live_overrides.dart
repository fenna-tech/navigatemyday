import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:riverpod/riverpod.dart' show Override;

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/eta/mapkit_route_time_source.dart';
import 'package:navigatemyday/data/eta/ors_route_time_source.dart';
import 'package:navigatemyday/data/eta/route_time_source.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder_provider.dart';
import 'package:navigatemyday/data/http/nmd_dio.dart';
import 'package:navigatemyday/data/storage/device_id_store.dart';
import 'package:navigatemyday/data/storage/secure_store_provider.dart';

// This is the only file that wires the platform route sources and the
// geocoder plugin into the ETA providers. It must not be imported by a file a
// Riverpod generator input reaches (see `build.yaml`): only `main()` and
// tests import it.

/// The platform route-time source of [platform]: Apple MapKit on iOS, the
/// fenna.tech ORS proxy on Android, none elsewhere. [createOrs] builds the
/// Android source lazily (it needs the NMD `Dio`).
RouteTimeSource? liveRouteTimeSourceFor(
  TargetPlatform platform,
  RouteTimeSource Function() createOrs,
) => switch (platform) {
  TargetPlatform.iOS => MapKitRouteTimeSource(),
  TargetPlatform.android => createOrs(),
  _ => null,
};

/// Connects the live ETA pieces. Pass them to the root `ProviderContainer` /
/// `ProviderScope` in `main()`:
///
/// ```dart
/// ProviderContainer(overrides: [..., ...etaLiveOverrides()])
/// ```
///
/// Without them dev and prod have no ETA estimates. The demo flavor ignores
/// them. The Android source gets its own NMD `Dio`: it sends `X-Device-Id`
/// only (no group token, so no token lookup and no 401 restore).
List<Override> etaLiveOverrides() => [
  liveRouteTimeSourceProvider.overrideWith(
    (ref) => liveRouteTimeSourceFor(defaultTargetPlatform, () {
      final deviceIds = DeviceIdStore(ref.watch(secureStoreProvider));
      return OrsRouteTimeSource(
        createNmdDio(
          baseUrl: AppEnv.nmdApiBaseUrl,
          deviceId: deviceIds.get,
          tokenFor: (_) async => null,
          restore: () async {},
        ),
      );
    }),
  ),
  liveEtaGeocoderProvider.overrideWith(
    (ref) => ref.watch(addressGeocoderProvider),
  ),
];
