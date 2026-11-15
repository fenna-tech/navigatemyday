import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/db/app_database_connection.dart';

// Hand-written (not `@riverpod`) on purpose: the connection imports
// `drift_flutter`, which pulls in Flutter libraries that use Dart 3.13 dot
// shorthands and crash riverpod_generator's analyzer (see build.yaml).

/// The app database, opened on first read and closed when the container is
/// disposed. Not read in the demo profile (it uses the fake repository).
/// Tests override it with `AppDatabase.inMemory()`.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase(openAppDatabaseConnection());
  ref.onDispose(database.close);
  return database;
});
