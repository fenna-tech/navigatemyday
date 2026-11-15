import 'dart:async';

import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/fakes/sample_places.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/http/uuid_v4.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/place_validation.dart';
import 'package:navigatemyday/data/places/places_repository.dart';
import 'package:navigatemyday/data/result.dart';

/// In-memory [PlacesRepository] with the same contract as the drift one
/// (validation, trimming, UTC timestamps, ordering, idempotent delete).
/// Demo flavor and tests only.
///
/// Set [readFailure] or [writeFailure] to make calls return that failure.
class FakePlacesRepository implements PlacesRepository {
  FakePlacesRepository({
    this._clock = const SystemClock(),
    List<SavedPlace> seed = const [],
    String Function()? newId,
    this._readFailure,
    this.writeFailure,
  }) : _newId = newId ?? uuidV4 {
    for (final place in seed) {
      _places[place.id] = place;
    }
  }

  /// Seeded with the demo sample places (relative to [clock]'s "now").
  FakePlacesRepository.demo({Clock clock = const SystemClock()})
    : this(clock: clock, seed: buildSamplePlaces(clock.now()));

  final Clock _clock;
  final String Function() _newId;
  final Map<String, SavedPlace> _places = {};
  final StreamController<void> _changes = StreamController<void>.broadcast(
    sync: true,
  );

  AppFailure? _readFailure;

  /// When set, [create], [update] and [delete] return this failure and change
  /// nothing.
  AppFailure? writeFailure;

  /// When set, [getAll], [getById] and every [watchAll] emission return this
  /// failure. Setting it re-emits to current listeners.
  AppFailure? get readFailure => _readFailure;
  set readFailure(AppFailure? value) {
    _readFailure = value;
    _changes.add(null);
  }

  List<SavedPlace> _sorted() {
    final list = _places.values.toList()
      ..sort((a, b) {
        final byCreated = a.createdAt.compareTo(b.createdAt);
        return byCreated != 0 ? byCreated : a.id.compareTo(b.id);
      });
    return List.unmodifiable(list);
  }

  Result<List<SavedPlace>, AppFailure> _snapshot() {
    final failure = _readFailure;
    return failure == null ? Ok(_sorted()) : Err(failure);
  }

  @override
  Stream<Result<List<SavedPlace>, AppFailure>> watchAll() {
    return Stream.multi((controller) {
      controller.add(_snapshot());
      final subscription = _changes.stream.listen(
        (_) => controller.add(_snapshot()),
      );
      controller.onCancel = subscription.cancel;
    });
  }

  @override
  Future<Result<List<SavedPlace>, AppFailure>> getAll() async => _snapshot();

  @override
  Future<Result<SavedPlace?, AppFailure>> getById(String id) async {
    final failure = _readFailure;
    return failure == null ? Ok(_places[id]) : Err(failure);
  }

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
    final failure = writeFailure;
    if (failure != null) return Err(failure);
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
    if (_places.containsKey(storedId)) {
      return const Err(
        AppFailure.conflict(debugMessage: 'a place with this id exists'),
      );
    }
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
    _places[storedId] = place;
    _changes.add(null);
    return Ok(place);
  }

  @override
  Future<Result<SavedPlace, AppFailure>> update(SavedPlace place) async {
    final failure = writeFailure;
    if (failure != null) return Err(failure);
    final fields = validatePlaceFields(
      name: place.name,
      address: place.address,
      lat: place.lat,
      lng: place.lng,
      googlePlaceId: place.googlePlaceId,
      siriPhrase: place.siriPhrase,
    );
    if (fields case Err(:final error)) return Err(error);
    final existing = _places[place.id];
    if (existing == null) {
      return const Err(
        AppFailure.notFound(debugMessage: 'no place with this id'),
      );
    }
    final valid = fields.valueOrNull!;
    final now = _clock.now().toUtc();
    final updated = existing.copyWith(
      name: valid.name,
      address: valid.address,
      lat: valid.lat,
      lng: valid.lng,
      googlePlaceId: valid.googlePlaceId,
      coordinatesFetchedAt: fetchedAtForUpdate(
        existing: existing,
        fields: valid,
        now: now,
      ),
      category: place.category,
      isPinned: place.isPinned,
      siriPhrase: valid.siriPhrase,
      updatedAt: now,
    );
    _places[place.id] = updated;
    _changes.add(null);
    return Ok(updated);
  }

  @override
  Future<Result<SavedPlace, AppFailure>> updateCoordinates(
    String id, {
    required double? lat,
    required double? lng,
  }) async {
    final failure = writeFailure;
    if (failure != null) return Err(failure);
    final coordinates = validateCoordinates(lat: lat, lng: lng);
    if (coordinates case Err(:final error)) return Err(error);
    final existing = _places[id];
    if (existing == null) {
      return const Err(
        AppFailure.notFound(debugMessage: 'no place with this id'),
      );
    }
    final updated = existing.copyWith(
      lat: lat,
      lng: lng,
      coordinatesFetchedAt: lat == null ? null : _clock.now().toUtc(),
    );
    _places[id] = updated;
    _changes.add(null);
    return Ok(updated);
  }

  @override
  Future<Result<void, AppFailure>> delete(String id) async {
    final failure = writeFailure;
    if (failure != null) return Err(failure);
    if (_places.remove(id) != null) _changes.add(null);
    return const Ok<void, AppFailure>(null);
  }
}
