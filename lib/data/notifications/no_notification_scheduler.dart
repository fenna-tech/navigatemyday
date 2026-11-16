import 'package:navigatemyday/data/notifications/notification_scheduler.dart';
import 'package:navigatemyday/data/notifications/scheduled_reminder.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';

/// Used when no real scheduler is wired in: permission is denied and every
/// call is a no-op.
class NoNotificationScheduler implements NotificationScheduler {
  const NoNotificationScheduler();

  @override
  Future<void> initialize({void Function(String payload)? onTap}) async {}

  @override
  Future<AppPermissionStatus> status() async => AppPermissionStatus.denied;

  @override
  Future<AppPermissionStatus> request() async => AppPermissionStatus.denied;

  @override
  Future<void> schedule(ScheduledReminder reminder) async {}

  @override
  Future<void> cancel(int id) async {}

  @override
  Future<void> cancelAll() async {}

  @override
  Future<Set<int>> pendingIds() async => const <int>{};

  @override
  Future<Map<int, String?>> pendingPayloads() async => const <int, String?>{};

  @override
  Future<String?> takeLaunchPayload() async => null;
}
