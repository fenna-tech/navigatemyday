import 'dart:async';

import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/place_pins_repository.dart';
import 'package:navigatemyday/data/places/place_validation.dart';
import 'package:navigatemyday/data/result.dart';

/// In-memory [PlacePinsRepository] with the same contract as the drift one
/// (append at max + 1, idempotent pin and unpin, shared pins removed only on
/// evidence). Demo flavor and tests only.
///
/// The fake does not hold saved places: [privatePlaceExists] answers whether
/// a private place exists. While it is null, a private [pin] is accepted,
/// removed shared pins are deleted, and [removeOrphanedPrivatePins] keeps
/// everything.
///
/// Set [readFailure] or [writeFailure] to make calls return that failure.
class FakePlacePinsRepository implements PlacePinsRepository {
  FakePlacePinsRepository({Map<String, int> seed = const {}}) {
    _pins.addAll(seed);
  }

  final Map<String, int> _pins = {};
  final Map<String, String> _groups = {};
  final Map<String, DateTime> _missing = {};

  /// Whether a saved private place with this id exists (see the class doc).
  Future<bool> Function(String placeId)? privatePlaceExists;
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

  /// The group of the pin of [placeId]; null for a private or no pin.
  String? groupOf(String placeId) => _groups[placeId];

  /// When the pin of [placeId] was first found missing, or null.
  DateTime? missingSinceOf(String placeId) => _missing[placeId];

  /// Sets a pin without validation or ordering (seeding); [groupId] makes it
  /// a shared place's pin.
  void seedPin(String placeId, int order, {String? groupId}) {
    _pins[placeId] = order;
    if (groupId != null) _groups[placeId] = groupId;
    _changes.add(null);
  }

  /// Removes the pin of [placeId] (what `FakePlacesRepository.delete` does).
  void removePin(String placeId) {
    _forget(placeId);
    if (_pins.remove(placeId) != null) _changes.add(null);
  }

  void _forget(String placeId) {
    _groups.remove(placeId);
    _missing.remove(placeId);
  }

  Future<bool> _exists(String placeId, {required bool unknown}) async {
    final check = privatePlaceExists;
    return check == null ? unknown : check(placeId);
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
  Future<Result<int, AppFailure>> pin(String placeId, {String? groupId}) async {
    final failure = writeFailure;
    if (failure != null) return Err(failure);
    final id = placeId.trim();
    final group = groupId?.trim();
    if (id.isEmpty || (group != null && group.isEmpty)) {
      return const Err(
        AppFailure.badRequest(
          serverCode: kPlaceIdInvalid,
          debugMessage: 'id must not be blank',
        ),
      );
    }
    final existing = _pins[id];
    if (existing != null) return Ok(existing);
    if (group == null && !await _exists(id, unknown: true)) {
      return const Err(
        AppFailure.notFound(debugMessage: 'no saved place with this id'),
      );
    }
    var max = 0;
    for (final order in _pins.values) {
      if (order > max) max = order;
    }
    _pins[id] = max + 1;
    if (group != null) _groups[id] = group;
    _changes.add(null);
    return Ok(max + 1);
  }

  @override
  Future<Result<void, AppFailure>> setGroup(
    String placeId,
    String groupId,
  ) async {
    final failure = writeFailure;
    if (failure != null) return Err(failure);
    final id = placeId.trim();
    if (_pins.containsKey(id)) {
      _groups[id] = groupId.trim();
      _missing.remove(id);
    }
    return const Ok<void, AppFailure>(null);
  }

  @override
  Future<Result<void, AppFailure>> unpin(String placeId) => unpinAll([placeId]);

  @override
  Future<Result<void, AppFailure>> unpinAll(Iterable<String> placeIds) async {
    final failure = writeFailure;
    if (failure != null) return Err(failure);
    var changed = false;
    for (final id in placeIds) {
      _forget(id.trim());
      if (_pins.remove(id.trim()) != null) changed = true;
    }
    if (changed) _changes.add(null);
    return const Ok<void, AppFailure>(null);
  }

  @override
  Future<Result<void, AppFailure>> removeShared({
    Iterable<String> placeIds = const [],
    Iterable<String> groupIds = const [],
  }) async {
    final failure = writeFailure;
    if (failure != null) return Err(failure);
    final places = {for (final id in placeIds) id.trim()};
    final groups = {for (final id in groupIds) id.trim()};
    await _drop([
      for (final id in _pins.keys)
        if (places.contains(id) || groups.contains(_groups[id])) id,
    ]);
    return const Ok<void, AppFailure>(null);
  }

  @override
  Future<Result<void, AppFailure>> reconcileShared(
    SharedPinsSnapshot snapshot, {
    required DateTime now,
  }) async {
    final failure = writeFailure;
    if (failure != null) return Err(failure);
    final groupOfPlace = <String, String>{
      for (final entry in snapshot.placeIdsByGroup.entries)
        for (final placeId in entry.value) placeId: entry.key,
    };
    final gone = <String>[];
    for (final id in _pins.keys.toList()) {
      final presentIn = groupOfPlace[id];
      if (presentIn != null) {
        _groups[id] = presentIn;
        _missing.remove(id);
        continue;
      }
      final group = _groups[id];
      if (group == null) continue;
      final missing =
          !snapshot.groupIds.contains(group) ||
          snapshot.placeIdsByGroup.containsKey(group);
      final since = _missing[id];
      if (!missing) {
        _missing.remove(id);
      } else if (since == null) {
        _missing[id] = now.toUtc();
      } else if (now.difference(since) >= kPinMissingGrace) {
        gone.add(id);
      }
    }
    await _drop(gone);
    return const Ok<void, AppFailure>(null);
  }

  @override
  Future<Result<void, AppFailure>> removeOrphanedPrivatePins() async {
    final failure = writeFailure;
    if (failure != null) return Err(failure);
    final orphans = <String>[];
    for (final id in _pins.keys.toList()) {
      if (_groups.containsKey(id)) continue;
      if (!await _exists(id, unknown: true)) orphans.add(id);
    }
    if (orphans.isEmpty) return const Ok<void, AppFailure>(null);
    orphans.forEach(_forget);
    orphans.forEach(_pins.remove);
    _changes.add(null);
    return const Ok<void, AppFailure>(null);
  }

  /// Removes the pins of [ids]; an id that is a private place keeps its pin,
  /// as a private one.
  Future<void> _drop(List<String> ids) async {
    var changed = false;
    for (final id in ids) {
      _forget(id);
      if (await _exists(id, unknown: false)) continue;
      if (_pins.remove(id) != null) changed = true;
    }
    if (changed) _changes.add(null);
  }
}
