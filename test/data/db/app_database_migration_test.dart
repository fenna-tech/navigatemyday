// Migration v1 -> v2 (Settings S-R43): the settings table is added and the
// saved places of a v1 database survive. Migration v2 -> v3: the calendar
// cache tables are added and places and settings survive. Migration v7 -> v8
// (V-PL-21): place_pins and saved_places.icon. Migration v8 -> v9 (V-SET-10):
// app_settings.default_calendar_ids, backfilled from the primary calendars.
// Migration v9 -> v10 (V-ONB-9): app_settings.coach_mark_seen, true for
// installs that had already onboarded. Migration v10 -> v11 (B11-3):
// app_settings.auto_start_navigation, false for every install. Migration
// v11 -> v12 (B14): cached_events.latitude and longitude, null for every row.
import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/places/drift_place_pins_repository.dart';
import 'package:navigatemyday/data/places/models/place_category.dart';
import 'package:navigatemyday/theme/app_icons.dart';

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
AppDatabase _openV5({bool withPlaces = false}) {
  return AppDatabase(
    NativeDatabase.memory(
      setup: (raw) {
        raw.execute(_savedPlacesDdl);
        if (withPlaces) _insertV7Places(raw);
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

const _savedPlacesDdl = '''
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
''';

/// `app_settings` as it was at schemas 7 and 8 (no `default_calendar_ids`).
const _appSettingsV8Ddl = '''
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
            always_show_navigation INTEGER NOT NULL DEFAULT 0,
            has_onboarded INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY (id),
            CHECK (id = 1)
          )
        ''';

/// Places at schema 7: mixed pins and categories. Pin order by name
/// (case-insensitive), then created_at, then id: Bravo (b-1, created 5),
/// bravo (b-2, created 9), Charlie, delta.
void _insertV7Places(dynamic raw) {
  void insert(String id, String name, String category, int pinned, int at) {
    raw.execute(
      'INSERT INTO saved_places (id, name, address, category, is_pinned, '
      'lat, siri_phrase, google_place_id, created_at, updated_at) '
      "VALUES ('$id', '$name', '1 A St', '$category', $pinned, "
      "1.5, 'phrase $id', 'g-$id', $at, $at + 1)",
    );
  }

  insert('d', 'delta', 'fitness', 1, 1);
  insert('c', 'Charlie', 'clinic', 1, 2);
  insert('b-2', 'bravo', 'work', 1, 9);
  insert('b-1', 'Bravo', 'home', 1, 5);
  insert('u', 'Unpinned', 'other', 0, 3);
  insert('x', 'Legacy', 'gone-category', 0, 4);
}

/// The schema-7 database: `saved_places` with `is_pinned`, no `place_pins`.
AppDatabase _openV7() {
  return AppDatabase(
    NativeDatabase.memory(
      setup: (raw) {
        raw.execute(_savedPlacesDdl);
        raw.execute(_appSettingsV8Ddl);
        _insertV7Places(raw);
        raw.execute('PRAGMA user_version = 7');
      },
    ),
  );
}

Future<Map<String, int>> _pins(AppDatabase db) async => {
  for (final r in await db.select(db.placePins).get()) r.placeId: r.pinOrder,
};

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
    'place_pins',
    'saved_places',
  ];

  test('S-R43: opening a v1 database creates the settings table', () async {
    db = _openV1();
    expect(await _tables(db), containsAll(['app_settings', 'saved_places']));
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 11);
  });

  test('S-R43: saved places survive the upgrade unchanged', () async {
    db = _openV1();
    final place = await db.select(db.savedPlaces).getSingle();
    expect(place.id, 'p1');
    expect(place.name, 'Home');
    expect(place.address, '1 A St');
    expect(place.category, PlaceCategory.home);
    expect(await _pins(db), {'p1': 1});
    expect(place.icon, 'house');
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

  test('a new database has all six tables at version 11', () async {
    db = AppDatabase.inMemory();
    expect(await _tables(db), allTables);
  });

  group('v2 -> v3 (calendar cache)', () {
    test('creates only the three cache tables', () async {
      db = _openV2();
      expect(await _tables(db), allTables);
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 11);
      expect(await db.select(db.cachedEvents).get(), isEmpty);
      expect(await db.select(db.calendarSyncStates).get(), isEmpty);
      expect(await db.select(db.calendarCacheOwners).get(), isEmpty);
    });

    test('saved places and settings survive unchanged', () async {
      db = _openV2();
      final place = await db.select(db.savedPlaces).getSingle();
      expect(place.id, 'p1');
      expect(place.name, 'Home');
      expect(await _pins(db), {'p1': 1});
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

  group('v5 -> v9 (color_scheme, always_show_navigation)', () {
    test('a new database is at version 11', () async {
      db = AppDatabase.inMemory();
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 11);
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
      expect(version.read<int>('user_version'), 11);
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
      expect(version.read<int>('user_version'), 11);
    });
  });

  group('v7 -> v8 (place_pins, saved_places.icon)', () {
    test('pins are backfilled by name, then createdAt, then id', () async {
      db = _openV7();
      expect(await _pins(db), {'b-1': 1, 'b-2': 2, 'c': 3, 'd': 4});
    });

    test('icon is backfilled from the category', () async {
      db = _openV7();
      final icons = {
        for (final p in await db.select(db.savedPlaces).get()) p.id: p.icon,
      };
      expect(icons, {
        'd': 'barbell',
        'c': 'first-aid',
        'b-2': 'briefcase',
        'b-1': 'house',
        'u': isNull,
        'x': isNull,
      });
    });

    test('every backfilled icon is one of the picker keys', () async {
      db = _openV7();
      for (final p in await db.select(db.savedPlaces).get()) {
        if (p.icon != null) expect(AppIcons.placeIconKeys, contains(p.icon));
      }
    });

    test('is_pinned is gone and the other data is kept', () async {
      db = _openV7();
      final columns = await db
          .customSelect('PRAGMA table_info(saved_places)')
          .get();
      final names = columns.map((r) => r.read<String>('name')).toList();
      expect(names, isNot(contains('is_pinned')));
      expect(names, contains('icon'));
      final rows = await db.select(db.savedPlaces).get();
      expect(rows, hasLength(6));
      final b1 = rows.firstWhere((p) => p.id == 'b-1');
      expect(b1.name, 'Bravo');
      expect(b1.category, PlaceCategory.home);
      expect(b1.lat, 1.5);
      expect(b1.googlePlaceId, 'g-b-1');
      expect(b1.siriPhrase, 'phrase b-1');
      expect(b1.createdAt, DateTime.utc(1970, 1, 1, 0, 0, 0, 5));
      expect(b1.updatedAt, DateTime.utc(1970, 1, 1, 0, 0, 0, 6));
    });

    test('the upgraded table has the same columns as a new one', () async {
      db = _openV7();
      final fresh = AppDatabase.inMemory();
      addTearDown(fresh.close);
      for (final table in ['saved_places', 'place_pins']) {
        Future<List<String>> describe(AppDatabase d) async {
          final rows = await d.customSelect('PRAGMA table_info($table)').get();
          return [
            for (final r in rows)
              '${r.read<String>('name')} ${r.read<String>('type')} '
                  'notnull=${r.read<int>('notnull')} '
                  'pk=${r.read<int>('pk')}',
          ];
        }

        expect(await describe(db), await describe(fresh), reason: table);
      }
    });

    test('place_pins has a nullable group_id and missing_since; backfilled '
        'pins are private', () async {
      db = _openV7();
      final columns = {
        for (final r
            in await db.customSelect('PRAGMA table_info(place_pins)').get())
          r.read<String>('name'): r.read<int>('notnull'),
      };
      expect(columns['group_id'], 0);
      expect(columns['missing_since'], 0);
      final rows = await db.select(db.placePins).get();
      expect(rows, isNotEmpty);
      expect(rows.map((r) => r.groupId), everyElement(isNull));
      expect(rows.map((r) => r.missingSince), everyElement(isNull));
    });

    test('a database with no pinned places gets an empty place_pins', () async {
      db = _openV1(withPlace: false);
      expect(await _pins(db), isEmpty);
    });

    test('a pin appended after the upgrade follows the backfill', () async {
      db = _openV7();
      final repo = DriftPlacePinsRepository(db);
      expect((await repo.pin('u')).valueOrNull, 5);
    });

    test('v5 -> v9: places and settings migrate through every step', () async {
      db = _openV5(withPlaces: true);
      expect(await _pins(db), {'b-1': 1, 'b-2': 2, 'c': 3, 'd': 4});
      expect(await db.select(db.savedPlaces).get(), hasLength(6));
      final row = await db.select(db.storedSettings).getSingle();
      expect(row.colorScheme, 'earth');
      expect(row.alwaysShowNavigation, isFalse);
      expect(row.leaveByLeadMinutes, 20);
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 11);
    });
  });

  group('v8 -> v9 (default_calendar_ids)', () {
    const bothSources =
        '{"google": {"primaryId": "g-main", "extraIds": ["g-2"]},'
        ' "microsoft": {"primaryId": "ms-main", "extraIds": []}}';

    test('the column is added with the same shape as a new database', () async {
      db = _openV8(bothSources);
      final fresh = AppDatabase.inMemory();
      addTearDown(fresh.close);
      Future<List<String>> describe(AppDatabase d) async {
        final rows = await d
            .customSelect('PRAGMA table_info(app_settings)')
            .get();
        return [
          for (final r in rows)
            '${r.read<String>('name')} ${r.read<String>('type')} '
                'notnull=${r.read<int>('notnull')} '
                'dflt=${r.read<String?>('dflt_value')} pk=${r.read<int>('pk')}',
        ]..sort();
      }

      expect(await describe(db), await describe(fresh));
      expect(
        await describe(db),
        contains("default_calendar_ids TEXT notnull=1 dflt='{}' pk=0"),
      );
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 11);
    });

    test('each source primary becomes its default', () async {
      db = _openV8(bothSources);
      final row = await db.select(db.storedSettings).getSingle();
      expect(jsonDecode(row.defaultCalendarIds), {
        'google': 'g-main',
        'microsoft': 'ms-main',
      });
    });

    test(
      'a source with an empty primary or no choice gets no default',
      () async {
        db = _openV8(
          '{"google": {"primaryId": "", "extraIds": ["g-2"]},'
          ' "apple": {"primaryId": "a-1", "extraIds": []}}',
        );
        final row = await db.select(db.storedSettings).getSingle();
        expect(jsonDecode(row.defaultCalendarIds), {'apple': 'a-1'});
      },
    );

    test('an unknown source and a malformed entry are skipped', () async {
      db = _openV8(
        '{"yahoo": {"primaryId": "x", "extraIds": []},'
        ' "google": {"primaryId": 7},'
        ' "microsoft": {"primaryId": "ms-main", "extraIds": []}}',
      );
      final row = await db.select(db.storedSettings).getSingle();
      expect(jsonDecode(row.defaultCalendarIds), {'microsoft': 'ms-main'});
    });

    for (final bad in ['{not json', '[1, 2]', '', 'null']) {
      test('unreadable choices ($bad) give an empty object', () async {
        db = _openV8(bad);
        final row = await db.select(db.storedSettings).getSingle();
        expect(row.defaultCalendarIds, '{}');
      });
    }

    test('empty choices give an empty object', () async {
      db = _openV8('{}');
      final row = await db.select(db.storedSettings).getSingle();
      expect(row.defaultCalendarIds, '{}');
    });

    test('every other value is intact and the choices are unchanged', () async {
      db = _openV8(bothSources);
      final row = await db.select(db.storedSettings).getSingle();
      expect(row.id, 1);
      expect(row.mapsApp, 'googleMaps');
      expect(row.activeSource, 'google');
      expect(row.themePreference, 'dark');
      expect(row.colorScheme, 'dusk');
      expect(row.leaveByLeadMinutes, 20);
      expect(row.alwaysShowNavigation, isTrue);
      expect(row.use24HourTime, isTrue);
      expect(row.hasOnboarded, isTrue);
      expect(row.calendarChoices, bothSources);
    });

    test('v5 -> v9: the backfill runs after the earlier steps', () async {
      db = _openV5();
      final row = await db.select(db.storedSettings).getSingle();
      expect(row.defaultCalendarIds, '{}');
      expect(row.colorScheme, 'earth');
    });

    test('v1 -> v9: a fresh settings table has the default', () async {
      db = _openV1();
      expect(await db.select(db.storedSettings).get(), isEmpty);
      await db.customStatement(
        'INSERT INTO app_settings (id, maps_app, active_source, '
        'use24_hour_time) VALUES (1, ?, ?, 0)',
        ['appleMaps', 'apple'],
      );
      final row = await db.select(db.storedSettings).getSingle();
      expect(row.defaultCalendarIds, '{}');
    });
  });

  group('v9 -> v10 (coach_mark_seen)', () {
    test('the column is added with the same shape as a new database', () async {
      db = _openV9(hasOnboarded: 1);
      final fresh = AppDatabase.inMemory();
      addTearDown(fresh.close);
      Future<List<String>> describe(AppDatabase d) async {
        final rows = await d
            .customSelect('PRAGMA table_info(app_settings)')
            .get();
        return [
          for (final r in rows)
            '${r.read<String>('name')} ${r.read<String>('type')} '
                'notnull=${r.read<int>('notnull')} '
                'dflt=${r.read<String?>('dflt_value')} pk=${r.read<int>('pk')}',
        ]..sort();
      }

      expect(await describe(db), await describe(fresh));
      expect(
        await describe(db),
        contains('coach_mark_seen INTEGER notnull=1 dflt=0 pk=0'),
      );
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 11);
    });

    test('an onboarded install never sees the coach mark', () async {
      db = _openV9(hasOnboarded: 1);
      final row = await db.select(db.storedSettings).getSingle();
      expect(row.coachMarkSeen, isTrue);
    });

    test('an install that has not onboarded keeps the default', () async {
      db = _openV9(hasOnboarded: 0);
      final row = await db.select(db.storedSettings).getSingle();
      expect(row.coachMarkSeen, isFalse);
    });

    test('every other value is intact', () async {
      db = _openV9(hasOnboarded: 1);
      final row = await db.select(db.storedSettings).getSingle();
      expect(row.id, 1);
      expect(row.mapsApp, 'googleMaps');
      expect(row.activeSource, 'google');
      expect(row.themePreference, 'dark');
      expect(row.colorScheme, 'dusk');
      expect(row.leaveByLeadMinutes, 20);
      expect(row.alwaysShowNavigation, isTrue);
      expect(row.use24HourTime, isTrue);
      expect(row.hasOnboarded, isTrue);
      expect(row.defaultCalendarIds, '{"google":"g-main"}');
    });

    test('v1 -> v11: a fresh settings table has the default', () async {
      db = _openV1();
      await db.customStatement(
        'INSERT INTO app_settings (id, maps_app, active_source, '
        'use24_hour_time) VALUES (1, ?, ?, 0)',
        ['appleMaps', 'apple'],
      );
      final row = await db.select(db.storedSettings).getSingle();
      expect(row.coachMarkSeen, isFalse);
    });
  });

  group('v10 -> v11 (auto_start_navigation)', () {
    Future<List<String>> describe(AppDatabase d) async {
      final rows = await d
          .customSelect('PRAGMA table_info(app_settings)')
          .get();
      return [
        for (final r in rows)
          '${r.read<String>('name')} ${r.read<String>('type')} '
              'notnull=${r.read<int>('notnull')} '
              'dflt=${r.read<String?>('dflt_value')} pk=${r.read<int>('pk')}',
      ]..sort();
    }

    test('S-R46 (B11-R3): the column is added with the same shape as a new database', () async {
      db = _openV10();
      final fresh = AppDatabase.inMemory();
      addTearDown(fresh.close);

      expect(await describe(db), await describe(fresh));
      expect(
        await describe(db),
        contains('auto_start_navigation INTEGER notnull=1 dflt=0 pk=0'),
      );
    });

    test(
      'S-R46 (B11-R3): the database is at user_version 11 after the upgrade',
      () async {
        db = _openV10();
        final version = await db
            .customSelect('PRAGMA user_version')
            .getSingle();
        expect(version.read<int>('user_version'), 11);
      },
    );

    test('S-R46 (B11-R3): the upgraded row is intact, and autoStartNavigation is false', () async {
      db = _openV10();
      final row = await db.select(db.storedSettings).getSingle();
      expect(row.id, 1);
      expect(row.mapsApp, 'googleMaps');
      expect(row.activeSource, 'google');
      expect(row.themePreference, 'dark');
      expect(row.colorScheme, 'dusk');
      expect(row.leaveByLeadMinutes, 20);
      expect(row.alwaysShowNavigation, isTrue);
      expect(row.use24HourTime, isTrue);
      expect(row.hasOnboarded, isTrue);
      expect(row.coachMarkSeen, isTrue);
      expect(row.defaultCalendarIds, '{"google":"g-main"}');
      expect(row.autoStartNavigation, isFalse);
    });
  });

  group('v11 -> v12 (B14, cached_events coordinates)', () {
    test('B14-T3: the row is intact with null coordinates, the table matches a new database, coordinates store and read back, and the schema is version 12', () async {
      db = _openV11();
      final row = await db.select(db.cachedEvents).getSingle();
      expect(row.id, 'google:c:e');
      expect(row.title, 'Dentist');
      expect(row.startsAtMs, 1700000000000);
      expect(row.endsAtMs, 1700003600000);
      expect(row.latitude, isNull);
      expect(row.longitude, isNull);

      final fresh = AppDatabase.inMemory();
      addTearDown(fresh.close);
      Future<List<String>> describe(AppDatabase d) async {
        final rows = await d
            .customSelect('PRAGMA table_info(cached_events)')
            .get();
        return [
          for (final r in rows)
            '${r.read<String>('name')} ${r.read<String>('type')} '
                'notnull=${r.read<int>('notnull')} pk=${r.read<int>('pk')}',
        ];
      }

      expect(await describe(db), await describe(fresh));
      expect(
        await describe(db),
        containsAll([
          'latitude REAL notnull=0 pk=0',
          'longitude REAL notnull=0 pk=0',
        ]),
      );

      await db.customStatement(
        'INSERT INTO cached_events (id, source, calendar_id, title, '
        'starts_at_ms, ends_at_ms, calendar_name, color_value, fetched_at, '
        'latitude, longitude) '
        "VALUES ('apple:n', 'apple', 'c', 'Cafe', 1, 2, 'C', 0, 3, 41.9, 12.5)",
      );
      final added = await (db.select(
        db.cachedEvents,
      )..where((t) => t.id.equals('apple:n'))).getSingle();
      expect(added.latitude, 41.9);
      expect(added.longitude, 12.5);

      expect(db.schemaVersion, 12);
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
      expect(row.defaultCalendarIds, '{}');
      expect(row.coachMarkSeen, isFalse);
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
        raw.execute(_savedPlacesDdl);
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

/// The v8 schema: `app_settings` as it was at `user_version = 8` (no
/// `default_calendar_ids`), one row with [calendarChoices]. Only the settings
/// table is created; the v9 step touches nothing else.
AppDatabase _openV8(String calendarChoices) {
  return AppDatabase(
    NativeDatabase.memory(
      setup: (raw) {
        raw.execute(_appSettingsV8Ddl);
        raw.execute(
          'INSERT INTO app_settings (id, maps_app, active_source, '
          'use24_hour_time, theme_preference, color_scheme, '
          'always_show_navigation, leave_by_lead_minutes, has_onboarded, '
          "calendar_choices) VALUES (1, 'googleMaps', 'google', 1, 'dark', "
          "'dusk', 1, 20, 1, ?)",
          [calendarChoices],
        );
        raw.execute('PRAGMA user_version = 8');
      },
    ),
  );
}

/// The v9 schema: `app_settings` as it was at `user_version = 9` (no
/// `coach_mark_seen`), one row with `has_onboarded = [hasOnboarded]`.
AppDatabase _openV9({required int hasOnboarded}) {
  return AppDatabase(
    NativeDatabase.memory(
      setup: (raw) {
        raw.execute(
          _appSettingsV8Ddl.replaceFirst(
            "calendar_choices TEXT NOT NULL DEFAULT '{}',",
            "calendar_choices TEXT NOT NULL DEFAULT '{}',\n"
                "default_calendar_ids TEXT NOT NULL DEFAULT '{}',",
          ),
        );
        raw.execute(
          'INSERT INTO app_settings (id, maps_app, active_source, '
          'use24_hour_time, theme_preference, color_scheme, '
          'always_show_navigation, leave_by_lead_minutes, has_onboarded, '
          "default_calendar_ids) VALUES (1, 'googleMaps', 'google', 1, "
          "'dark', 'dusk', 1, 20, ?, '{\"google\":\"g-main\"}')",
          [hasOnboarded],
        );
        raw.execute('PRAGMA user_version = 9');
      },
    ),
  );
}

/// The v10 schema: `app_settings` as it was at `user_version = 10` (no
/// `auto_start_navigation`), one populated row with `has_onboarded = 1`.
AppDatabase _openV10() {
  return AppDatabase(
    NativeDatabase.memory(
      setup: (raw) {
        raw.execute(
          _appSettingsV8Ddl
              .replaceFirst(
                "calendar_choices TEXT NOT NULL DEFAULT '{}',",
                "calendar_choices TEXT NOT NULL DEFAULT '{}',\n"
                    "default_calendar_ids TEXT NOT NULL DEFAULT '{}',",
              )
              .replaceFirst(
                'has_onboarded INTEGER NOT NULL DEFAULT 0,',
                'has_onboarded INTEGER NOT NULL DEFAULT 0,\n'
                    'coach_mark_seen INTEGER NOT NULL DEFAULT 0 '
                    'CHECK (coach_mark_seen IN (0, 1)),',
              ),
        );
        raw.execute(
          'INSERT INTO app_settings (id, maps_app, active_source, '
          'use24_hour_time, theme_preference, color_scheme, '
          'always_show_navigation, leave_by_lead_minutes, has_onboarded, '
          'coach_mark_seen, default_calendar_ids) VALUES (1, ?, ?, 1, '
          "'dark', 'dusk', 1, 20, 1, 1, ?)",
          ['googleMaps', 'google', '{"google":"g-main"}'],
        );
        raw.execute('PRAGMA user_version = 10');
      },
    ),
  );
}

/// `app_settings` as it was at `user_version = 11` (with
/// `auto_start_navigation`, no coordinates anywhere).
const _appSettingsV11Ddl = '''
  CREATE TABLE app_settings (
    id INTEGER NOT NULL,
    default_travel_mode TEXT NOT NULL DEFAULT 'driving',
    maps_app TEXT NOT NULL,
    announce_destination INTEGER NOT NULL DEFAULT 0,
    leave_by_reminders INTEGER NOT NULL DEFAULT 1,
    leave_by_lead_minutes INTEGER NOT NULL DEFAULT 10,
    active_source TEXT NOT NULL,
    calendar_choices TEXT NOT NULL DEFAULT '{}',
    default_calendar_ids TEXT NOT NULL DEFAULT '{}',
    assisted_care_enabled INTEGER NOT NULL DEFAULT 0,
    simple_display INTEGER NOT NULL DEFAULT 1,
    show_later_today INTEGER NOT NULL DEFAULT 1,
    assisted_group_id TEXT NULL,
    theme_preference TEXT NOT NULL DEFAULT 'system',
    color_scheme TEXT NOT NULL DEFAULT 'earth',
    use24_hour_time INTEGER NOT NULL,
    show_page_bar INTEGER NOT NULL DEFAULT 0,
    always_show_navigation INTEGER NOT NULL DEFAULT 0,
    has_onboarded INTEGER NOT NULL DEFAULT 0,
    coach_mark_seen INTEGER NOT NULL DEFAULT 0 CHECK (coach_mark_seen IN (0, 1)),
    auto_start_navigation INTEGER NOT NULL DEFAULT 0
      CHECK (auto_start_navigation IN (0, 1)),
    PRIMARY KEY (id),
    CHECK (id = 1)
  )
''';

/// `cached_events` as it was at `user_version = 11` (no latitude or
/// longitude), from the table definition in `calendar_cache_tables.dart`.
const _cachedEventsV11Ddl = '''
  CREATE TABLE cached_events (
    id TEXT NOT NULL,
    source TEXT NOT NULL,
    calendar_id TEXT NOT NULL,
    title TEXT NOT NULL,
    location TEXT NULL,
    starts_at_ms INTEGER NOT NULL,
    ends_at_ms INTEGER NOT NULL,
    is_all_day INTEGER NOT NULL DEFAULT 0 CHECK (is_all_day IN (0, 1)),
    calendar_name TEXT NOT NULL,
    color_value INTEGER NOT NULL,
    is_writable INTEGER NOT NULL DEFAULT 1 CHECK (is_writable IN (0, 1)),
    group_name TEXT NULL,
    travel_mode_override TEXT NULL,
    fetched_at INTEGER NOT NULL,
    PRIMARY KEY (id)
  )
''';

/// The v11 schema: `app_settings` and `cached_events` as they were at
/// `user_version = 11`, one settings row and one cached event.
AppDatabase _openV11() {
  return AppDatabase(
    NativeDatabase.memory(
      setup: (raw) {
        raw.execute(_appSettingsV11Ddl);
        raw.execute(_cachedEventsV11Ddl);
        raw.execute(
          "INSERT INTO app_settings (id, maps_app, active_source, "
          "use24_hour_time, theme_preference, has_onboarded) "
          "VALUES (1, 'googleMaps', 'google', 1, 'dark', 1)",
        );
        raw.execute(
          "INSERT INTO cached_events (id, source, calendar_id, title, "
          "starts_at_ms, ends_at_ms, calendar_name, color_value, fetched_at) "
          "VALUES ('google:c:e', 'google', 'c', 'Dentist', 1700000000000, "
          "1700003600000, 'Primary', 16711680, 1700000000000)",
        );
        raw.execute('PRAGMA user_version = 11');
      },
    ),
  );
}
