import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/fakes/sample_calendars.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';

/// In-memory [CalendarCatalog]. Demo flavor and tests only.
///
/// Serves the sample calendars unless [calendars] is replaced. Set [failure]
/// to make [load] return it. Counts [loadCount] for tests.
class FakeCalendarCatalog implements CalendarCatalog {
  FakeCalendarCatalog({
    Map<CalendarSource, List<CalendarInfo>>? calendars,
    this.failure,
  }) : calendars = calendars ?? sampleCalendarsBySource;

  /// An empty catalog (no provider connected), like the dev and prod profiles.
  FakeCalendarCatalog.empty() : this(calendars: const {});

  /// What [load] returns.
  Map<CalendarSource, List<CalendarInfo>> calendars;

  /// When set, [load] returns this failure.
  AppFailure? failure;

  /// How many times [load] was called.
  int loadCount = 0;

  @override
  Future<Result<Map<CalendarSource, List<CalendarInfo>>, AppFailure>>
  load() async {
    loadCount++;
    final error = failure;
    if (error != null) return Err(error);
    return Ok(calendars);
  }
}
