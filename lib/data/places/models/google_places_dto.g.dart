// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'google_places_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PlacesTextDto _$PlacesTextDtoFromJson(Map<String, dynamic> json) =>
    _PlacesTextDto(text: json['text'] as String?);

Map<String, dynamic> _$PlacesTextDtoToJson(_PlacesTextDto instance) =>
    <String, dynamic>{'text': instance.text};

_PlacesStructuredFormatDto _$PlacesStructuredFormatDtoFromJson(
  Map<String, dynamic> json,
) => _PlacesStructuredFormatDto(
  mainText: json['mainText'] == null
      ? null
      : PlacesTextDto.fromJson(json['mainText'] as Map<String, dynamic>),
  secondaryText: json['secondaryText'] == null
      ? null
      : PlacesTextDto.fromJson(json['secondaryText'] as Map<String, dynamic>),
);

Map<String, dynamic> _$PlacesStructuredFormatDtoToJson(
  _PlacesStructuredFormatDto instance,
) => <String, dynamic>{
  'mainText': instance.mainText,
  'secondaryText': instance.secondaryText,
};

_PlacePredictionDto _$PlacePredictionDtoFromJson(Map<String, dynamic> json) =>
    _PlacePredictionDto(
      placeId: json['placeId'] as String?,
      text: json['text'] == null
          ? null
          : PlacesTextDto.fromJson(json['text'] as Map<String, dynamic>),
      structuredFormat: json['structuredFormat'] == null
          ? null
          : PlacesStructuredFormatDto.fromJson(
              json['structuredFormat'] as Map<String, dynamic>,
            ),
      distanceMeters: (json['distanceMeters'] as num?)?.toInt(),
    );

Map<String, dynamic> _$PlacePredictionDtoToJson(_PlacePredictionDto instance) =>
    <String, dynamic>{
      'placeId': instance.placeId,
      'text': instance.text,
      'structuredFormat': instance.structuredFormat,
      'distanceMeters': instance.distanceMeters,
    };

_PlacesSuggestionDto _$PlacesSuggestionDtoFromJson(Map<String, dynamic> json) =>
    _PlacesSuggestionDto(
      placePrediction: json['placePrediction'] == null
          ? null
          : PlacePredictionDto.fromJson(
              json['placePrediction'] as Map<String, dynamic>,
            ),
    );

Map<String, dynamic> _$PlacesSuggestionDtoToJson(
  _PlacesSuggestionDto instance,
) => <String, dynamic>{'placePrediction': instance.placePrediction};

_PlacesAutocompleteResponseDto _$PlacesAutocompleteResponseDtoFromJson(
  Map<String, dynamic> json,
) => _PlacesAutocompleteResponseDto(
  suggestions:
      (json['suggestions'] as List<dynamic>?)
          ?.map((e) => PlacesSuggestionDto.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <PlacesSuggestionDto>[],
);

Map<String, dynamic> _$PlacesAutocompleteResponseDtoToJson(
  _PlacesAutocompleteResponseDto instance,
) => <String, dynamic>{'suggestions': instance.suggestions};

_PlacesLatLngDto _$PlacesLatLngDtoFromJson(Map<String, dynamic> json) =>
    _PlacesLatLngDto(
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );

Map<String, dynamic> _$PlacesLatLngDtoToJson(_PlacesLatLngDto instance) =>
    <String, dynamic>{
      'latitude': instance.latitude,
      'longitude': instance.longitude,
    };

_PlacesDetailsResponseDto _$PlacesDetailsResponseDtoFromJson(
  Map<String, dynamic> json,
) => _PlacesDetailsResponseDto(
  id: json['id'] as String?,
  formattedAddress: json['formattedAddress'] as String?,
  location: json['location'] == null
      ? null
      : PlacesLatLngDto.fromJson(json['location'] as Map<String, dynamic>),
);

Map<String, dynamic> _$PlacesDetailsResponseDtoToJson(
  _PlacesDetailsResponseDto instance,
) => <String, dynamic>{
  'id': instance.id,
  'formattedAddress': instance.formattedAddress,
  'location': instance.location,
};
