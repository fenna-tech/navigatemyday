import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/notifications/notification_scheduler.dart';
import 'package:navigatemyday/data/notifications/reminder_payload.dart';
import 'package:navigatemyday/data/notifications/scheduled_reminder.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';

/// [NotificationScheduler] on `flutter_local_notifications`.
///
/// Neither OS tells "never asked" from "refused" without prompting, so a
/// disabled state reads as `notDetermined` until a [request] in this session
/// came back refused (then `denied`). After a relaunch a refusal therefore
/// reads `notDetermined` again; callers treat a [request] that does not come
/// back granted as "send the user to the OS settings" (the Settings "Allow"
/// hint falls through to the recovery sheet).
///
/// Payloads are decoded here: the tap handler and [takeLaunchPayload] get the
/// bare event id (see `reminder_payload.dart`).
class LocalNotificationScheduler implements NotificationScheduler {
  /// [clock] decides whether a reminder is still in the future (default: the
  /// device clock).
  LocalNotificationScheduler({
    FlutterLocalNotificationsPlugin? plugin,
    this._clock = const SystemClock(),
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String channelId = 'leave_by_reminders';
  // OS channel name; not in arb (no BuildContext)
  static const String _channelName = 'Leave-by reminders';
  // OS channel description; not in arb (no BuildContext)
  static const String _channelDescription =
      'Reminders to leave for your next event';

  final FlutterLocalNotificationsPlugin _plugin;
  final Clock _clock;
  Future<void>? _initialization;
  void Function(String payload)? _onTap;
  bool _refused = false;

  @override
  Future<void> initialize({void Function(String payload)? onTap}) {
    if (onTap != null) _onTap = onTap;
    return _initialization ??= _doInitialize();
  }

  Future<void> _doInitialize() async {
    try {
      tzdata.initializeTimeZones();
      var zone = 'UTC';
      try {
        zone = (await FlutterTimezone.getLocalTimezone()).identifier;
      } on Object catch (e) {
        debugPrint('Local timezone lookup failed, using UTC: ${e.runtimeType}');
      }
      try {
        tz.setLocalLocation(tz.getLocation(zone));
      } on Object {
        tz.setLocalLocation(tz.UTC);
      }
      const darwin = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: darwin,
        ),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null) {
            _onTap?.call(decodeReminderPayload(payload)!.eventId);
          }
        },
      );
    } on Object catch (e) {
      debugPrint('Notification initialization failed: ${e.runtimeType}');
      _initialization = null;
    }
  }

  @override
  Future<AppPermissionStatus> status() async {
    try {
      await initialize();
      final enabled = await _isEnabled();
      if (enabled) return AppPermissionStatus.granted;
      return _refused
          ? AppPermissionStatus.denied
          : AppPermissionStatus.notDetermined;
    } on Object catch (e) {
      debugPrint('Notification status failed: ${e.runtimeType}');
      return AppPermissionStatus.notDetermined;
    }
  }

  Future<bool> _isEnabled() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) return (await ios.checkPermissions())?.isEnabled ?? false;
    return false;
  }

  @override
  Future<AppPermissionStatus> request() async {
    try {
      await initialize();
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      var granted = false;
      if (android != null) {
        granted = await android.requestNotificationsPermission() ?? false;
      } else if (ios != null) {
        granted =
            await ios.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      _refused = !granted;
      return granted ? AppPermissionStatus.granted : AppPermissionStatus.denied;
    } on Object catch (e) {
      debugPrint('Notification request failed: ${e.runtimeType}');
      return AppPermissionStatus.notDetermined;
    }
  }

  @override
  Future<void> schedule(ScheduledReminder reminder) async {
    if (!reminder.fireAtUtc.isAfter(_clock.now().toUtc())) return;
    try {
      await initialize();
      await _plugin.zonedSchedule(
        id: reminder.id,
        title: reminder.title,
        body: reminder.body,
        payload: reminder.payload,
        scheduledDate: tz.TZDateTime.from(reminder.fireAtUtc, tz.local),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            _channelName,
            channelDescription: _channelDescription,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } on Object catch (e) {
      debugPrint('Scheduling reminder ${reminder.id} failed: ${e.runtimeType}');
    }
  }

  @override
  Future<void> cancel(int id) async {
    try {
      await initialize();
      await _plugin.cancel(id: id);
    } on Object catch (e) {
      debugPrint('Cancelling reminder $id failed: ${e.runtimeType}');
    }
  }

  @override
  Future<void> cancelAll() async {
    try {
      await initialize();
      await _plugin.cancelAllPendingNotifications();
    } on Object catch (e) {
      debugPrint('Cancelling all reminders failed: ${e.runtimeType}');
    }
  }

  @override
  Future<Set<int>> pendingIds() async {
    try {
      await initialize();
      final pending = await _plugin.pendingNotificationRequests();
      return {for (final p in pending) p.id};
    } on Object catch (e) {
      debugPrint('Listing pending reminders failed: ${e.runtimeType}');
      return const <int>{};
    }
  }

  @override
  Future<Map<int, String?>> pendingPayloads() async {
    try {
      await initialize();
      final pending = await _plugin.pendingNotificationRequests();
      return {for (final p in pending) p.id: p.payload};
    } on Object catch (e) {
      debugPrint('Listing pending reminders failed: ${e.runtimeType}');
      return const <int, String?>{};
    }
  }

  @override
  Future<String?> takeLaunchPayload() async {
    try {
      await initialize();
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details == null || !details.didNotificationLaunchApp) return null;
      return decodeReminderPayload(details.notificationResponse?.payload)
          ?.eventId;
    } on Object catch (e) {
      debugPrint('Reading launch notification failed: ${e.runtimeType}');
      return null;
    }
  }
}
