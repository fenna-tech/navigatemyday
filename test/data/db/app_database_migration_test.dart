// Migration v1 -> v2 (Settings S-R43): the settings table is added and the
// saved places of a v1 database survive.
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

  test('S-R43: opening a v1 database creates the settings table', () async {
    db = _openV1();
    expect(await _tables(db), ['app_settings', 'saved_places']);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 2);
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

  test('a new database has both tables at version 2', () async {
    db = AppDatabase.inMemory();
    expect(await _tables(db), ['app_settings', 'saved_places']);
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
