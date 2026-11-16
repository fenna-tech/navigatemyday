import 'dart:async';

import 'package:navigatemyday/data/location/location_permission_source.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';

/// Decorator: calendar, notifications, and (first try of) opening settings
/// come from [inner]; location is the real OS state from [location].
class LocationAwarePermissionService implements PermissionService {
  LocationAwarePermissionService({
    required this.inner,
    required this.location,
  }) {
    _innerSub = inner.changes.listen((_) => _emit());
  }

  final PermissionService inner;
  final LocationPermissionSource location;

  final StreamController<void> _changes = StreamController<void>.broadcast(
    sync: true,
  );
  StreamSubscription<void>? _innerSub;
  AppPermissionStatus? _lastLocation;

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
  Future<AppPermissionStatus> notificationsStatus() =>
      inner.notificationsStatus();

  @override
  Future<AppPermissionStatus> requestNotifications() =>
      inner.requestNotifications();

  @override
  Future<AppPermissionStatus> locationStatus() async {
    final status = await location.status();
    _lastLocation = status;
    return status;
  }

  @override
  Future<AppPermissionStatus> requestLocation() async {
    final status = await location.request();
    if (_lastLocation != status) {
      _lastLocation = status;
      _emit();
    }
    return status;
  }

  @override
  Future<bool> openAppSettings() async {
    if (await inner.openAppSettings()) return true;
    return location.openAppSettings();
  }

  @override
  Future<void> onAppResumed() async {
    await inner.onAppResumed();
    final status = await location.status();
    final previous = _lastLocation;
    _lastLocation = status;
    // Emits nothing until locationStatus() was read once (consumers read first).
    if (previous != null && previous != status) _emit();
  }

  @override
  Stream<void> get changes => _changes.stream;
}
