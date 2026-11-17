import 'dart:async';

import 'package:drift/drift.dart';

import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/drift_places_repository.dart'
    show mapPlacesStorageError;
import 'package:navigatemyday/data/places/place_pins_repository.dart';
import 'package:navigatemyday/data/places/place_validation.dart';
import 'package:navigatemyday/data/result.dart';

/// [PlacePinsRepository] over the drift [AppDatabase] (table `place_pins`).
class DriftPlacePinsRepository implements PlacePinsRepository {
  DriftPlacePinsRepository(this._db);

  final AppDatabase _db;

  static Map<String, int> _toMap(List<PlacePinRow> rows) =>
      Map.unmodifiable({for (final row in rows) row.placeId: row.pinOrder});

  @override
  Stream<Result<Map<String, int>, AppFailure>> watchPins() {
    return _db
        .select(_db.placePins)
        .watch()
        .transform(
          StreamTransformer<
            List<PlacePinRow>,
            Result<Map<String, int>, AppFailure>
          >.fromHandlers(
            handleData: (rows, sink) {
              try {
                sink.add(Ok(_toMap(rows)));
              } on Object catch (e) {
                sink.add(Err(mapPlacesStorageError(e)));
              }
            },
            handleError: (error, stackTrace, sink) {
              sink.add(Err(mapPlacesStorageError(error)));
            },
          ),
        );
  }

  @override
  Future<Result<int, AppFailure>> pin(String placeId) async {
    final id = _validId(placeId);
    if (id case Err(:final error)) return Err(error);
    final trimmed = id.valueOrNull!;
    return _guard(
      () => _db.transaction<Result<int, AppFailure>>(() async {
        final existing = await (_db.select(
          _db.placePins,
        )..where((t) => t.placeId.equals(trimmed))).getSingleOrNull();
        if (existing != null) return Ok(existing.pinOrder);
        final maxOrder = _db.placePins.pinOrder.max();
        final row = await (_db.selectOnly(
          _db.placePins,
        )..addColumns([maxOrder])).getSingle();
        final next = (row.read(maxOrder) ?? 0) + 1;
        await _db
            .into(_db.placePins)
            .insert(
              PlacePinsCompanion.insert(placeId: trimmed, pinOrder: next),
            );
        return Ok(next);
      }),
    );
  }

  @override
  Future<Result<void, AppFailure>> unpin(String placeId) => unpinAll([placeId]);

  @override
  Future<Result<void, AppFailure>> unpinAll(Iterable<String> placeIds) {
    final ids = [for (final id in placeIds) id.trim()];
    return _guard(() async {
      if (ids.isEmpty) return const Ok<void, AppFailure>(null);
      await _db.transaction(() async {
        await (_db.delete(
          _db.placePins,
        )..where((t) => t.placeId.isIn(ids))).go();
      });
      return const Ok<void, AppFailure>(null);
    });
  }

  Result<String, AppFailure> _validId(String placeId) {
    final trimmed = placeId.trim();
    if (trimmed.isEmpty) {
      return const Err(
        AppFailure.badRequest(
          serverCode: kPlaceIdInvalid,
          debugMessage: 'id must not be blank',
        ),
      );
    }
    return Ok(trimmed);
  }

  Future<Result<T, AppFailure>> _guard<T>(
    Future<Result<T, AppFailure>> Function() body,
  ) async {
    try {
      return await body();
    } on Object catch (e) {
      return Err(mapPlacesStorageError(e));
    }
  }
}
