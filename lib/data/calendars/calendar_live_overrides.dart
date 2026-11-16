import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:riverpod/riverpod.dart' show Override;

import 'package:navigatemyday/data/calendars/apple/apple_calendar_provider.dart';
import 'package:navigatemyday/data/calendars/apple/eventkit_channel.dart';
import 'package:navigatemyday/data/calendars/calendar_providers_provider.dart';
import 'package:navigatemyday/data/calendars/device_time_zone.dart';
import 'package:navigatemyday/data/calendars/google/google_auth.dart';
import 'package:navigatemyday/data/calendars/google/google_calendar_provider.dart';
import 'package:navigatemyday/data/calendars/microsoft/microsoft_calendar_provider.dart';
import 'package:navigatemyday/data/calendars/microsoft/msal_client.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/providers/calendar_provider.dart';
import 'package:navigatemyday/data/permissions/eventkit_permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service_provider.dart';

// This is the only file that imports the sign-in plugins, EventKit and the
// time zone plugin for the providers. It must not be imported by a file a
// Riverpod generator input reaches (see `build.yaml`): only `main()` and
// tests import it.

/// The real calendar providers of [platform]: Google and Microsoft on every
/// platform (each reports `notConfigured` itself when its client id is
/// missing), Apple Calendar on iOS only. Constructing them touches no plugin.
///
/// [eventKit] and [deviceTimeZone] replace the platform channel and the
/// `flutter_timezone` lookup (the Microsoft provider writes all-day events in
/// the device zone; without it, in `UTC`). For tests.
Map<CalendarSource, CalendarProvider> liveCalendarProviders({
  required TargetPlatform platform,
  EventKitApi? eventKit,
  Future<String?> Function()? deviceTimeZone,
}) => {
  if (CalendarSource.apple.isAvailableOn(platform))
    CalendarSource.apple: AppleCalendarProvider(
      api: eventKit ?? MethodChannelEventKitApi(),
      platform: platform,
    ),
  CalendarSource.google: GoogleCalendarProvider(auth: PluginGoogleAuth()),
  CalendarSource.microsoft: MicrosoftCalendarProvider(
    msal: PluginMsalClient(),
    deviceTimeZone: deviceTimeZone ?? deviceTimeZoneName,
  ),
};

/// The overrides that connect the calendar data layer to the real providers
/// and, on iOS, to the real EventKit calendar permission. Pass them to the
/// root `ProviderContainer` / `ProviderScope` in `main()`:
///
/// ```dart
/// ProviderContainer(overrides: [..., ...calendarLiveOverrides()])
/// ```
///
/// Without them dev and prod see no provider (every source unavailable) and
/// the conservative "unknown" permissions. The demo flavor ignores them.
List<Override> calendarLiveOverrides({
  TargetPlatform? platform,
  EventKitApi? eventKit,
  Future<String?> Function()? deviceTimeZone,
}) {
  final target = platform ?? defaultTargetPlatform;
  return [
    liveCalendarProvidersProvider.overrideWith(
      (ref) => liveCalendarProviders(
        platform: target,
        eventKit: eventKit,
        deviceTimeZone: deviceTimeZone,
      ),
    ),
    if (target == TargetPlatform.iOS)
      livePermissionServiceProvider.overrideWith((ref) {
        final service = EventKitPermissionService(
          api: eventKit ?? MethodChannelEventKitApi(),
        );
        ref.onDispose(service.dispose);
        return service;
      }),
  ];
}
