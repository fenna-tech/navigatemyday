import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';

/// The [CalendarCatalog] for the dev and prod profiles: no calendars, because
/// no provider is connected yet (Settings S-R39). Real catalogs arrive with
/// the Google, Microsoft and EventKit work.
class EmptyCalendarCatalog implements CalendarCatalog {
  const EmptyCalendarCatalog();

  @override
  Future<Result<Map<CalendarSource, List<CalendarInfo>>, AppFailure>>
  load() async => const Ok({});
}
