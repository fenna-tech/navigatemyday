// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'google_dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_GoogleEventTimeDto _$GoogleEventTimeDtoFromJson(Map<String, dynamic> json) =>
    _GoogleEventTimeDto(
      date: json['date'] as String?,
      dateTime: json['dateTime'] as String?,
    );

Map<String, dynamic> _$GoogleEventTimeDtoToJson(_GoogleEventTimeDto instance) =>
    <String, dynamic>{'date': instance.date, 'dateTime': instance.dateTime};

_GoogleEventDto _$GoogleEventDtoFromJson(Map<String, dynamic> json) =>
    _GoogleEventDto(
      id: json['id'] as String?,
      status: json['status'] as String?,
      summary: json['summary'] as String?,
      location: json['location'] as String?,
      start: json['start'] == null
          ? null
          : GoogleEventTimeDto.fromJson(json['start'] as Map<String, dynamic>),
      end: json['end'] == null
          ? null
          : GoogleEventTimeDto.fromJson(json['end'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$GoogleEventDtoToJson(_GoogleEventDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'status': instance.status,
      'summary': instance.summary,
      'location': instance.location,
      'start': instance.start,
      'end': instance.end,
    };

_GoogleCalendarListEntryDto _$GoogleCalendarListEntryDtoFromJson(
  Map<String, dynamic> json,
) => _GoogleCalendarListEntryDto(
  id: json['id'] as String?,
  summary: json['summary'] as String?,
  summaryOverride: json['summaryOverride'] as String?,
  backgroundColor: json['backgroundColor'] as String?,
  accessRole: json['accessRole'] as String?,
  primary: json['primary'] as bool?,
  deleted: json['deleted'] as bool?,
  hidden: json['hidden'] as bool?,
);

Map<String, dynamic> _$GoogleCalendarListEntryDtoToJson(
  _GoogleCalendarListEntryDto instance,
) => <String, dynamic>{
  'id': instance.id,
  'summary': instance.summary,
  'summaryOverride': instance.summaryOverride,
  'backgroundColor': instance.backgroundColor,
  'accessRole': instance.accessRole,
  'primary': instance.primary,
  'deleted': instance.deleted,
  'hidden': instance.hidden,
};
