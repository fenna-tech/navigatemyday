import 'dart:async';

import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/place_pins_repository.dart';
import 'package:navigatemyday/data/places/place_validation.dart';
import 'package:navigatemyday/data/result.dart';

/// In-memory [PlacePinsRepository] with the same contract as the drift one
/// (append at max + 1, idempotent pin and unpin). Demo flavor and tests only.
///
/// Set [readFailure] or [writeFailure] to make calls return that failure.
class FakePlacePinsRepository implements PlacePinsRepository {
  FakePlacePinsRepository({Map<String, int> seed = const {}}) {
    _pins.addAll(seed);
  }

  final Map<String, int> _pins = {};
  final StreamController<void> _changes = StreamController<void>.broadcast(
    sync: true,
  );

  AppFailure? _readFailure;

  /// When set, [pin], [unpin] and [unpinAll] return this failure and change
  /// nothing.
  AppFailure? writeFailure;

  /// When set, every [watchPins] emission returns this failure. Setting it
  /// re-emits to current listeners.
  AppFailure? get readFailure => _readFailure;
  set readFailure(AppFailure? value) {
    _readFailure = value;
    _changes.add(null);
  }

  /// Fires (synchronously) after every change; lets `FakePlacesRepository`
  /// re-emit when a pin changes.
  Stream<void> get changes => _changes.stream;

  /// The current pins (place id to order), unmodifiable.
  Map<String, int> get current => Map.unmodifiable(_pins);

  /// The pin order of [placeId], or null when it is not pinned.
  int? orderOf(String placeId) => _pins[placeId];

  /// Sets a pin without validation or ordering (seeding).
  void seedPin(String placeId, int order) {
    _pins[placeId] = order;
    _changes.add(null);
  }

  /// Removes the pin of [placeId] (what `FakePlacesRepository.delete` does).
  void removePin(String placeId) {
    if (_pins.remove(placeId) != null) _changes.add(null);
  }

  Result<Map<String, int>, AppFailure> _snapshot() {
    final failure = _readFailure;
    return failure == null ? Ok(current) : Err(failure);
  }

  @override
  Stream<Result<Map<String, int>, AppFailure>> watchPins() {
    return Stream.multi((controller) {
      controller.add(_snapshot());
      final subscription = _changes.stream.listen(
        (_) => controller.add(_snapshot()),
      );
      controller.onCancel = subscription.cancel;
    });
  }

  @override
  Future<Result<int, AppFailure>> pin(String placeId) async {
    final failure = writeFailure;
    if (failure != null) return Err(failure);
    final id = placeId.trim();
    if (id.isEmpty) {
      return const Err(
        AppFailure.badRequest(
          serverCode: kPlaceIdInvalid,
          debugMessage: 'id must not be blank',
        ),
      );
    }
    final existing = _pins[id];
    if (existing != null) return Ok(existing);
    var max = 0;
    for (final order in _pins.values) {
      if (order > max) max = order;
    }
    _pins[id] = max + 1;
    _changes.add(null);
    return Ok(max + 1);
  }

  @override
  Future<Result<void, AppFailure>> unpin(String placeId) => unpinAll([placeId]);

  @override
  Future<Result<void, AppFailure>> unpinAll(Iterable<String> placeIds) async {
    final failure = writeFailure;
    if (failure != null) return Err(failure);
    var changed = false;
    for (final id in placeIds) {
      if (_pins.remove(id.trim()) != null) changed = true;
    }
    if (changed) _changes.add(null);
    return const Ok<void, AppFailure>(null);
  }
}
