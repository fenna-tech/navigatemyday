import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/places_repository.dart';
import 'package:navigatemyday/data/result.dart';

/// Coordinates from Google may be cached for 30 consecutive calendar days
/// (Google Maps Platform terms), so older ones are renewed or deleted.
const Duration kCoordinateMaxAge = Duration(days: 30);

/// A place is attempted at most once in this time.
const Duration kCoordinateRetryInterval = Duration(hours: 24);

/// Renews Google coordinates before the 30-day caching limit ends, or clears
/// them (the address and place id are kept; the place id may be stored
/// indefinitely).
///
/// For each place with a `googlePlaceId` and a `coordinatesFetchedAt` that is
/// [maxAge] or more in the past, it asks Place Details for the place id: on
/// success it stores the new coordinates and stamps them; on any failure (not
/// found, no key, offline, quota, bad response) it clears `lat`, `lng` and
/// `coordinatesFetchedAt`. Coordinates without `coordinatesFetchedAt` are not
/// Google's and never expire.
///
/// A place is not tried again within [retryInterval] (an in-memory guard, reset
/// when the app restarts), and overlapping calls share one run.
class PlaceCoordinateRefresher {
  PlaceCoordinateRefresher({
    required this._repository,
    required this._search,
    required this._clock,
    this.maxAge = kCoordinateMaxAge,
    this.retryInterval = kCoordinateRetryInterval,
  });

  final PlacesRepository _repository;
  final AddressSearch _search;
  final Clock _clock;
  final Duration maxAge;
  final Duration retryInterval;

  final Map<String, DateTime> _attemptedAt = {};
  Future<void>? _running;

  /// Refreshes every expired place. Never throws and never reports: the UI
  /// sees the outcome through `PlacesRepository.watchAll`.
  Future<void> refreshExpired() {
    return _running ??= _run().whenComplete(() => _running = null);
  }

  Future<void> _run() async {
    try {
      final all = await _repository.getAll();
      final places = all.valueOrNull;
      if (places == null) return;
      final now = _clock.now().toUtc();
      for (final place in places) {
        if (!_isExpired(place, now) || !_mayAttempt(place.id, now)) continue;
        _attemptedAt[place.id] = now;
        await _refresh(place);
      }
    } on Object {
      // Best effort: a failure here must never reach the UI.
    }
  }

  bool _isExpired(SavedPlace place, DateTime now) {
    final fetchedAt = place.coordinatesFetchedAt;
    final placeId = place.googlePlaceId;
    if (fetchedAt == null || placeId == null || placeId.isEmpty) return false;
    return now.difference(fetchedAt) >= maxAge;
  }

  bool _mayAttempt(String id, DateTime now) {
    final last = _attemptedAt[id];
    return last == null || now.difference(last) >= retryInterval;
  }

  Future<void> _refresh(SavedPlace place) async {
    try {
      final details = await _search.details(
        place.googlePlaceId!,
        sessionToken: _search.newSessionToken(),
      );
      switch (details) {
        case Ok(:final value):
          await _repository.updateCoordinates(
            place.id,
            lat: value.lat,
            lng: value.lng,
          );
        case Err():
          await _repository.updateCoordinates(place.id, lat: null, lng: null);
      }
    } on Object {
      // Fall through: the next run (after the retry interval) tries again. The
      // coordinates are cleared only on a clean failure answer, but expired
      // ones must not stay, so clear here too.
      try {
        await _repository.updateCoordinates(place.id, lat: null, lng: null);
      } on Object {
        // Nothing more to do.
      }
    }
  }
}
