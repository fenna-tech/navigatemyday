import 'dart:async';

import 'package:navigatemyday/data/calendars/apple/eventkit_channel.dart';
import 'package:navigatemyday/data/calendars/apple/models/eventkit_models.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/permissions/unknown_permission_service.dart';
import 'package:url_launcher/url_launcher.dart';

/// [PermissionService] for iOS in the dev and prod profiles: calendar access
/// is the real EventKit authorization (through the `nmd/eventkit` channel),
/// everything else is answered by [fallback] (the conservative
/// [UnknownPermissionService]) until those permissions ship.
///
/// Reading the calendar status never prompts; [requestCalendar] shows the OS
/// prompt when the user has not decided yet. A failing channel is reported as
/// `notDetermined` (status) or `denied` (request): never as granted.
///
/// "Add events only" (iOS 17 `writeOnly`) is reported as such: the app needs
/// full access to read.
class EventKitPermissionService implements PermissionService {
  /// [openSettings] (tests) replaces opening the app's page in iOS Settings.
  EventKitPermissionService({
    required this._api,
    this._fallback = const UnknownPermissionService(),
    Future<bool> Function()? openSettings,
  }) : _openSettings = openSettings ?? _openIosSettings;

  final EventKitApi _api;
  final PermissionService _fallback;
  final Future<bool> Function() _openSettings;

  final StreamController<void> _changes = StreamController<void>.broadcast(
    sync: true,
  );

  CalendarPermissionState? _lastCalendar;

  /// Closes [changes]. Called by the provider when the container is disposed.
  void dispose() => _changes.close();

  // -- calendar ---------------------------------------------------------------

  @override
  Future<CalendarPermissionState> calendarStatus() async {
    CalendarPermissionState state;
    try {
      state = _map(await _api.authorizationStatus());
    } on EventKitException {
      state = CalendarPermissionState.notDetermined;
    }
    _lastCalendar ??= state;
    return state;
  }

  @override
  Future<CalendarPermissionState> requestCalendar() async {
    CalendarPermissionState state;
    try {
      state = _map(await _api.requestFullAccess());
    } on EventKitException {
      state = CalendarPermissionState.denied;
    }
    _record(state);
    return state;
  }

  static CalendarPermissionState _map(EventKitAuthStatus status) =>
      switch (status) {
        EventKitAuthStatus.fullAccess => CalendarPermissionState.fullAccess,
        EventKitAuthStatus.writeOnly => CalendarPermissionState.writeOnly,
        EventKitAuthStatus.denied ||
        EventKitAuthStatus.restricted => CalendarPermissionState.denied,
        EventKitAuthStatus.notDetermined =>
          CalendarPermissionState.notDetermined,
      };

  void _record(CalendarPermissionState state) {
    final changed = _lastCalendar != state;
    _lastCalendar = state;
    if (changed && !_changes.isClosed) _changes.add(null);
  }

  // -- not yet real -----------------------------------------------------------

  @override
  Future<AppPermissionStatus> locationStatus() => _fallback.locationStatus();

  @override
  Future<AppPermissionStatus> requestLocation() => _fallback.requestLocation();

  @override
  Future<AppPermissionStatus> notificationsStatus() =>
      _fallback.notificationsStatus();

  @override
  Future<AppPermissionStatus> requestNotifications() =>
      _fallback.requestNotifications();

  // -- settings and changes ---------------------------------------------------

  @override
  Future<bool> openAppSettings() async {
    try {
      return await _openSettings();
    } on Object {
      return false;
    }
  }

  static Future<bool> _openIosSettings() =>
      launchUrl(Uri.parse('app-settings:'));

  /// Re-reads the calendar authorization (the user may have changed it in iOS
  /// Settings) and emits on [changes] when it differs from the last one seen.
  @override
  Future<void> onAppResumed() async {
    CalendarPermissionState state;
    try {
      state = _map(await _api.authorizationStatus());
    } on EventKitException {
      return;
    }
    _record(state);
  }

  @override
  Stream<void> get changes => _changes.stream;
}
