import 'package:flutter/foundation.dart';
import 'package:riverpod/riverpod.dart' show Provider, Ref;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/location/location_permission_source.dart';
import 'package:navigatemyday/data/notifications/notification_scheduler.dart';
import 'package:navigatemyday/data/notifications/notification_scheduler_provider.dart';
import 'package:navigatemyday/data/permissions/notification_aware_permission_service.dart';
import 'package:navigatemyday/data/permissions/location_aware_permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/permissions/unknown_permission_service.dart';

part 'permission_service_provider.g.dart';

/// The real permission service of the platform, wired at the app root: on iOS
/// `calendarLiveOverrides()` (`calendar_live_overrides.dart`) overrides this
/// with the EventKit service. Not built here because the EventKit channel
/// cannot be imported from a file a Riverpod generator input reaches (see
/// `build.yaml`). Dev and prod only.
///
/// The default is the conservative [UnknownPermissionService] (Settings Q18).
final livePermissionServiceProvider = Provider<PermissionService>(
  (ref) => const UnknownPermissionService(),
);

/// The real foreground location permission, wired at the app root by
/// `locationLiveOverrides()` (`location_live_overrides.dart`): `geolocator`
/// cannot be imported from a file a Riverpod generator input reaches (see
/// `build.yaml`). Null (the default) leaves location to the inner service.
/// Dev and prod only.
final liveLocationPermissionProvider = Provider<LocationPermissionSource?>(
  (ref) => null,
);

/// Picks the [PermissionService] for [flavor]: the fake (everything granted)
/// in the demo flavor only; otherwise what [live] gives (the platform's real
/// service), or the conservative "unknown" service (Settings Q18), wrapped by
/// [LocationAwarePermissionService] so location is always the real OS state,
/// and by [NotificationAwarePermissionService] when [notifications] is given.
@visibleForTesting
PermissionService permissionServiceForFlavor(
  AppFlavor flavor, {
  PermissionService Function()? live,
  LocationPermissionSource? location,
  NotificationScheduler? notifications,
}) {
  if (flavor == AppFlavor.demo) {
    return FakePermissionService();
  }
  final inner = live?.call() ?? const UnknownPermissionService();
  final withLocation = location == null
      ? inner
      : LocationAwarePermissionService(inner: inner, location: location);
  if (notifications == null) return withLocation;
  return NotificationAwarePermissionService(
    inner: withLocation,
    notifications: notifications,
  );
}

/// The [PermissionService] for the current flavor. Kept alive for the
/// session. Tests override it with `FakePermissionService`.
@Riverpod(keepAlive: true)
PermissionService permissionService(Ref ref) {
  final flavor = ref.watch(appFlavorProvider);
  final service = permissionServiceForFlavor(
    flavor,
    live: () => ref.watch(livePermissionServiceProvider),
    location: ref.watch(liveLocationPermissionProvider),
    notifications: ref.watch(liveNotificationSchedulerProvider),
  );
  if (service is FakePermissionService) ref.onDispose(service.dispose);
  if (service is LocationAwarePermissionService) ref.onDispose(service.dispose);
  if (service is NotificationAwarePermissionService) {
    ref.onDispose(service.dispose);
  }
  return service;
}
