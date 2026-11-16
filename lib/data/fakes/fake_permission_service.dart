import 'dart:async';

import 'package:navigatemyday/data/permissions/permission_service.dart';

/// Which request a [FakePermissionService] received.
enum FakePermissionRequest { calendar, location, notifications }

/// In-memory [PermissionService] with settable statuses and call recording.
/// Demo flavor and tests only.
///
/// Statuses start granted (the demo and the legacy in-memory defaults). A
/// request stores and returns the matching `...RequestResult` (granted by
/// default), like an OS prompt the user accepted; set it to `denied` to
/// simulate a refusal.
class FakePermissionService implements PermissionService {
  FakePermissionService({
    this._calendar = CalendarPermissionState.fullAccess,
    this._location = AppPermissionStatus.granted,
    this._notifications = AppPermissionStatus.granted,
    this.calendarRequestResult = CalendarPermissionState.fullAccess,
    this.locationRequestResult = AppPermissionStatus.granted,
    this.notificationsRequestResult = AppPermissionStatus.granted,
    this.openSettingsResult = true,
  });

  /// Nothing decided yet, nothing granted; requests are accepted.
  FakePermissionService.undecided()
    : this(
        calendar: CalendarPermissionState.notDetermined,
        location: AppPermissionStatus.notDetermined,
        notifications: AppPermissionStatus.notDetermined,
      );

  final StreamController<void> _changes = StreamController<void>.broadcast(
    sync: true,
  );

  CalendarPermissionState _calendar;
  AppPermissionStatus _location;
  AppPermissionStatus _notifications;

  /// What a calendar request ends with.
  CalendarPermissionState calendarRequestResult;

  /// What a location request ends with.
  AppPermissionStatus locationRequestResult;

  /// What a notifications request ends with.
  AppPermissionStatus notificationsRequestResult;

  /// What [openAppSettings] returns.
  bool openSettingsResult;

  /// Requests in order.
  final List<FakePermissionRequest> requests = [];

  /// How many times [openAppSettings] was called.
  int openSettingsCalls = 0;

  /// How many times [onAppResumed] was called.
  int resumeCalls = 0;

  /// Calendar status. Setting it emits on [changes] when it differs.
  CalendarPermissionState get calendar => _calendar;
  set calendar(CalendarPermissionState value) {
    if (_calendar == value) return;
    _calendar = value;
    _emit();
  }

  /// Location status. Setting it emits on [changes] when it differs.
  AppPermissionStatus get location => _location;
  set location(AppPermissionStatus value) {
    if (_location == value) return;
    _location = value;
    _emit();
  }

  /// Notification status. Setting it emits on [changes] when it differs.
  AppPermissionStatus get notifications => _notifications;
  set notifications(AppPermissionStatus value) {
    if (_notifications == value) return;
    _notifications = value;
    _emit();
  }

  void _emit() {
    if (!_changes.isClosed) _changes.add(null);
  }

  /// Closes [changes]. Called by the provider when the container is disposed.
  void dispose() => _changes.close();

  @override
  Future<CalendarPermissionState> calendarStatus() async => _calendar;

  @override
  Future<CalendarPermissionState> requestCalendar() async {
    requests.add(FakePermissionRequest.calendar);
    calendar = calendarRequestResult;
    return _calendar;
  }

  @override
  Future<AppPermissionStatus> locationStatus() async => _location;

  @override
  Future<AppPermissionStatus> requestLocation() async {
    requests.add(FakePermissionRequest.location);
    location = locationRequestResult;
    return _location;
  }

  @override
  Future<AppPermissionStatus> notificationsStatus() async => _notifications;

  @override
  Future<AppPermissionStatus> requestNotifications() async {
    requests.add(FakePermissionRequest.notifications);
    notifications = notificationsRequestResult;
    return _notifications;
  }

  @override
  Future<bool> openAppSettings() async {
    openSettingsCalls++;
    return openSettingsResult;
  }

  /// Counts the call and always emits on [changes] (the real service emits
  /// only when the OS state changed), so tests can drive a re-read.
  @override
  Future<void> onAppResumed() async {
    resumeCalls++;
    _emit();
  }

  @override
  Stream<void> get changes => _changes.stream;
}
