import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

export 'package:navigatemyday/data/permissions/calendar_permission_state.dart';

// Hand-written (not `@riverpod`) on purpose: it watches
// `calendarAccountsProvider`, which is hand-written because its cache provider
// reaches `drift_flutter` (see build.yaml).

/// Whether events can be shown for the active calendar source (Events R26,
/// Home H-R31), as a [CalendarPermissionState] so the existing empty states
/// keep working.
///
/// - Apple Calendar: the OS calendar permission
///   ([permissionStatusNotifierProvider]); null until it has been read, so the
///   "Allow" state never flashes before the real one.
/// - Google and Microsoft: from the account of the source
///   ([calendarAccountsProvider]): `connected` is `fullAccess`; `signedOut`
///   is `notDetermined`; `connecting` is null (not loaded yet, like Apple's
///   unread status); `needsReauth` and `denied` are
///   `denied`; `notConfigured` and `unavailable` are also `denied`, because
///   [CalendarPermissionState] has no "restricted" value.
///
/// In the demo profile the fakes report a connected account (after
/// `restoreAll`) and full calendar access.
final activeCalendarAccessProvider = Provider<CalendarPermissionState?>((ref) {
  final source = ref.watch(
    settingsNotifierProvider.select((s) => s.activeSource),
  );
  if (source == CalendarSource.apple) {
    return ref.watch(permissionStatusNotifierProvider).valueOrNull?.calendar;
  }
  final connection = ref.watch(
    calendarAccountsProvider.select((accounts) => accounts[source]?.connection),
  );
  return switch (connection) {
    CalendarConnection.connected => CalendarPermissionState.fullAccess,
    CalendarConnection.signedOut => CalendarPermissionState.notDetermined,
    // Restore or sign-in in progress: not loaded yet, so no "Connect" flash.
    CalendarConnection.connecting => null,
    CalendarConnection.needsReauth ||
    CalendarConnection.denied ||
    CalendarConnection.notConfigured ||
    CalendarConnection.unavailable ||
    null => CalendarPermissionState.denied,
  };
});
