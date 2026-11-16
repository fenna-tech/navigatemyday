import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

/// How long SQLite waits for a lock before failing with "database is locked".
/// The foreground app and the background refresh isolate open the same file;
/// with this they wait for each other instead of failing.
const int kDatabaseBusyTimeoutMs = 5000;

/// Opens the on-device database file `navigatemyday.sqlite` in the app's
/// documents directory (drift_flutter resolves the path), with a busy timeout
/// of [kDatabaseBusyTimeoutMs].
///
/// Separate from `app_database.dart` so the code generator never has to
/// analyze Flutter libraries (see `build.yaml`).
QueryExecutor openAppDatabaseConnection() => driftDatabase(
  name: 'navigatemyday',
  native: DriftNativeOptions(
    setup: (db) => db.execute('PRAGMA busy_timeout = $kDatabaseBusyTimeoutMs'),
  ),
);
