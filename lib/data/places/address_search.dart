import 'package:dio/dio.dart';

import 'package:navigatemyday/data/geocoding/geo_point.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/http/uuid_v4.dart';
import 'package:navigatemyday/data/places/models/address_models.dart';
import 'package:navigatemyday/data/result.dart';

/// Fewest characters (after trimming) that make a suggestion request (P-R27).
const int kMinAddressQueryLength = 2;

/// Address autocomplete (P-R27..P-R34).
///
/// Implementations never throw: every failure is an [Err] with an
/// [AppFailure]; raw provider text is kept in `debugMessage` only.
abstract interface class AddressSearch {
  /// A new autocomplete session token (UUID v4), shared by the [suggest]
  /// calls and the one [details] call that ends the session (P-R31). Start a
  /// new one after a choice or when the editor closes.
  String newSessionToken();

  /// Suggestions for [query]. Fewer than [kMinAddressQueryLength] characters
  /// (after trimming) gives `Ok([])` without a request. An empty list means
  /// no match. A cancelled request returns `Err(AppFailure.unknown)`; callers
  /// ignore it.
  ///
  /// [languageCode] is the app locale as a BCP-47 tag (`en`, `en-US`).
  ///
  /// [near] is the user's position when known (P-R59): results are biased
  /// towards it and come back nearest first. Null (no permission, location
  /// off, no fix yet) gives the provider's own order with no bias.
  Future<Result<List<AddressSuggestion>, AppFailure>> suggest(
    String query, {
    required String sessionToken,
    String? languageCode,
    GeoPoint? near,
    CancelToken? cancelToken,
  });

  /// The formatted address and coordinates of a chosen suggestion. This
  /// ends the session of [sessionToken].
  Future<Result<AddressDetails, AppFailure>> details(
    String placeId, {
    required String sessionToken,
    String? languageCode,
    CancelToken? cancelToken,
  });
}

/// Used when no Places key is configured (P-R30): no suggestions and no
/// error, so the user can still type an address by hand.
class NoAddressSearch implements AddressSearch {
  const NoAddressSearch();

  @override
  String newSessionToken() => uuidV4();

  @override
  Future<Result<List<AddressSuggestion>, AppFailure>> suggest(
    String query, {
    required String sessionToken,
    String? languageCode,
    GeoPoint? near,
    CancelToken? cancelToken,
  }) async => const Ok(<AddressSuggestion>[]);

  /// Never reached in practice (there are no suggestions to choose).
  @override
  Future<Result<AddressDetails, AppFailure>> details(
    String placeId, {
    required String sessionToken,
    String? languageCode,
    CancelToken? cancelToken,
  }) async => const Err(
    AppFailure.unknown(debugMessage: 'address search is not configured'),
  );
}
