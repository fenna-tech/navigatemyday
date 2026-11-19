import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

// Hand-written (not `@riverpod`) on purpose, like `calendar_access_provider`:
// it watches `calendarAccountsProvider` (see build.yaml).

/// What the root Calendars row shows when it needs attention (R11-R1).
enum CalendarAttention { needsSignIn, notConnected, checking }

/// The values of the settings root rows: [calendars] is null when the row
/// shows no value; [remindersNotificationsOff] is R11-R25.
typedef RootAttention = ({
  CalendarAttention? calendars,
  bool remindersNotificationsOff,
});

/// Maps state to the root-row attention values (R11-R1, R11-R25, R11-R32).
/// Records compare by value, so listeners rebuild only when a value changes.
final rootAttentionProvider = Provider<RootAttention>((ref) {
  final stored = ref.watch(
    settingsNotifierProvider.select((s) => s.activeSource),
  );
  final platform = defaultTargetPlatform;
  final active = stored.isAvailableOn(platform)
      ? stored
      : CalendarSource.platformDefault(platform);

  final CalendarAttention? calendars;
  if (active == CalendarSource.apple) {
    final access = ref.watch(
      permissionStatusNotifierProvider.select((s) => s.value?.calendar),
    );
    calendars = switch (access) {
      // Not read yet: no flash of a warning.
      null || CalendarPermissionState.fullAccess => null,
      CalendarPermissionState.writeOnly ||
      CalendarPermissionState.denied ||
      CalendarPermissionState.notDetermined => CalendarAttention.notConnected,
    };
  } else {
    final connection = ref.watch(
      calendarAccountsProvider.select((a) => a[active]?.connection),
    );
    calendars = switch (connection) {
      CalendarConnection.connected => null,
      CalendarConnection.needsReauth => CalendarAttention.needsSignIn,
      CalendarConnection.connecting => CalendarAttention.checking,
      CalendarConnection.signedOut ||
      CalendarConnection.notConfigured ||
      CalendarConnection.unavailable ||
      CalendarConnection.denied ||
      null => CalendarAttention.notConnected,
    };
  }

  final remindersOn = ref.watch(
    settingsNotifierProvider.select((s) => s.leaveByReminders),
  );
  final notifications = ref.watch(
    permissionStatusNotifierProvider.select((s) => s.value?.notifications),
  );
  return (
    calendars: calendars,
    remindersNotificationsOff:
        remindersOn && notifications == AppPermissionStatus.denied,
  );
});
