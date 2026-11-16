import 'package:navigatemyday/data/permissions/permission_service.dart';

/// Foreground location permission as an [AppPermissionStatus]. Kept free of
/// plugin imports so Riverpod provider files can use it (see `build.yaml`);
/// the `geolocator` implementation is wired at the app root by
/// `locationLiveOverrides()`. Never throws.
abstract interface class LocationPermissionSource {
  /// The OS state now. Never prompts.
  Future<AppPermissionStatus> status();

  /// Prompts only when the user has not decided yet; returns the status.
  Future<AppPermissionStatus> request();

  /// Opens this app's page in the OS settings. `false` when it could not.
  Future<bool> openAppSettings();
}
