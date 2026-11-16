import 'package:navigatemyday/data/permissions/permission_service.dart';

import 'package:navigatemyday/data/notifications/scheduled_reminder.dart';

/// Schedules local notifications and owns the notification permission.
///
/// Implementations never throw: a failing platform call is logged and the
/// status falls back to [AppPermissionStatus.notDetermined].
abstract interface class NotificationScheduler {
  /// Idempotent. Registers the tap handler; never prompts for permission.
  ///
  /// [onTap] receives the bare event id: the scheduler decodes the reminder
  /// payload (`decodeReminderPayload`) first. A payload it cannot decode (an
  /// older one) is passed through as-is, as the event id.
  Future<void> initialize({void Function(String payload)? onTap});

  /// Permission as the OS reports it now. Never prompts.
  Future<AppPermissionStatus> status();

  /// Asks for permission (an OS prompt when not yet decided).
  Future<AppPermissionStatus> request();

  /// Schedules [reminder], replacing any pending one with the same id. A
  /// reminder that is not in the future is skipped.
  Future<void> schedule(ScheduledReminder reminder);

  Future<void> cancel(int id);

  Future<void> cancelAll();

  /// Ids of the notifications still pending.
  Future<Set<int>> pendingIds();

  /// The pending notifications by id, with their raw payload (null when it
  /// has none). `ReminderSync` decodes it to compare the planned start time.
  Future<Map<int, String?>> pendingPayloads();

  /// The event id of the notification that launched the app, if any (consumed
  /// once). Decoded like the [initialize] tap handler's argument.
  Future<String?> takeLaunchPayload();
}
