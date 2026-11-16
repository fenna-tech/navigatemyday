import 'package:riverpod/riverpod.dart' show Override;

import 'package:navigatemyday/data/location/geolocator_location_permission.dart';
import 'package:navigatemyday/data/location/geolocator_location_service.dart';
import 'package:navigatemyday/data/location/location_service_provider.dart';
import 'package:navigatemyday/data/permissions/permission_service_provider.dart';

// This is the only file that wires `geolocator` into the providers. It must
// not be imported by a file a Riverpod generator input reaches (see
// `build.yaml`): only `main()` and tests import it.

/// Connects the real foreground location permission and position service.
/// Pass them to the root `ProviderContainer` / `ProviderScope` in `main()`:
///
/// ```dart
/// ProviderContainer(overrides: [..., ...locationLiveOverrides()])
/// ```
///
/// Without them dev and prod report location as not determined and have no
/// position. The demo flavor ignores them.
List<Override> locationLiveOverrides() => [
  liveLocationPermissionProvider.overrideWith(
    (ref) => GeolocatorLocationPermission(),
  ),
  liveLocationServiceProvider.overrideWith(
    (ref) => GeolocatorLocationService(),
  ),
];
