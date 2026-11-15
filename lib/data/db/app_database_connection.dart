import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

/// Opens the on-device database file `navigatemyday.sqlite` in the app's
/// documents directory (drift_flutter resolves the path).
///
/// Separate from `app_database.dart` so the code generator never has to
/// analyze Flutter libraries (see `build.yaml`).
QueryExecutor openAppDatabaseConnection() =>
    driftDatabase(name: 'navigatemyday');
