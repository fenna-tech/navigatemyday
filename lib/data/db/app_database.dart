import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'package:navigatemyday/data/db/saved_places_table.dart';
import 'package:navigatemyday/data/places/models/place_category.dart';

part 'app_database.g.dart';

/// The app's SQLite database (drift).
///
/// Holds the private saved places. The on-device file is opened by
/// `openAppDatabaseConnection` (`app_database_connection.dart`), which is kept
/// out of this file because it imports Flutter; tests use [AppDatabase.inMemory].
@DriftDatabase(tables: [SavedPlaces])
class AppDatabase extends _$AppDatabase {
  /// Opens the database on [executor].
  AppDatabase(super.executor);

  /// A private in-memory database (tests). Gone when closed.
  AppDatabase.inMemory() : super(NativeDatabase.memory());

  /// Bump this and add a step to [migration] whenever a table changes.
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // Version 1 is the first schema, so there is nothing to upgrade from.
      // Add `if (from < 2) { ... }` steps here.
    },
  );
}
