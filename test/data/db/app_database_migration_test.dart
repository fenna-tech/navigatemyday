// Migration v1 -> v2 (Settings S-R43): the settings table is added and the
// saved places of a v1 database survive. Migration v2 -> v3: the calendar
// cache tables are added and places and settings survive.
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/places/models/place_category.dart';

/// The v1 schema: only `saved_places`, `PRAGMA user_version = 1`.
AppDatabase _openV1({bool withPlace = true}) {
  return AppDatabase(
    NativeDatabase.memory(
      setup: (raw) {
        raw.execute('''
          CREATE TABLE saved_places (
            id TEXT NOT NULL,
            name TEXT NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 120),
            address TEXT NOT NULL CHECK (length(trim(address)) BETWEEN 1 AND 400),
            lat REAL NULL,
            lng REAL NULL,
            google_place_id TEXT NULL,
            coordinates_fetched_at INTEGER NULL,
            category TEXT NOT NULL DEFAULT 'other',
            is_pinned INTEGER NOT NULL DEFAULT 0 CHECK (is_pinned IN (0, 1)),
            siri_phrase TEXT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            PRIMARY KEY (id)
          )
        ''');
        if (withPlace) {
          raw.execute(
            "INSERT INTO saved_places (id, name, address, category, "
            "is_pinned, created_at, updated_at) "
            "VALUES ('p1', 'Home', '1 A St', 'home', 1, 1000, 2000)",
          );
        }
        raw.execute('PRAGMA user_version = 1');
      },
    ),
  );
}

/// The v2 schema: `saved_places` and `app_settings`, `user_version = 2`, one
/// place and one settings row.
AppDatabase _openV2() {
  return AppDatabase(
    NativeDatabase.memory(
      setup: (raw) {
        raw.execute('''
          CREATE TABLE saved_places (
            id TEXT NOT NULL,
            name TEXT NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 120),
            address TEXT NOT NULL CHECK (length(trim(address)) BETWEEN 1 AND 400),
            lat REAL NULL,
            lng REAL NULL,
            google_place_id TEXT NULL,
            coordinates_fetched_at INTEGER NULL,
            category TEXT NOT NULL DEFAULT 'other',
            is_pinned INTEGER NOT NULL DEFAULT 0 CHECK (is_pinned IN (0, 1)),
            siri_phrase TEXT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            PRIMARY KEY (id)
          )
        ''');
        raw.execute('''
          CREATE TABLE app_settings (
            id INTEGER NOT NULL,
            default_travel_mode TEXT NOT NULL DEFAULT 'driving',
            maps_app TEXT NOT NULL,
            leave_by_reminders INTEGER NOT NULL DEFAULT 1,
            active_source TEXT NOT NULL,
            calendar_choices TEXT NOT NULL DEFAULT '{}',
            assisted_care_enabled INTEGER NOT NULL DEFAULT 0,
            simple_display INTEGER NOT NULL DEFAULT 1,
            show_later_today INTEGER NOT NULL DEFAULT 1,
            assisted_group_id TEXT NULL,
            theme_preference TEXT NOT NULL DEFAULT 'system',
            use24_hour_time INTEGER NOT NULL,
            show_page_bar INTEGER NOT NULL DEFAULT 0,
            has_onboarded INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY (id),
            CHECK (id = 1)
          )
        ''');
        raw.execute(
          "INSERT INTO saved_places (id, name, address, category, "
          "is_pinned, created_at, updated_at) "
          "VALUES ('p1', 'Home', '1 A St', 'home', 1, 1000, 2000)",
        );
        raw.execute(
          "INSERT INTO app_settings (id, maps_app, active_source, "
          "use24_hour_time, theme_preference, has_onboarded) "
          "VALUES (1, 'appleMaps', 'google', 1, 'dark', 1)",
        );
        raw.execute('PRAGMA user_version = 2');
      },
    ),
  );
}

/// The v5 schema: `saved_places` is not needed here, only `app_settings` as it
/// was at `user_version = 5` (no `color_scheme`), with one row.
AppDatabase _openV5() {
  return AppDatabase(
    NativeDatabase.memory(
      setup: (raw) {
        raw.execute('''
          CREATE TABLE app_settings (
            id INTEGER NOT NULL,
            default_travel_mode TEXT NOT NULL DEFAULT 'driving',
            maps_app TEXT NOT NULL,
            announce_destination INTEGER NOT NULL DEFAULT 0,
            leave_by_reminders INTEGER NOT NULL DEFAULT 1,
            leave_by_lead_minutes INTEGER NOT NULL DEFAULT 10,
            active_source TEXT NOT NULL,
            calendar_choices TEXT NOT NULL DEFAULT '{}',
            assisted_care_enabled INTEGER NOT NULL DEFAULT 0,
            simple_display INTEGER NOT NULL DEFAULT 1,
            show_later_today INTEGER NOT NULL DEFAULT 1,
            assisted_group_id TEXT NULL,
            theme_preference TEXT NOT NULL DEFAULT 'system',
            use24_hour_time INTEGER NOT NULL,
            show_page_bar INTEGER NOT NULL DEFAULT 0,
            has_onboarded INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY (id),
            CHECK (id = 1)
          )
        ''');
        raw.execute(
          "INSERT INTO app_settings (id, maps_app, active_source, "
          "use24_hour_time, theme_preference, leave_by_lead_minutes, "
          "has_onboarded) VALUES (1, 'googleMaps', 'google', 1, 'dark', 20, 1)",
        );
        raw.execute('PRAGMA user_version = 5');
      },
    ),
  );
}

Future<List<String>> _tables(AppDatabase db) async {
  final rows = await db
      .customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite_%' ORDER BY name",
      )
      .get();
  return rows.map((r) => r.read<String>('name')).toList();
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  tearDown(() => db.close());

  const allTables = [
    'app_settings',
    'cached_events',
    'calendar_cache_owners',
    'calendar_sync_states',
    'saved_places',
  ];

  test('S-R43: opening a v1 database creates the settings table', () async {
    db = _openV1();
    expect(await _tables(db), containsAll(['app_settings', 'saved_places']));
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 7);
  });

  test('S-R43: saved places survive the upgrade unchanged', () async {
    db = _openV1();
    final place = await db.select(db.savedPlaces).getSingle();
    expect(place.id, 'p1');
    expect(place.name, 'Home');
    expect(place.address, '1 A St');
    expect(place.category, PlaceCategory.home);
    expect(place.isPinned, isTrue);
    expect(place.createdAt, DateTime.utc(1970, 1, 1, 0, 0, 1));
    expect(place.updatedAt, DateTime.utc(1970, 1, 1, 0, 0, 2));
  });

  test(
    'S-R42: after the upgrade nothing is stored, so load starts fresh',
    () async {
      db = _openV1();
      expect(await db.select(db.storedSettings).get(), isEmpty);
    },
  );

  test(
    'the upgraded settings table has the same columns as a new one',
    () async {
      db = _openV1();
      final upgraded = await db
          .customSelect('PRAGMA table_info(app_settings)')
          .get();
      final fresh = AppDatabase.inMemory();
      addTearDown(fresh.close);
      final created = await fresh
          .customSelect('PRAGMA table_info(app_settings)')
          .get();
      List<String> describe(List rows) => [
        for (final r in rows)
          '${r.read<String>('name')} ${r.read<String>('type')} '
              'notnull=${r.read<int>('notnull')} pk=${r.read<int>('pk')}',
      ];
      expect(describe(upgraded), describe(created));
      expect(describe(upgraded), isNotEmpty);
    },
  );

  test('a v1 database with no places upgrades too', () async {
    db = _openV1(withPlace: false);
    expect(await db.select(db.savedPlaces).get(), isEmpty);
    expect(await _tables(db), contains('app_settings'));
  });

  test('a new database has all five tables at version 6', () async {
    db = AppDatabase.inMemory();
    expect(await _tables(db), allTables);
  });

  group('v2 -> v3 (calendar cache)', () {
    test('creates only the three cache tables', () async {
      db = _openV2();
      expect(await _tables(db), allTables);
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 7);
      expect(await db.select(db.cachedEvents).get(), isEmpty);
      expect(await db.select(db.calendarSyncStates).get(), isEmpty);
      expect(await db.select(db.calendarCacheOwners).get(), isEmpty);
    });

    test('saved places and settings survive unchanged', () async {
      db = _openV2();
      final place = await db.select(db.savedPlaces).getSingle();
      expect(place.id, 'p1');
      expect(place.name, 'Home');
      expect(place.isPinned, isTrue);
      final settings = await db.select(db.storedSettings).getSingle();
      expect(settings.activeSource, 'google');
      expect(settings.themePreference, 'dark');
      expect(settings.hasOnboarded, isTrue);
    });

    test('the upgraded cache tables match a new database', () async {
      db = _openV2();
      final fresh = AppDatabase.inMemory();
      addTearDown(fresh.close);
      for (final table in [
        'cached_events',
        'calendar_sync_states',
        'calendar_cache_owners',
      ]) {
        Future<List<String>> describe(AppDatabase d) async {
          final rows = await d.customSelect('PRAGMA table_info($table)').get();
          return [
            for (final r in rows)
              '${r.read<String>('name')} ${r.read<String>('type')} '
                  'notnull=${r.read<int>('notnull')} pk=${r.read<int>('pk')}',
          ];
        }

        expect(await describe(db), await describe(fresh), reason: table);
        expect(await describe(db), isNotEmpty);
      }
    });

    test('the upgraded database accepts cached events', () async {
      db = _openV2();
      await db.customStatement(
        'INSERT INTO cached_events (id, source, calendar_id, title, '
        'starts_at_ms, ends_at_ms, calendar_name, color_value, fetched_at) '
        "VALUES ('google:c:e', 'google', 'c', 'T', 1, 2, 'C', 0, 3)",
      );
      final row = await db.select(db.cachedEvents).getSingle();
      expect(row.id, 'google:c:e');
      expect(row.isAllDay, isFalse);
      expect(row.isWritable, isTrue);
    });

    test(
      'the upgraded database accepts a cache owner, one per source',
      () async {
        db = _openV2();
        final owners = db.calendarCacheOwners;
        await db
            .into(owners)
            .insertOnConflictUpdate(
              CalendarCacheOwnersCompanion.insert(
                source: 'google',
                accountId: 'a',
              ),
            );
        await db
            .into(owners)
            .insertOnConflictUpdate(
              CalendarCacheOwnersCompanion.insert(
                source: 'google',
                accountId: 'b',
              ),
            );
        expect((await db.select(owners).getSingle()).accountId, 'b');
      },
    );
  });

  test('v3 -> v4: announce_destination is added and reads false', () async {
    db = _openV2();
    final settings = await db.select(db.storedSettings).getSingle();
    expect(settings.announceDestination, isFalse);
    expect(settings.leaveByLeadMinutes, 10);
    expect(settings.themePreference, 'dark');
  });

  group('v5 -> v7 (color_scheme, always_show_navigation)', () {
    test('a new database is at version 7', () async {
      db = AppDatabase.inMemory();
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 7);
    });

    test('the row survives and colorScheme reads earth', () async {
      db = _openV5();
      final row = await db.select(db.storedSettings).getSingle();
      expect(row.colorScheme, 'earth');
      expect(row.mapsApp, 'googleMaps');
      expect(row.activeSource, 'google');
      expect(row.themePreference, 'dark');
      expect(row.leaveByLeadMinutes, 20);
      expect(row.use24HourTime, isTrue);
      expect(row.hasOnboarded, isTrue);
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 7);
    });

    test('the upgraded table has the same columns as a new one', () async {
      db = _openV5();
      final fresh = AppDatabase.inMemory();
      addTearDown(fresh.close);
      Future<List<String>> describe(AppDatabase d) async {
        final rows = await d
            .customSelect('PRAGMA table_info(app_settings)')
            .get();
        return [
          for (final r in rows)
            '${r.read<String>('name')} ${r.read<String>('type')} '
                'notnull=${r.read<int>('notnull')} pk=${r.read<int>('pk')}',
        ]..sort();
      }

      expect(await describe(db), await describe(fresh));
    });
  });

  group('v6 -> v7 (always_show_navigation)', () {
    test('the row survives and alwaysShowNavigation reads false', () async {
      db = _openV6();
      final row = await db.select(db.storedSettings).getSingle();
      expect(row.alwaysShowNavigation, isFalse);
      expect(row.colorScheme, 'dusk');
      expect(row.mapsApp, 'googleMaps');
      expect(row.themePreference, 'dark');
      expect(row.leaveByLeadMinutes, 20);
      expect(row.hasOnboarded, isTrue);
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 7);
    });
  });

  group('app_settings table', () {
    setUp(() => db = AppDatabase.inMemory());

    Future<void> insert(int id) => db.customStatement(
      'INSERT INTO app_settings (id, maps_app, active_source, '
      'use24_hour_time) VALUES (?, ?, ?, ?)',
      [id, 'appleMaps', 'apple', 0],
    );

    test('S-R42: the column defaults match the legacy defaults', () async {
      await insert(1);
      final row = await db.select(db.storedSettings).getSingle();
      expect(row.defaultTravelMode, 'driving');
      expect(row.leaveByReminders, isTrue);
      expect(row.calendarChoices, '{}');
      expect(row.assistedCareEnabled, isFalse);
      expect(row.simpleDisplay, isTrue);
      expect(row.showLaterToday, isTrue);
      expect(row.assistedGroupId, isNull);
      expect(row.themePreference, 'system');
      expect(row.showPageBar, isFalse);
      expect(row.announceDestination, isFalse);
      expect(row.leaveByLeadMinutes, 10);
      expect(row.colorScheme, 'earth');
      expect(row.alwaysShowNavigation, isFalse);
      // S-R2: onboarding has not been completed.
      expect(row.hasOnboarded, isFalse);
    });

    test('there is only ever one row: id must be 1', () async {
      await expectLater(insert(2), throwsA(anything));
      await insert(1);
      await expectLater(insert(1), throwsA(anything));
      expect(await db.select(db.storedSettings).get(), hasLength(1));
    });
  });
}

/// The v6 schema: `app_settings` with `color_scheme` but no
/// `always_show_navigation`, with one row.
AppDatabase _openV6() {
  return AppDatabase(
    NativeDatabase.memory(
      setup: (raw) {
        raw.execute('''
          CREATE TABLE app_settings (
            id INTEGER NOT NULL,
            default_travel_mode TEXT NOT NULL DEFAULT 'driving',
            maps_app TEXT NOT NULL,
            announce_destination INTEGER NOT NULL DEFAULT 0,
            leave_by_reminders INTEGER NOT NULL DEFAULT 1,
            leave_by_lead_minutes INTEGER NOT NULL DEFAULT 10,
            active_source TEXT NOT NULL,
            calendar_choices TEXT NOT NULL DEFAULT '{}',
            assisted_care_enabled INTEGER NOT NULL DEFAULT 0,
            simple_display INTEGER NOT NULL DEFAULT 1,
            show_later_today INTEGER NOT NULL DEFAULT 1,
            assisted_group_id TEXT NULL,
            theme_preference TEXT NOT NULL DEFAULT 'system',
            color_scheme TEXT NOT NULL DEFAULT 'earth',
            use24_hour_time INTEGER NOT NULL,
            show_page_bar INTEGER NOT NULL DEFAULT 0,
            has_onboarded INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY (id),
            CHECK (id = 1)
          )
        ''');
        raw.execute(
          "INSERT INTO app_settings (id, maps_app, active_source, "
          "use24_hour_time, theme_preference, color_scheme, "
          "leave_by_lead_minutes, has_onboarded) "
          "VALUES (1, 'googleMaps', 'google', 1, 'dark', 'dusk', 20, 1)",
        );
        raw.execute('PRAGMA user_version = 6');
      },
    ),
  );
}
