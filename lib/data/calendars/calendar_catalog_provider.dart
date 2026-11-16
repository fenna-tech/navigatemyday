import 'package:flutter/foundation.dart';
import 'package:riverpod/riverpod.dart' show Ref;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/calendars/empty_calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_catalog.dart';

part 'calendar_catalog_provider.g.dart';

/// Picks the [CalendarCatalog] for [flavor]: the sample calendars in the demo
/// flavor only, an empty catalog otherwise (Settings S-R39).
@visibleForTesting
CalendarCatalog calendarCatalogForFlavor(AppFlavor flavor) {
  if (flavor == AppFlavor.demo) {
    return FakeCalendarCatalog();
  }
  return const EmptyCalendarCatalog();
}

/// The [CalendarCatalog] for the current flavor. Tests override it with
/// `FakeCalendarCatalog`.
@Riverpod(keepAlive: true)
CalendarCatalog calendarCatalog(Ref ref) =>
    calendarCatalogForFlavor(AppEnv.flavor);
