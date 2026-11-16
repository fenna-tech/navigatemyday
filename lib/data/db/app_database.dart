import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'package:navigatemyday/data/db/app_settings_table.dart';
import 'package:navigatemyday/data/db/saved_places_table.dart';
import 'package:navigatemyday/data/places/models/place_category.dart';

part 'app_database.g.dart';

/// The app's SQLite database (drift).
///
/// Holds the private saved places (v1) and the user's settings (v2). The
/// on-device file is opened by `openAppDatabaseConnection`
/// (`app_database_connection.dart`), which is kept out of this file because it
/// imports Flutter; tests use [AppDatabase.inMemory].
@DriftDatabase(tables: [SavedPlaces, StoredSettings])
class AppDatabase extends _$AppDatabase {
  /// Opens the database on [executor].
  AppDatabase(super.executor);

  /// A private in-memory database (tests). Gone when closed.
  AppDatabase.inMemory() : super(NativeDatabase.memory());

  /// Bump this and add a step to [migration] whenever a table changes.
  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // v1 -> v2: the settings table (Settings S-R43). Saved places are kept.
      if (from < 2) {
        await m.createTable(storedSettings);
      }
      // Add `if (from < 3) { ... }` steps here.
    },
  );
}
