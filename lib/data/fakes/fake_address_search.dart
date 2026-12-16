import 'package:dio/dio.dart';

import 'package:navigatemyday/data/fakes/sample_places.dart';
import 'package:navigatemyday/data/geocoding/geo_point.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/models/address_models.dart';
import 'package:navigatemyday/data/result.dart';

/// Deterministic [AddressSearch] over a fixed address pool (the demo's 12
/// Boston-area addresses by default). Demo flavor and tests only.
///
/// Matching is a case-insensitive substring of the whole address; at most 5
/// results (what Google returns). Place ids are `fake-place-<index>`; the
/// coordinates of each are fixed. Set [suggestFailure] or [detailsFailure] to
/// make that call fail, and [delay] to make answers arrive later (use with
/// `fakeAsync` to test stale answers and cancellation).
class FakeAddressSearch implements AddressSearch {
  FakeAddressSearch({
    List<String> addresses = sampleAddressPool,
    this.suggestFailure,
    this.detailsFailure,
    this.delay = Duration.zero,
  }) : _addresses = List.unmodifiable(addresses);

  final List<String> _addresses;

  AppFailure? suggestFailure;
  AppFailure? detailsFailure;
  Duration delay;

  int _tokens = 0;

  /// Calls in order, for assertions.
  final List<
    ({String query, String sessionToken, String? languageCode, GeoPoint? near})
  >
  suggestCalls = [];
  final List<({String placeId, String sessionToken, String? languageCode})>
  detailsCalls = [];

  /// Coordinates [details] returns for the pool address at [index].
  static ({double lat, double lng}) coordinatesFor(int index) =>
      (lat: 42.3601 + index * 0.001, lng: -71.0589 - index * 0.001);

  @override
  String newSessionToken() => 'fake-session-${++_tokens}';

  @override
  Future<Result<List<AddressSuggestion>, AppFailure>> suggest(
    String query, {
    required String sessionToken,
    String? languageCode,
    GeoPoint? near,
    CancelToken? cancelToken,
  }) async {
    suggestCalls.add((
      query: query,
      sessionToken: sessionToken,
      languageCode: languageCode,
      near: near,
    ));
    final text = query.trim().toLowerCase();
    if (text.length < kMinAddressQueryLength) {
      return const Ok(<AddressSuggestion>[]);
    }
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (cancelToken?.isCancelled ?? false) {
      return const Err(AppFailure.unknown(debugMessage: 'cancelled'));
    }
    final failure = suggestFailure;
    if (failure != null) return Err(failure);
    final result = <AddressSuggestion>[];
    for (var i = 0; i < _addresses.length && result.length < 5; i++) {
      final address = _addresses[i];
      if (!address.toLowerCase().contains(text)) continue;
      final comma = address.indexOf(',');
      result.add(
        AddressSuggestion(
          placeId: 'fake-place-$i',
          primaryText: comma < 0 ? address : address.substring(0, comma),
          secondaryText: comma < 0 ? null : address.substring(comma + 1).trim(),
          fullText: address,
        ),
      );
    }
    return Ok(result);
  }

  @override
  Future<Result<AddressDetails, AppFailure>> details(
    String placeId, {
    required String sessionToken,
    String? languageCode,
    CancelToken? cancelToken,
  }) async {
    detailsCalls.add((
      placeId: placeId,
      sessionToken: sessionToken,
      languageCode: languageCode,
    ));
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (cancelToken?.isCancelled ?? false) {
      return const Err(AppFailure.unknown(debugMessage: 'cancelled'));
    }
    final failure = detailsFailure;
    if (failure != null) return Err(failure);
    final index = placeId.startsWith('fake-place-')
        ? int.tryParse(placeId.substring('fake-place-'.length))
        : null;
    if (index == null || index < 0 || index >= _addresses.length) {
      return const Err(AppFailure.notFound(debugMessage: 'unknown place id'));
    }
    final coordinates = coordinatesFor(index);
    return Ok(
      AddressDetails(
        placeId: placeId,
        formattedAddress: _addresses[index],
        lat: coordinates.lat,
        lng: coordinates.lng,
      ),
    );
  }
}
