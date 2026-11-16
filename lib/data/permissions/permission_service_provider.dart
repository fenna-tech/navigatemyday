import 'package:flutter/foundation.dart';
import 'package:riverpod/riverpod.dart' show Ref;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/permissions/unknown_permission_service.dart';

part 'permission_service_provider.g.dart';

/// Picks the [PermissionService] for [flavor]: the fake (everything granted)
/// in the demo flavor only, the conservative "unknown" service otherwise
/// (Settings Q18).
@visibleForTesting
PermissionService permissionServiceForFlavor(AppFlavor flavor) {
  if (flavor == AppFlavor.demo) {
    return FakePermissionService();
  }
  return const UnknownPermissionService();
}

/// The [PermissionService] for the current flavor. Kept alive for the
/// session. Tests override it with `FakePermissionService`.
@Riverpod(keepAlive: true)
PermissionService permissionService(Ref ref) {
  final service = permissionServiceForFlavor(AppEnv.flavor);
  if (service is FakePermissionService) ref.onDispose(service.dispose);
  return service;
}
