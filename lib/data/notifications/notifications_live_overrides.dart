import 'package:riverpod/riverpod.dart' show Override;

import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/notifications/local_notification_scheduler.dart';
import 'package:navigatemyday/data/notifications/notification_scheduler_provider.dart';

// This is the only file that wires `flutter_local_notifications` into the
// providers. It must not be imported by a file a Riverpod generator input
// reaches (see `build.yaml`): only `main()` and tests import it.

/// Connects the real local-notification scheduler. Pass it to the root
/// `ProviderContainer` in `main()`:
///
/// ```dart
/// ProviderContainer(overrides: [..., ...notificationsLiveOverrides()])
/// ```
///
/// Without it dev and prod have no scheduler (permission reads as denied).
/// The demo flavor ignores it.
List<Override> notificationsLiveOverrides() => [
  liveNotificationSchedulerProvider.overrideWith(
    (ref) => LocalNotificationScheduler(clock: ref.watch(clockProvider)),
  ),
];
