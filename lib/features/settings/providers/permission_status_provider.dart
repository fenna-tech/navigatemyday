import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service_provider.dart';

export 'package:navigatemyday/data/permissions/permission_service.dart'
    show AppPermissionStatus, CalendarPermissionState;

part 'permission_status_provider.g.dart';

/// What the OS currently allows (Settings S-R41). Not persisted.
class PermissionStatuses {
  const PermissionStatuses({
    required this.calendar,
    required this.location,
    required this.notifications,
  });

  final CalendarPermissionState calendar;
  final AppPermissionStatus location;
  final AppPermissionStatus notifications;

  @override
  bool operator ==(Object other) =>
      other is PermissionStatuses &&
      other.calendar == calendar &&
      other.location == location &&
      other.notifications == notifications;

  @override
  int get hashCode => Object.hash(calendar, location, notifications);

  @override
  String toString() =>
      'PermissionStatuses(calendar: $calendar, location: $location, '
      'notifications: $notifications)';
}

/// The OS permission statuses from [permissionServiceProvider].
///
/// Loading until the first read. Re-reads whenever the service emits on
/// `changes` and when [onAppResumed] runs (S-R37). Widgets read it with
/// `ref.watch(permissionStatusNotifierProvider)`; the request methods go
/// through `.notifier`.
@Riverpod(name: 'permissionStatusNotifierProvider', keepAlive: true)
class PermissionStatusNotifier extends _$PermissionStatusNotifier {
  bool _disposed = false;

  PermissionService get _service => ref.read(permissionServiceProvider);

  @override
  FutureOr<PermissionStatuses> build() async {
    final service = ref.watch(permissionServiceProvider);
    _disposed = false;
    final subscription = service.changes.listen((_) => unawaited(_refresh()));
    ref.onDispose(() {
      _disposed = true;
      unawaited(subscription.cancel());
    });
    return _read(service);
  }

  Future<PermissionStatuses> _read(PermissionService service) async {
    return PermissionStatuses(
      calendar: await service.calendarStatus(),
      location: await service.locationStatus(),
      notifications: await service.notificationsStatus(),
    );
  }

  Future<void> _refresh() async {
    final next = await _read(_service);
    if (_disposed) return;
    state = AsyncData(next);
  }

  /// Asks for calendar access and returns the resulting state.
  Future<CalendarPermissionState> requestCalendar() async {
    final result = await _service.requestCalendar();
    await _refresh();
    return result;
  }

  /// Asks for location access and returns the resulting status.
  Future<AppPermissionStatus> requestLocation() async {
    final result = await _service.requestLocation();
    await _refresh();
    return result;
  }

  /// Asks for notification permission and returns the resulting status.
  Future<AppPermissionStatus> requestNotifications() async {
    final result = await _service.requestNotifications();
    await _refresh();
    return result;
  }

  /// Opens this app's page in the OS settings; false when it could not.
  Future<bool> openAppSettings() => _service.openAppSettings();

  /// Re-reads the OS state after the app returns to the foreground.
  Future<void> onAppResumed() async {
    await _service.onAppResumed();
    await _refresh();
  }
}
