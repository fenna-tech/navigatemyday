import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/http/uuid_v4.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/models/address_models.dart';
import 'package:navigatemyday/data/places/models/google_places_dto.dart';
import 'package:navigatemyday/data/places/places_error_mapper.dart';
import 'package:navigatemyday/data/result.dart';

const String kGooglePlacesBaseUrl = 'https://places.googleapis.com';

/// Autocomplete response fields we read; the mask also keeps the response
/// small. Spaces are not allowed in a field mask.
const String kAutocompleteFieldMask =
    'suggestions.placePrediction.placeId,'
    'suggestions.placePrediction.text.text,'
    'suggestions.placePrediction.structuredFormat.mainText.text,'
    'suggestions.placePrediction.structuredFormat.secondaryText.text';

/// Place Details fields: `id` is Essentials IDs Only, `formattedAddress` and
/// `location` are Essentials. Nothing from the Pro SKU or above (no
/// `displayName`).
const String kDetailsFieldMask = 'id,formattedAddress,location';

/// [AddressSearch] over Places API (New): Autocomplete, then Place Details.
///
/// Uses its own dio instance: no NMD interceptors (no `X-Device-Id`, no group
/// token, no idempotency key). The key goes only in the `X-Goog-Api-Key`
/// header, never in a URL, and nothing here logs requests.
///
/// No retries: each keystroke supersedes the last request, and Details is
/// retried by the user choosing again (spec section 5).
class GooglePlacesAddressSearch implements AddressSearch {
  GooglePlacesAddressSearch({
    required String apiKey,
    Map<String, String> appHeaders = const {},
    this._loadAppHeaders,
    String baseUrl = kGooglePlacesBaseUrl,
    HttpClientAdapter? httpClientAdapter,
    Duration timeout = const Duration(seconds: 10),
    String Function()? sessionTokenFactory,
  }) : assert(apiKey != '', 'use NoAddressSearch without a key'),
       _newToken = sessionTokenFactory ?? uuidV4,
       _dio = Dio(
         BaseOptions(
           baseUrl: baseUrl,
           connectTimeout: timeout,
           sendTimeout: timeout,
           receiveTimeout: timeout,
           responseType: ResponseType.plain,
           headers: {
             'X-Goog-Api-Key': apiKey,
             Headers.contentTypeHeader: Headers.jsonContentType,
             ...appHeaders,
           },
         ),
       ) {
    if (httpClientAdapter != null) _dio.httpClientAdapter = httpClientAdapter;
  }

  final Dio _dio;
  final String Function() _newToken;
  final Future<Map<String, String>> Function()? _loadAppHeaders;
  Future<Map<String, String>>? _loadedHeaders;

  /// The headers [loadAppHeaders] gives (for example the Android certificate,
  /// which is read asynchronously), loaded once before the first request.
  Future<Map<String, String>> _lateHeaders() {
    final load = _loadAppHeaders;
    if (load == null) return Future.value(const {});
    return _loadedHeaders ??= () async {
      try {
        return await load();
      } on Object {
        // Do not cache a failed load: the next request tries again.
        _loadedHeaders = null;
        return const <String, String>{};
      }
    }();
  }

  /// Releases the HTTP client.
  void close() => _dio.close(force: true);

  @override
  String newSessionToken() => _newToken();

  @override
  Future<Result<List<AddressSuggestion>, AppFailure>> suggest(
    String query, {
    required String sessionToken,
    String? languageCode,
    CancelToken? cancelToken,
  }) async {
    final input = query.trim();
    if (input.length < kMinAddressQueryLength) {
      return const Ok(<AddressSuggestion>[]);
    }
    try {
      final language = _clean(languageCode);
      final response = await _dio.post<String>(
        '/v1/places:autocomplete',
        data: jsonEncode({
          'input': input,
          'sessionToken': sessionToken,
          'languageCode': ?language,
        }),
        options: Options(
          headers: {
            ...await _lateHeaders(),
            'X-Goog-FieldMask': kAutocompleteFieldMask,
          },
        ),
        cancelToken: cancelToken,
      );
      final dto = PlacesAutocompleteResponseDto.fromJson(_object(response));
      return Ok(_suggestionsOf(dto));
    } on Object catch (e) {
      return Err(mapGooglePlacesError(e));
    }
  }

  @override
  Future<Result<AddressDetails, AppFailure>> details(
    String placeId, {
    required String sessionToken,
    String? languageCode,
    CancelToken? cancelToken,
  }) async {
    final id = placeId.trim();
    if (id.isEmpty) {
      return const Err(AppFailure.badRequest(debugMessage: 'blank place id'));
    }
    try {
      final language = _clean(languageCode);
      final response = await _dio.get<String>(
        '/v1/places/${Uri.encodeComponent(id)}',
        queryParameters: {
          'sessionToken': sessionToken,
          'languageCode': ?language,
        },
        options: Options(
          headers: {
            ...await _lateHeaders(),
            'X-Goog-FieldMask': kDetailsFieldMask,
          },
        ),
        cancelToken: cancelToken,
      );
      final dto = PlacesDetailsResponseDto.fromJson(_object(response));
      final address = dto.formattedAddress?.trim();
      final lat = dto.location?.latitude;
      final lng = dto.location?.longitude;
      if (address == null ||
          address.isEmpty ||
          lat == null ||
          lng == null ||
          !lat.isFinite ||
          !lng.isFinite ||
          lat.abs() > 90 ||
          lng.abs() > 180) {
        return const Err(
          AppFailure.invalidResponse(
            debugMessage: 'details without address or location',
          ),
        );
      }
      return Ok(
        AddressDetails(
          placeId: _clean(dto.id) ?? id,
          formattedAddress: address,
          lat: lat,
          lng: lng,
        ),
      );
    } on Object catch (e) {
      return Err(mapGooglePlacesError(e));
    }
  }

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  /// The response body as a JSON object; anything else is a [FormatException].
  static Map<String, dynamic> _object(Response<String> response) {
    final body = response.data;
    if (body == null) throw const FormatException('empty body');
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('response is not a JSON object');
    }
    return decoded;
  }

  /// Place predictions only (query predictions and entries without an id or
  /// text are skipped).
  static List<AddressSuggestion> _suggestionsOf(
    PlacesAutocompleteResponseDto dto,
  ) {
    final result = <AddressSuggestion>[];
    for (final suggestion in dto.suggestions) {
      final prediction = suggestion.placePrediction;
      final placeId = _clean(prediction?.placeId);
      final fullText = _clean(prediction?.text?.text);
      if (prediction == null || placeId == null || fullText == null) continue;
      result.add(
        AddressSuggestion(
          placeId: placeId,
          primaryText:
              _clean(prediction.structuredFormat?.mainText?.text) ?? fullText,
          secondaryText: _clean(
            prediction.structuredFormat?.secondaryText?.text,
          ),
          fullText: fullText,
        ),
      );
    }
    return result;
  }
}
