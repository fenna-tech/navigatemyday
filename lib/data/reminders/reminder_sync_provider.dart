import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/notifications/notification_scheduler_provider.dart';
import 'package:navigatemyday/data/reminders/reminder_sync.dart';

/// The [ReminderSync] for the current flavor, built from the scheduler, ETA
/// estimator and clock providers (all overridable in tests).
///
/// Hand-written, not generated: `reminder_sync.dart` reaches Flutter through
/// `reminder_copy.dart` (`AppLocalizations`), which a Riverpod generator input
/// must not (see `build.yaml`). It imports no plugin.
final reminderSyncProvider = Provider<ReminderSync>(
  (ref) => ReminderSync(
    scheduler: ref.watch(notificationSchedulerProvider),
    eta: ref.watch(etaEstimatorProvider),
    clock: ref.watch(clockProvider),
  ),
);
