import 'dart:async';

import 'package:drift/drift.dart';

import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/http/uuid_v4.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/place_validation.dart';
import 'package:navigatemyday/data/places/places_repository.dart';
import 'package:navigatemyday/data/result.dart';

/// Maps a storage error to [AppFailure.storage]. Only the exception type is
/// kept: SQLite messages can quote the stored values (names, addresses).
AppFailure mapPlacesStorageError(Object error) {
  if (error is AppFailure) return error;
  return AppFailure.storage(debugMessage: error.runtimeType.toString());
}

/// [PlacesRepository] over the drift [AppDatabase] (table `saved_places`).
class DriftPlacesRepository implements PlacesRepository {
  DriftPlacesRepository(
    this._db, {
    this._clock = const SystemClock(),
    String Function()? newId,
  }) : _newId = newId ?? uuidV4;

  final AppDatabase _db;
  final Clock _clock;
  final String Function() _newId;

  static SavedPlace _toModel(SavedPlaceRow row) => SavedPlace(
    id: row.id,
    name: row.name,
    address: row.address,
    lat: row.lat,
    lng: row.lng,
    googlePlaceId: row.googlePlaceId,
    coordinatesFetchedAt: row.coordinatesFetchedAt,
    category: row.category,
    isPinned: row.isPinned,
    siriPhrase: row.siriPhrase,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );

  SimpleSelectStatement<$SavedPlacesTable, SavedPlaceRow> _selectAll() =>
      _db.select(_db.savedPlaces)..orderBy([
        (t) => OrderingTerm.asc(t.createdAt),
        (t) => OrderingTerm.asc(t.id),
      ]);

  @override
  Stream<Result<List<SavedPlace>, AppFailure>> watchAll() {
    return _selectAll().watch().transform(
      StreamTransformer<
        List<SavedPlaceRow>,
        Result<List<SavedPlace>, AppFailure>
      >.fromHandlers(
        handleData: (rows, sink) {
          try {
            sink.add(Ok(rows.map(_toModel).toList(growable: false)));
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
  Future<Result<List<SavedPlace>, AppFailure>> getAll() => _guard(() async {
    final rows = await _selectAll().get();
    return Ok(rows.map(_toModel).toList(growable: false));
  });

  @override
  Future<Result<SavedPlace?, AppFailure>> getById(String id) =>
      _guard(() async {
        final row = await (_db.select(
          _db.savedPlaces,
        )..where((t) => t.id.equals(id))).getSingleOrNull();
        return Ok(row == null ? null : _toModel(row));
      });

  @override
  Future<Result<SavedPlace, AppFailure>> create({
    String? id,
    required String name,
    required String address,
    double? lat,
    double? lng,
    String? googlePlaceId,
    PlaceCategory category = PlaceCategory.other,
    bool isPinned = false,
    String? siriPhrase,
  }) async {
    final fields = validatePlaceFields(
      name: name,
      address: address,
      lat: lat,
      lng: lng,
      googlePlaceId: googlePlaceId,
      siriPhrase: siriPhrase,
    );
    if (fields case Err(:final error)) return Err(error);
    final requested = validateRequestedId(id);
    if (requested case Err(:final error)) return Err(error);
    final valid = fields.valueOrNull!;
    final storedId = requested.valueOrNull ?? _newId();
    final now = _clock.now().toUtc();
    final place = SavedPlace(
      id: storedId,
      name: valid.name,
      address: valid.address,
      lat: valid.lat,
      lng: valid.lng,
      googlePlaceId: valid.googlePlaceId,
      coordinatesFetchedAt: fetchedAtForNew(valid, now),
      category: category,
      isPinned: isPinned,
      siriPhrase: valid.siriPhrase,
      createdAt: now,
      updatedAt: now,
    );
    return _guard(
      () => _db.transaction<Result<SavedPlace, AppFailure>>(() async {
        final existing = await (_db.select(
          _db.savedPlaces,
        )..where((t) => t.id.equals(storedId))).getSingleOrNull();
        if (existing != null) {
          return const Err(
            AppFailure.conflict(debugMessage: 'a place with this id exists'),
          );
        }
        await _db
            .into(_db.savedPlaces)
            .insert(
              SavedPlacesCompanion.insert(
                id: place.id,
                name: place.name,
                address: place.address,
                lat: Value(place.lat),
                lng: Value(place.lng),
                googlePlaceId: Value(place.googlePlaceId),
                coordinatesFetchedAt: Value(place.coordinatesFetchedAt),
                category: Value(place.category),
                isPinned: Value(place.isPinned),
                siriPhrase: Value(place.siriPhrase),
                createdAt: place.createdAt,
                updatedAt: place.updatedAt,
              ),
            );
        return Ok(place);
      }),
    );
  }

  @override
  Future<Result<SavedPlace, AppFailure>> update(SavedPlace place) async {
    final fields = validatePlaceFields(
      name: place.name,
      address: place.address,
      lat: place.lat,
      lng: place.lng,
      googlePlaceId: place.googlePlaceId,
      siriPhrase: place.siriPhrase,
    );
    if (fields case Err(:final error)) return Err(error);
    final valid = fields.valueOrNull!;
    final now = _clock.now().toUtc();
    return _guard(
      () => _db.transaction<Result<SavedPlace, AppFailure>>(() async {
        final existing = await (_db.select(
          _db.savedPlaces,
        )..where((t) => t.id.equals(place.id))).getSingleOrNull();
        if (existing == null) {
          return const Err(
            AppFailure.notFound(debugMessage: 'no place with this id'),
          );
        }
        final fetchedAt = fetchedAtForUpdate(
          existing: _toModel(existing),
          fields: valid,
          now: now,
        );
        await (_db.update(
          _db.savedPlaces,
        )..where((t) => t.id.equals(place.id))).write(
          SavedPlacesCompanion(
            name: Value(valid.name),
            address: Value(valid.address),
            lat: Value(valid.lat),
            lng: Value(valid.lng),
            googlePlaceId: Value(valid.googlePlaceId),
            coordinatesFetchedAt: Value(fetchedAt),
            category: Value(place.category),
            isPinned: Value(place.isPinned),
            siriPhrase: Value(valid.siriPhrase),
            updatedAt: Value(now),
          ),
        );
        return Ok(
          _toModel(existing).copyWith(
            name: valid.name,
            address: valid.address,
            lat: valid.lat,
            lng: valid.lng,
            googlePlaceId: valid.googlePlaceId,
            coordinatesFetchedAt: fetchedAt,
            category: place.category,
            isPinned: place.isPinned,
            siriPhrase: valid.siriPhrase,
            updatedAt: now,
          ),
        );
      }),
    );
  }

  @override
  Future<Result<SavedPlace, AppFailure>> updateCoordinates(
    String id, {
    required double? lat,
    required double? lng,
  }) async {
    final coordinates = validateCoordinates(lat: lat, lng: lng);
    if (coordinates case Err(:final error)) return Err(error);
    final now = _clock.now().toUtc();
    return _guard(
      () => _db.transaction<Result<SavedPlace, AppFailure>>(() async {
        final existing = await (_db.select(
          _db.savedPlaces,
        )..where((t) => t.id.equals(id))).getSingleOrNull();
        if (existing == null) {
          return const Err(
            AppFailure.notFound(debugMessage: 'no place with this id'),
          );
        }
        final fetchedAt = lat == null ? null : now;
        await (_db.update(
          _db.savedPlaces,
        )..where((t) => t.id.equals(id))).write(
          SavedPlacesCompanion(
            lat: Value(lat),
            lng: Value(lng),
            coordinatesFetchedAt: Value(fetchedAt),
          ),
        );
        return Ok(
          _toModel(existing)
              .copyWith(lat: lat, lng: lng, coordinatesFetchedAt: fetchedAt),
        );
      }),
    );
  }

  @override
  Future<Result<void, AppFailure>> delete(String id) => _guard(() async {
    await (_db.delete(_db.savedPlaces)..where((t) => t.id.equals(id))).go();
    return const Ok<void, AppFailure>(null);
  });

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
