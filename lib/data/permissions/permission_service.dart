import 'package:navigatemyday/data/permissions/calendar_permission_state.dart';

export 'package:navigatemyday/data/permissions/calendar_permission_state.dart';

/// Authorization state of a simple (allowed or not) OS permission:
/// location and notifications.
enum AppPermissionStatus {
  /// Never asked, or not known yet.
  notDetermined,

  /// The user (or the system) said no. The OS will not ask again, so the user
  /// has to change it in the OS settings (`openAppSettings`).
  denied,

  /// Allowed.
  granted;

  bool get isGranted => this == granted;
}

/// What the OS lets the app do: calendar, location and notifications (Settings
/// S-R13, S-R27, S-R37, S-R41).
///
/// Implementations never throw: a failing platform call is reported as the
/// most conservative answer (status `notDetermined`/`denied`, `false`), so no
/// `PlatformException` reaches the UI. Reading a status never shows an OS
/// prompt; a `request...` call may.
abstract interface class PermissionService {
  /// Calendar access as the OS reports it now.
  Future<CalendarPermissionState> calendarStatus();

  /// Asks for calendar access (an OS prompt when not yet decided) and returns
  /// the resulting state.
  Future<CalendarPermissionState> requestCalendar();

  /// Location access as the OS reports it now.
  Future<AppPermissionStatus> locationStatus();

  /// Asks for location access and returns the resulting status.
  Future<AppPermissionStatus> requestLocation();

  /// Notification permission as the OS reports it now.
  Future<AppPermissionStatus> notificationsStatus();

  /// Asks for notification permission and returns the resulting status.
  Future<AppPermissionStatus> requestNotifications();

  /// Opens this app's page in the OS settings. Returns `false` when it could
  /// not be opened.
  Future<bool> openAppSettings();

  /// Re-reads the OS state after the app returns from the background (for
  /// example from the OS settings) and, if anything changed, emits on
  /// [changes]. The UI layer calls this from an app-lifecycle `resumed`
  /// callback (S-R37).
  Future<void> onAppResumed();

  /// Emits whenever a status may have changed (after [onAppResumed], or a
  /// request that changed it). Listeners re-read the statuses they show.
  Stream<void> get changes;
}
