import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/data/fakes/fake_notification_scheduler.dart';
import 'package:navigatemyday/data/notifications/no_notification_scheduler.dart';
import 'package:navigatemyday/data/notifications/notification_scheduler.dart';

/// The real scheduler, wired at the app root by `notificationsLiveOverrides()`
/// (`notifications_live_overrides.dart`): `flutter_local_notifications` cannot
/// be imported from a file a Riverpod generator input reaches (see
/// `build.yaml`). Null (the default) leaves dev and prod without one.
final liveNotificationSchedulerProvider = Provider<NotificationScheduler?>(
  (ref) => null,
);

/// The [NotificationScheduler] for the current flavor: the fake in demo, else
/// the live one, else a no-op. Tests override it with a
/// `FakeNotificationScheduler`.
final notificationSchedulerProvider = Provider<NotificationScheduler>((ref) {
  final flavor = ref.watch(appFlavorProvider);
  if (flavor == AppFlavor.demo) return FakeNotificationScheduler();
  return ref.watch(liveNotificationSchedulerProvider) ??
      const NoNotificationScheduler();
});
