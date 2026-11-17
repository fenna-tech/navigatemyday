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
  Future<Result<int, AppFailure>> pin(String placeId, {String? groupId}) async {
    final id = _validId(placeId);
    if (id case Err(:final error)) return Err(error);
    final trimmed = id.valueOrNull!;
    final String? group;
    if (groupId == null) {
      group = null;
    } else {
      final validGroup = _validId(groupId);
      if (validGroup case Err(:final error)) return Err(error);
      group = validGroup.valueOrNull!;
    }
    return _guard(
      () => _db.transaction<Result<int, AppFailure>>(() async {
        final existing = await (_db.select(
          _db.placePins,
        )..where((t) => t.placeId.equals(trimmed))).getSingleOrNull();
        if (existing != null) return Ok(existing.pinOrder);
        if (group == null && !(await _savedIds([trimmed])).contains(trimmed)) {
          return const Err(
            AppFailure.notFound(debugMessage: 'no saved place with this id'),
          );
        }
        final maxOrder = _db.placePins.pinOrder.max();
        final row = await (_db.selectOnly(
          _db.placePins,
        )..addColumns([maxOrder])).getSingle();
        final next = (row.read(maxOrder) ?? 0) + 1;
        await _db
            .into(_db.placePins)
            .insert(
              PlacePinsCompanion.insert(
                placeId: trimmed,
                pinOrder: next,
                groupId: Value(group),
              ),
            );
        return Ok(next);
      }),
    );
  }

  @override
  Future<Result<void, AppFailure>> setGroup(String placeId, String groupId) {
    final id = placeId.trim();
    final group = groupId.trim();
    return _guard(() async {
      await (_db.update(
        _db.placePins,
      )..where((t) => t.placeId.equals(id))).write(
        PlacePinsCompanion(
          groupId: Value(group),
          missingSince: const Value(null),
        ),
      );
      return const Ok<void, AppFailure>(null);
    });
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

  @override
  Future<Result<void, AppFailure>> removeShared({
    Iterable<String> placeIds = const [],
    Iterable<String> groupIds = const [],
  }) {
    final places = {for (final id in placeIds) id.trim()};
    final groups = {for (final id in groupIds) id.trim()};
    return _guard(() async {
      if (places.isEmpty && groups.isEmpty) {
        return const Ok<void, AppFailure>(null);
      }
      await _db.transaction(() async {
        final rows = await (_db.select(
          _db.placePins,
        )..where((t) => t.placeId.isIn(places) | t.groupId.isIn(groups))).get();
        await _drop(rows);
      });
      return const Ok<void, AppFailure>(null);
    });
  }

  @override
  Future<Result<void, AppFailure>> reconcileShared(
    SharedPinsSnapshot snapshot, {
    required DateTime now,
  }) {
    final groupOfPlace = <String, String>{
      for (final entry in snapshot.placeIdsByGroup.entries)
        for (final placeId in entry.value) placeId: entry.key,
    };
    return _guard(() async {
      await _db.transaction(() async {
        final rows = await _db.select(_db.placePins).get();
        final gone = <PlacePinRow>[];
        for (final row in rows) {
          final presentIn = groupOfPlace[row.placeId];
          if (presentIn != null) {
            if (row.groupId != presentIn || row.missingSince != null) {
              await _updatePin(
                row.placeId,
                PlacePinsCompanion(
                  groupId: Value(presentIn),
                  missingSince: const Value(null),
                ),
              );
            }
            continue;
          }
          final group = row.groupId;
          if (group == null) continue; // Private: reconciled locally.
          // Missing: its group is not among the user's groups (c), or its
          // place is absent from its group's full snapshot.
          final missing =
              !snapshot.groupIds.contains(group) ||
              snapshot.placeIdsByGroup.containsKey(group);
          final since = row.missingSince;
          if (!missing) {
            if (since != null) {
              await _updatePin(
                row.placeId,
                const PlacePinsCompanion(missingSince: Value(null)),
              );
            }
          } else if (since == null) {
            await _updatePin(
              row.placeId,
              PlacePinsCompanion(missingSince: Value(now.toUtc())),
            );
          } else if (now.difference(since) >= kPinMissingGrace) {
            gone.add(row); // Missing in two complete syncs 24 h apart.
          }
        }
        await _drop(gone);
      });
      return const Ok<void, AppFailure>(null);
    });
  }

  @override
  Future<Result<void, AppFailure>> removeOrphanedPrivatePins() {
    return _guard(() async {
      await _db.transaction(() async {
        final rows = await (_db.select(
          _db.placePins,
        )..where((t) => t.groupId.isNull())).get();
        final saved = await _savedIds([for (final r in rows) r.placeId]);
        final orphans = [
          for (final r in rows)
            if (!saved.contains(r.placeId)) r.placeId,
        ];
        if (orphans.isEmpty) return;
        await (_db.delete(
          _db.placePins,
        )..where((t) => t.placeId.isIn(orphans))).go();
      });
      return const Ok<void, AppFailure>(null);
    });
  }

  /// Removes [rows] inside the caller's transaction; a row whose id is a
  /// saved private place stays, as a private pin.
  Future<void> _drop(List<PlacePinRow> rows) async {
    if (rows.isEmpty) return;
    final saved = await _savedIds([for (final r in rows) r.placeId]);
    final delete = <String>[];
    for (final row in rows) {
      if (!saved.contains(row.placeId)) {
        delete.add(row.placeId);
      } else if (row.groupId != null || row.missingSince != null) {
        await _updatePin(
          row.placeId,
          const PlacePinsCompanion(
            groupId: Value(null),
            missingSince: Value(null),
          ),
        );
      }
    }
    if (delete.isEmpty) return;
    await (_db.delete(
      _db.placePins,
    )..where((t) => t.placeId.isIn(delete))).go();
  }

  Future<void> _updatePin(String placeId, PlacePinsCompanion changes) =>
      (_db.update(
        _db.placePins,
      )..where((t) => t.placeId.equals(placeId))).write(changes);

  /// The ids among [ids] that are saved private places.
  Future<Set<String>> _savedIds(List<String> ids) async {
    if (ids.isEmpty) return const <String>{};
    final query = _db.selectOnly(_db.savedPlaces)
      ..addColumns([_db.savedPlaces.id])
      ..where(_db.savedPlaces.id.isIn(ids));
    return {for (final row in await query.get()) row.read(_db.savedPlaces.id)!};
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
