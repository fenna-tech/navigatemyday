// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'calendar_choice.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CalendarChoice _$CalendarChoiceFromJson(Map<String, dynamic> json) =>
    _CalendarChoice(
      primaryId: json['primaryId'] as String,
      extraIds:
          (json['extraIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toSet() ??
          const <String>{},
    );

Map<String, dynamic> _$CalendarChoiceToJson(_CalendarChoice instance) =>
    <String, dynamic>{
      'primaryId': instance.primaryId,
      'extraIds': instance.extraIds.toList(),
    };
