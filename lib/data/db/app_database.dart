import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'package:navigatemyday/data/db/app_settings_table.dart';
import 'package:navigatemyday/data/db/calendar_cache_tables.dart';
import 'package:navigatemyday/data/db/place_pins_table.dart';
import 'package:navigatemyday/data/db/saved_places_table.dart';
import 'package:navigatemyday/data/places/models/place_category.dart';
import 'package:navigatemyday/data/settings/calendar_choice_codec.dart';

part 'app_database.g.dart';

/// The app's SQLite database (drift).
///
/// Holds the private saved places (v1), the user's settings (v2) and the
/// calendar event cache with its sync state and account marker (v3), and the
/// Home pins of private and shared places (v8), and the default calendar for
/// new events in the settings (v9). The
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
    PlacePins,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Opens the database on [executor].
  AppDatabase(super.executor);

  /// A private in-memory database (tests). Gone when closed.
  AppDatabase.inMemory() : super(NativeDatabase.memory());

  /// Bump this and add a step to [migration] whenever a table changes.
  @override
  int get schemaVersion => 12;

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
      // v7 -> v8 (V-PL-21, V-PL-5): pins move out of `saved_places` into
      // `place_pins` (one sequence for private and shared places) and places
      // gain `icon`. Order matters: create the pin table, backfill it from
      // `is_pinned`, add and backfill `icon` from `category`, and only then
      // rebuild `saved_places` without `is_pinned` (the rebuild copies every
      // column of the new definition, so `icon` must exist first). From v1
      // the old table is created at v1 shape, so the step reads the same.
      // Backfilled pins are private (`is_pinned` was private-only), so their
      // `group_id` and `missing_since` stay null.
      if (from < 8) {
        await m.createTable(placePins);
        final pinned = await customSelect(
          'SELECT id FROM saved_places WHERE is_pinned = 1 '
          'ORDER BY name COLLATE NOCASE, created_at, id',
        ).get();
        var order = 0;
        for (final row in pinned) {
          order += 1;
          await customStatement(
            'INSERT INTO place_pins (place_id, pin_order) VALUES (?, ?)',
            [row.read<String>('id'), order],
          );
        }
        await m.addColumn(savedPlaces, savedPlaces.icon);
        await customStatement(
          'UPDATE saved_places SET icon = CASE category '
          "WHEN 'home' THEN 'house' "
          "WHEN 'clinic' THEN 'first-aid' "
          "WHEN 'fitness' THEN 'barbell' "
          "WHEN 'work' THEN 'briefcase' "
          'ELSE NULL END',
        );
        // ignore: experimental_member_use
        await m.alterTable(TableMigration(savedPlaces));
      }
      // v8 -> v9 (V-SET-10): settings gain `default_calendar_ids` (the default
      // calendar for new events, per source). Each source's `primaryId` is
      // carried over as its default, decoded in Dart so a malformed
      // `calendar_choices` gives `'{}'` instead of failing the upgrade. From v1
      // the settings table is created above with the column already (and is
      // empty), so only add it to a table that predates it.
      if (from >= 2 && from < 9) {
        await m.addColumn(storedSettings, storedSettings.defaultCalendarIds);
      }
      if (from < 9) {
        final rows = await customSelect(
          'SELECT id, calendar_choices FROM app_settings',
        ).get();
        for (final row in rows) {
          await customStatement(
            'UPDATE app_settings SET default_calendar_ids = ? WHERE id = ?',
            [
              backfillDefaultCalendarIds(row.read<String>('calendar_choices')),
              row.read<int>('id'),
            ],
          );
        }
      }
      // v9 -> v10 (V-ONB-9): settings gain `coach_mark_seen` (default false).
      // Installs that already finished onboarding never see the coach mark, so
      // their row is set to true. From v1 the settings table is created above
      // with the column already (and is empty), so only add it to a table that
      // predates it.
      if (from >= 2 && from < 10) {
        await m.addColumn(storedSettings, storedSettings.coachMarkSeen);
        await customStatement(
          'UPDATE app_settings SET coach_mark_seen = 1 WHERE has_onboarded = 1',
        );
      }
      // v10 -> v11 (B11): settings gain `auto_start_navigation` (default
      // false, so existing rows read false). From v1 the settings table is
      // created above with the column already, so only add it to a table that
      // predates it.
      if (from >= 2 && from < 11) {
        await m.addColumn(storedSettings, storedSettings.autoStartNavigation);
      }
      // v11 -> v12 (B14): cached events gain nullable latitude/longitude
      // (Apple Maps-picked places). From below v3 the table is created at full
      // shape above, so only add them to a table that predates them.
      if (from >= 3 && from < 12 && await _hasTable('cached_events')) {
        await m.addColumn(cachedEvents, cachedEvents.latitude);
        await m.addColumn(cachedEvents, cachedEvents.longitude);
      }
    },
  );

  /// Whether [name] exists. The v12 step checks it, because some v5-v10
  /// fixtures in the migration tests were hand-built without `cached_events`.
  Future<bool> _hasTable(String name) async {
    final rows = await customSelect(
      "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?",
      variables: [Variable.withString(name)],
    ).get();
    return rows.isNotEmpty;
  }
}
