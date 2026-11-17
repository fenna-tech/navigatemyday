import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'package:navigatemyday/data/db/app_settings_table.dart';
import 'package:navigatemyday/data/db/calendar_cache_tables.dart';
import 'package:navigatemyday/data/db/saved_places_table.dart';
import 'package:navigatemyday/data/places/models/place_category.dart';

part 'app_database.g.dart';

/// The app's SQLite database (drift).
///
/// Holds the private saved places (v1), the user's settings (v2) and the
/// calendar event cache with its sync state and account marker (v3). The
/// on-device file is opened by `openAppDatabaseConnection`
/// (`app_database_connection.dart`), which is kept out of this file because it
/// imports Flutter; tests use [AppDatabase.inMemory].
@DriftDatabase(
  tables: [
    SavedPlaces,
    StoredSettings,
    CachedEvents,
    CalendarSyncStates,
    CalendarCacheOwners,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Opens the database on [executor].
  AppDatabase(super.executor);

  /// A private in-memory database (tests). Gone when closed.
  AppDatabase.inMemory() : super(NativeDatabase.memory());

  /// Bump this and add a step to [migration] whenever a table changes.
  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // v1 -> v2: the settings table (Settings S-R43). Saved places are kept.
      if (from < 2) {
        await m.createTable(storedSettings);
      }
      // v2 -> v3: the calendar event cache, its sync state and the account the
      // cache belongs to. Only creates the new tables; places and settings are
      // kept.
      if (from < 3) {
        await m.createTable(cachedEvents);
        await m.createTable(calendarSyncStates);
        await m.createTable(calendarCacheOwners);
      }
      // v3 -> v4: settings gain `announce_destination` (default false, so
      // existing rows read false). From v1 the settings table is created above
      // with the column already, so only add it to a table that predates it.
      if (from >= 2 && from < 4) {
        await m.addColumn(storedSettings, storedSettings.announceDestination);
      }
      // v4 -> v5: settings gain `leave_by_lead_minutes` (default 10, so
      // existing rows read 10). From v1 the settings table is created above
      // with the column already, so only add it to a table that predates it.
      if (from >= 2 && from < 5) {
        await m.addColumn(storedSettings, storedSettings.leaveByLeadMinutes);
      }
      // v5 -> v6: settings gain `color_scheme` (default `earth`, so existing
      // rows read earth). From v1 the settings table is created above with the
      // column already, so only add it to a table that predates it.
      if (from >= 2 && from < 6) {
        await m.addColumn(storedSettings, storedSettings.colorScheme);
      }
      // v6 -> v7: settings gain `always_show_navigation` (default false, so
      // existing rows read false). From v1 the settings table is created above
      // with the column already, so only add it to a table that predates it.
      if (from >= 2 && from < 7) {
        await m.addColumn(storedSettings, storedSettings.alwaysShowNavigation);
      }
      // Add `if (from < 8) { ... }` steps here.
    },
  );
}
