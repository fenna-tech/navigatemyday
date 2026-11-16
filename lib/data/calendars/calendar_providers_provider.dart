import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, visibleForTesting;
import 'package:riverpod/riverpod.dart' show Provider, Ref;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/providers/calendar_provider.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_provider.dart';

part 'calendar_providers_provider.g.dart';

/// The real calendar providers (Google, Microsoft, Apple on iOS), built at
/// the app root: `calendarLiveOverrides()` in `calendar_live_overrides.dart`
/// overrides this provider. They are not built here because the sign-in
/// plugins cannot be imported from a file a Riverpod generator input reaches
/// (see `build.yaml`), the same reason `secureStoreProvider` is wired in
/// `main()`.
///
/// Empty until overridden: every source then reads as unavailable. Used in
/// dev and prod only.
final liveCalendarProvidersProvider =
    Provider<Map<CalendarSource, CalendarProvider>>(
      (ref) => const <CalendarSource, CalendarProvider>{},
    );

/// The calendar providers of [flavor] on [platform], by source.
///
/// - demo: signed-in fakes with the sample calendars, for the sources
///   available on [platform];
/// - otherwise: what [live] builds (the real providers), or none.
///
/// A source that is not in the map is unavailable on this platform.
@visibleForTesting
Map<CalendarSource, CalendarProvider> calendarProvidersForFlavor(
  AppFlavor flavor, {
  required TargetPlatform platform,
  Map<CalendarSource, CalendarProvider> Function()? live,
}) {
  if (flavor == AppFlavor.demo) {
    return {
      for (final source in CalendarSource.values)
        if (source.isAvailableOn(platform))
          source: FakeCalendarProvider.demo(source),
    };
  }
  return live?.call() ?? const <CalendarSource, CalendarProvider>{};
}

/// The calendar providers for the current flavor and platform. Kept alive for
/// the session: they hold the sign-in session state and the calendar lists.
@Riverpod(keepAlive: true)
Map<CalendarSource, CalendarProvider> calendarProviders(Ref ref) =>
    calendarProvidersForFlavor(
      ref.watch(appFlavorProvider),
      platform: defaultTargetPlatform,
      live: () => ref.watch(liveCalendarProvidersProvider),
    );
