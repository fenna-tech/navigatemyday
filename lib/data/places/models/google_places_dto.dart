// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'google_places_dto.freezed.dart';
part 'google_places_dto.g.dart';

// Wire shapes of Places API (New). Every field is nullable: the response only
// holds what the field mask asked for, and a missing field must not crash.
// Verified against https://developers.google.com/maps/documentation/places/
// web-service/place-autocomplete and .../place-details (2026-11-15).

/// `{"text": "..."}`: a `FormattableText` (the `matches` array is not read).
@freezed
abstract class PlacesTextDto with _$PlacesTextDto {
  const factory PlacesTextDto({String? text}) = _PlacesTextDto;

  factory PlacesTextDto.fromJson(Map<String, dynamic> json) =>
      _$PlacesTextDtoFromJson(json);
}

@freezed
abstract class PlacesStructuredFormatDto with _$PlacesStructuredFormatDto {
  const factory PlacesStructuredFormatDto({
    PlacesTextDto? mainText,
    PlacesTextDto? secondaryText,
  }) = _PlacesStructuredFormatDto;

  factory PlacesStructuredFormatDto.fromJson(Map<String, dynamic> json) =>
      _$PlacesStructuredFormatDtoFromJson(json);
}

/// `suggestions[].placePrediction`.
@freezed
abstract class PlacePredictionDto with _$PlacePredictionDto {
  const factory PlacePredictionDto({
    String? placeId,
    PlacesTextDto? text,
    PlacesStructuredFormatDto? structuredFormat,

    /// Metres from the request's `origin`; absent without one.
    int? distanceMeters,
  }) = _PlacePredictionDto;

  factory PlacePredictionDto.fromJson(Map<String, dynamic> json) =>
      _$PlacePredictionDtoFromJson(json);
}

/// `suggestions[]`: a place prediction, or a query prediction (ignored).
@freezed
abstract class PlacesSuggestionDto with _$PlacesSuggestionDto {
  const factory PlacesSuggestionDto({PlacePredictionDto? placePrediction}) =
      _PlacesSuggestionDto;

  factory PlacesSuggestionDto.fromJson(Map<String, dynamic> json) =>
      _$PlacesSuggestionDtoFromJson(json);
}

/// Response of `POST /v1/places:autocomplete`. `suggestions` is absent when
/// nothing matches.
@Freezed(makeCollectionsUnmodifiable: false)
abstract class PlacesAutocompleteResponseDto
    with _$PlacesAutocompleteResponseDto {
  const factory PlacesAutocompleteResponseDto({
    @Default(<PlacesSuggestionDto>[]) List<PlacesSuggestionDto> suggestions,
  }) = _PlacesAutocompleteResponseDto;

  factory PlacesAutocompleteResponseDto.fromJson(Map<String, dynamic> json) =>
      _$PlacesAutocompleteResponseDtoFromJson(json);
}

/// `location`: a `LatLng`.
@freezed
abstract class PlacesLatLngDto with _$PlacesLatLngDto {
  const factory PlacesLatLngDto({double? latitude, double? longitude}) =
      _PlacesLatLngDto;

  factory PlacesLatLngDto.fromJson(Map<String, dynamic> json) =>
      _$PlacesLatLngDtoFromJson(json);
}

/// Response of `GET /v1/places/{id}` with the mask `id,formattedAddress,location`.
@freezed
abstract class PlacesDetailsResponseDto with _$PlacesDetailsResponseDto {
  const factory PlacesDetailsResponseDto({
    String? id,
    String? formattedAddress,
    PlacesLatLngDto? location,
  }) = _PlacesDetailsResponseDto;

  factory PlacesDetailsResponseDto.fromJson(Map<String, dynamic> json) =>
      _$PlacesDetailsResponseDtoFromJson(json);
}
