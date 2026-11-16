import 'package:flutter/foundation.dart';
import 'package:riverpod/riverpod.dart' show Ref;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/calendars/calendar_providers_provider.dart';
import 'package:navigatemyday/data/calendars/empty_calendar_catalog.dart';
import 'package:navigatemyday/data/calendars/provider_calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_catalog.dart';

part 'calendar_catalog_provider.g.dart';

/// Picks the [CalendarCatalog] for [flavor]: the sample calendars in the demo
/// flavor only (Settings S-R39); otherwise the catalog [live] builds (the
/// real providers' calendars), or an empty one when none is given.
@visibleForTesting
CalendarCatalog calendarCatalogForFlavor(
  AppFlavor flavor, {
  CalendarCatalog Function()? live,
}) {
  if (flavor == AppFlavor.demo) {
    return FakeCalendarCatalog();
  }
  return live?.call() ?? const EmptyCalendarCatalog();
}

/// The [CalendarCatalog] for the current flavor. Tests override it with
/// `FakeCalendarCatalog`.
///
/// In dev and prod it lists the calendars of the connected providers each
/// time `load()` runs. It does not watch `calendarAccountsProvider`: a
/// provider that shows calendars should `ref.watch(calendarAccountsProvider)`
/// next to this one (or `ref.invalidate` itself when the accounts change), so
/// the list is read again after a connect or disconnect.
@Riverpod(keepAlive: true)
CalendarCatalog calendarCatalog(Ref ref) => calendarCatalogForFlavor(
  ref.watch(appFlavorProvider),
  live: () => ProviderCalendarCatalog(ref.watch(calendarProvidersProvider)),
);
