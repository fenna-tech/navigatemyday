import 'dart:async';

import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/fakes/fake_place_pins_repository.dart';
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
/// Pins are kept in [pins] (the `place_pins` table's stand-in): a seeded place
/// with a `pinOrder` registers a pin there, reads fill `pinOrder` from it, and
/// a pin change re-emits [watchAll]. Pass a shared [pins] to read the same pins
/// through a `PlacePinsRepository`.
///
/// Set [readFailure] or [writeFailure] to make calls return that failure.
class FakePlacesRepository implements PlacesRepository {
  FakePlacesRepository({
    this._clock = const SystemClock(),
    List<SavedPlace> seed = const [],
    String Function()? newId,
    FakePlacePinsRepository? pins,
    this._readFailure,
    this.writeFailure,
  }) : _newId = newId ?? uuidV4,
       pins = pins ?? FakePlacePinsRepository() {
    for (final place in seed) {
      _places[place.id] = place.copyWith(pinOrder: null);
      final order = place.pinOrder;
      if (order != null) this.pins.seedPin(place.id, order);
    }
  }

  /// Seeded with the demo sample places (relative to [clock]'s "now").
  FakePlacesRepository.demo({Clock clock = const SystemClock()})
    : this(clock: clock, seed: buildSamplePlaces(clock.now()));

  /// The pins of private and shared places (V-PL-4).
  final FakePlacePinsRepository pins;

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

  SavedPlace _withPin(SavedPlace place) =>
      place.copyWith(pinOrder: pins.orderOf(place.id));

  List<SavedPlace> _sorted() {
    final list = _places.values.map(_withPin).toList()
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
      final pinSubscription = pins.changes.listen(
        (_) => controller.add(_snapshot()),
      );
      controller.onCancel = () async {
        await subscription.cancel();
        await pinSubscription.cancel();
      };
    });
  }

  @override
  Future<Result<List<SavedPlace>, AppFailure>> getAll() async => _snapshot();

  @override
  Future<Result<SavedPlace?, AppFailure>> getById(String id) async {
    final failure = _readFailure;
    if (failure != null) return Err(failure);
    final place = _places[id];
    return Ok(place == null ? null : _withPin(place));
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
    String? icon,
    bool pin = false,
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
    final validIcon = validatePlaceIcon(icon);
    if (validIcon case Err(:final error)) return Err(error);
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
      icon: validIcon.valueOrNull,
      siriPhrase: valid.siriPhrase,
      createdAt: now,
      updatedAt: now,
    );
    _places[storedId] = place;
    if (pin) await pins.pin(storedId);
    _changes.add(null);
    return Ok(_withPin(place));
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
    final validIcon = validatePlaceIcon(place.icon);
    if (validIcon case Err(:final error)) return Err(error);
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
      icon: validIcon.valueOrNull,
      siriPhrase: valid.siriPhrase,
      updatedAt: now,
    );
    _places[place.id] = updated;
    _changes.add(null);
    return Ok(_withPin(updated));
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
    return Ok(_withPin(updated));
  }

  @override
  Future<Result<void, AppFailure>> delete(
    String id, {
    bool keepPin = false,
  }) async {
    final failure = writeFailure;
    if (failure != null) return Err(failure);
    if (_places.remove(id) != null) _changes.add(null);
    // A pin with a group belongs to the shared place with this id.
    if (!keepPin && pins.groupOf(id) == null) pins.removePin(id);
    return const Ok<void, AppFailure>(null);
  }
}
