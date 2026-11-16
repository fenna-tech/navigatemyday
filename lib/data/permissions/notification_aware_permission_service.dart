import 'dart:async';

import 'package:navigatemyday/data/notifications/notification_scheduler.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';

/// Decorator: everything comes from [inner] except the notification
/// permission, which is the real OS state from [notifications].
class NotificationAwarePermissionService implements PermissionService {
  NotificationAwarePermissionService({
    required this.inner,
    required this.notifications,
  }) {
    _innerSub = inner.changes.listen((_) => _emit());
  }

  final PermissionService inner;
  final NotificationScheduler notifications;

  final StreamController<void> _changes = StreamController<void>.broadcast(
    sync: true,
  );
  StreamSubscription<void>? _innerSub;
  AppPermissionStatus? _lastNotifications;

  void _emit() {
    if (!_changes.isClosed) _changes.add(null);
  }

  /// Closes [changes]. Called by the provider when the container is disposed.
  void dispose() {
    _innerSub?.cancel();
    _changes.close();
  }

  @override
  Future<CalendarPermissionState> calendarStatus() => inner.calendarStatus();

  @override
  Future<CalendarPermissionState> requestCalendar() => inner.requestCalendar();

  @override
  Future<AppPermissionStatus> locationStatus() => inner.locationStatus();

  @override
  Future<AppPermissionStatus> requestLocation() => inner.requestLocation();

  @override
  Future<AppPermissionStatus> notificationsStatus() async {
    final status = await notifications.status();
    _lastNotifications = status;
    return status;
  }

  @override
  Future<AppPermissionStatus> requestNotifications() async {
    final status = await notifications.request();
    if (_lastNotifications != status) {
      _lastNotifications = status;
      _emit();
    }
    return status;
  }

  @override
  Future<bool> openAppSettings() => inner.openAppSettings();

  @override
  Future<void> onAppResumed() async {
    await inner.onAppResumed();
    final status = await notifications.status();
    final previous = _lastNotifications;
    _lastNotifications = status;
    // Emits nothing until notificationsStatus() was read once.
    if (previous != null && previous != status) _emit();
  }

  @override
  Stream<void> get changes => _changes.stream;
}
