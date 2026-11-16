import 'dart:async';

import 'package:navigatemyday/data/permissions/permission_service.dart';

/// The [PermissionService] for the dev and prod profiles until real OS
/// permissions ship (Settings Q18).
///
/// It never talks to the OS and reports the conservative truth: nothing has
/// been granted. (In dev and prod, `LocationAwarePermissionService` wraps this
/// and answers location with the real OS state.) Calendar is `notDetermined`; location and notifications are
/// `notDetermined` (not granted); every request comes back denied; settings
/// cannot be opened. So in these profiles Home and Events show their "Allow"
/// empty state instead of claiming access that does not exist.
class UnknownPermissionService implements PermissionService {
  const UnknownPermissionService();

  @override
  Future<CalendarPermissionState> calendarStatus() async =>
      CalendarPermissionState.notDetermined;

  @override
  Future<CalendarPermissionState> requestCalendar() async =>
      CalendarPermissionState.denied;

  @override
  Future<AppPermissionStatus> locationStatus() async =>
      AppPermissionStatus.notDetermined;

  @override
  Future<AppPermissionStatus> requestLocation() async =>
      AppPermissionStatus.denied;

  @override
  Future<AppPermissionStatus> notificationsStatus() async =>
      AppPermissionStatus.notDetermined;

  @override
  Future<AppPermissionStatus> requestNotifications() async =>
      AppPermissionStatus.denied;

  @override
  Future<bool> openAppSettings() async => false;

  @override
  Future<void> onAppResumed() async {}

  @override
  Stream<void> get changes => const Stream<void>.empty();
}
