import 'package:flutter/foundation.dart' show TargetPlatform;

import 'package:navigatemyday/data/calendars/accounts/models/account_status.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';

/// The source that becomes active when [source] is disconnected (R11-R21), or
/// null when `activeSource` stays as it is.
///
/// - [source] is not the (effective) active source: null.
/// - Another Google or Microsoft account that is `connected` (in source order;
///   `needsReauth` and `connecting` never count): that source.
/// - Otherwise the platform default (Apple on iOS, Google elsewhere), unless
///   that is [source] itself (Android, Google only): null.
///
/// An [activeSource] that does not exist on [platform] reads as the platform
/// default, like the settings screens do.
CalendarSource? disconnectFallback({
  required CalendarSource source,
  required CalendarSource activeSource,
  required Map<CalendarSource, AccountStatus> accounts,
  required TargetPlatform platform,
}) {
  final effective = activeSource.isAvailableOn(platform)
      ? activeSource
      : CalendarSource.platformDefault(platform);
  if (source != effective) return null;
  for (final candidate in const [
    CalendarSource.google,
    CalendarSource.microsoft,
  ]) {
    if (candidate == source) continue;
    if (accounts[candidate]?.connection == CalendarConnection.connected) {
      return candidate;
    }
  }
  final platformDefault = CalendarSource.platformDefault(platform);
  return platformDefault == source ? null : platformDefault;
}
