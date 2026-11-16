import 'package:navigatemyday/data/notifications/notification_scheduler.dart';
import 'package:navigatemyday/data/notifications/reminder_payload.dart';
import 'package:navigatemyday/data/notifications/scheduled_reminder.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';

/// In-memory [NotificationScheduler]. Demo flavor and tests only.
///
/// Granted by default; [requestResult] is what a request ends with.
class FakeNotificationScheduler implements NotificationScheduler {
  FakeNotificationScheduler({
    this.permission = AppPermissionStatus.granted,
    this.requestResult = AppPermissionStatus.granted,
  });

  /// The current permission status.
  AppPermissionStatus permission;

  /// What [request] stores and returns.
  AppPermissionStatus requestResult;

  /// Scheduled reminders by id.
  final Map<int, ScheduledReminder> scheduled = {};

  /// How many times [request] was called.
  int requestCalls = 0;

  /// Raw payload decoded and returned (once) by [takeLaunchPayload].
  String? launchPayload;

  void Function(String payload)? _onTap;

  /// Calls the registered tap handler, like a user tapping a notification.
  /// Decodes [payload] first, so the handler gets the bare event id.
  void simulateTap(String payload) =>
      _onTap?.call(decodeReminderPayload(payload)!.eventId);

  @override
  Future<void> initialize({void Function(String payload)? onTap}) async {
    if (onTap != null) _onTap = onTap;
  }

  @override
  Future<AppPermissionStatus> status() async => permission;

  @override
  Future<AppPermissionStatus> request() async {
    requestCalls++;
    permission = requestResult;
    return permission;
  }

  @override
  Future<void> schedule(ScheduledReminder reminder) async {
    if (!reminder.fireAtUtc.isAfter(DateTime.now().toUtc())) return;
    scheduled[reminder.id] = reminder;
  }

  @override
  Future<void> cancel(int id) async => scheduled.remove(id);

  @override
  Future<void> cancelAll() async => scheduled.clear();

  @override
  Future<Set<int>> pendingIds() async => scheduled.keys.toSet();

  @override
  Future<Map<int, String?>> pendingPayloads() async => {
    for (final entry in scheduled.entries) entry.key: entry.value.payload,
  };

  @override
  Future<String?> takeLaunchPayload() async {
    final payload = launchPayload;
    launchPayload = null;
    return decodeReminderPayload(payload)?.eventId;
  }
}
