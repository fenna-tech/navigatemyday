import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/places/models/place_category.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.inMemory());
  tearDown(() => db.close());

  test('schema version is 2 and the tables are created', () async {
    expect(db.schemaVersion, 2);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 2);

    final columns = await db
        .customSelect('PRAGMA table_info(saved_places)')
        .get();
    expect(columns.map((r) => r.read<String>('name')).toList(), [
      'id',
      'name',
      'address',
      'lat',
      'lng',
      'google_place_id',
      'coordinates_fetched_at',
      'category',
      'is_pinned',
      'siri_phrase',
      'created_at',
      'updated_at',
    ]);
  });

  test('defaults: category other, not pinned, nullable columns null', () async {
    await db
        .into(db.savedPlaces)
        .insert(
          SavedPlacesCompanion.insert(
            id: 'a',
            name: 'Home',
            address: '1 A St',
            createdAt: DateTime.utc(2026, 11, 15),
            updatedAt: DateTime.utc(2026, 11, 15),
          ),
        );
    final row = await db.select(db.savedPlaces).getSingle();
    expect(row.category, PlaceCategory.other);
    expect(row.isPinned, isFalse);
    expect(row.lat, isNull);
    expect(row.lng, isNull);
    expect(row.googlePlaceId, isNull);
    expect(row.coordinatesFetchedAt, isNull);
    expect(row.siriPhrase, isNull);
  });

  test('timestamps round-trip as UTC with millisecond precision', () async {
    final at = DateTime.utc(2026, 11, 15, 8, 30, 15, 123);
    await db
        .into(db.savedPlaces)
        .insert(
          SavedPlacesCompanion.insert(
            id: 'a',
            name: 'Home',
            address: '1 A St',
            createdAt: at,
            updatedAt: at,
          ),
        );
    final row = await db.select(db.savedPlaces).getSingle();
    expect(row.createdAt, at);
    expect(row.createdAt.isUtc, isTrue);
    expect(row.updatedAt.isUtc, isTrue);
  });

  test('a local DateTime is stored as the same instant', () async {
    final local = DateTime(2026, 11, 15, 8, 30);
    await db
        .into(db.savedPlaces)
        .insert(
          SavedPlacesCompanion.insert(
            id: 'a',
            name: 'Home',
            address: '1 A St',
            createdAt: local,
            updatedAt: local,
          ),
        );
    final row = await db.select(db.savedPlaces).getSingle();
    expect(row.createdAt.isAtSameMomentAs(local), isTrue);
  });

  test('an unknown stored category reads as other', () async {
    await db.customStatement(
      'INSERT INTO saved_places '
      '(id, name, address, category, created_at, updated_at) '
      "VALUES ('a', 'X', '1 A St', 'spaceship', 0, 0)",
    );
    final row = await db.select(db.savedPlaces).getSingle();
    expect(row.category, PlaceCategory.other);
  });

  test('CHECK constraints reject blank and over-long text', () async {
    Future<void> insert(String name, String address) => db.customStatement(
      'INSERT INTO saved_places (id, name, address, created_at, updated_at) '
      'VALUES (?, ?, ?, 0, 0)',
      [name.hashCode.toString(), name, address],
    );

    await expectLater(insert('   ', '1 A St'), throwsA(anything));
    await expectLater(insert('Home', '  '), throwsA(anything));
    await expectLater(insert('n' * 121, '1 A St'), throwsA(anything));
    await expectLater(insert('Home', 'a' * 401), throwsA(anything));
    await insert('n' * 120, 'a' * 400);
    expect(await db.select(db.savedPlaces).get(), hasLength(1));
  });

  test('the primary key rejects a duplicate id', () async {
    final companion = SavedPlacesCompanion.insert(
      id: 'a',
      name: 'Home',
      address: '1 A St',
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
    );
    await db.into(db.savedPlaces).insert(companion);
    await expectLater(
      db.into(db.savedPlaces).insert(companion),
      throwsA(anything),
    );
  });
}
