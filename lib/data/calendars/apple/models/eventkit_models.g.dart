// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'eventkit_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_EventKitCalendarDto _$EventKitCalendarDtoFromJson(Map<String, dynamic> json) =>
    _EventKitCalendarDto(
      id: json['id'] as String,
      title: json['title'] as String,
      accountLabel: json['accountLabel'] as String? ?? '',
      allowsContentModifications: json['allowsContentModifications'] as bool,
      colorValue: (json['colorValue'] as num).toInt(),
    );

Map<String, dynamic> _$EventKitCalendarDtoToJson(
  _EventKitCalendarDto instance,
) => <String, dynamic>{
  'id': instance.id,
  'title': instance.title,
  'accountLabel': instance.accountLabel,
  'allowsContentModifications': instance.allowsContentModifications,
  'colorValue': instance.colorValue,
};

_EventKitEventDto _$EventKitEventDtoFromJson(Map<String, dynamic> json) =>
    _EventKitEventDto(
      eventIdentifier: json['eventIdentifier'] as String,
      calendarId: json['calendarId'] as String,
      title: json['title'] as String? ?? '',
      location: json['location'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      isAllDay: json['isAllDay'] as bool,
      isRecurring: json['isRecurring'] as bool? ?? false,
      occurrenceStartMs: (json['occurrenceStartMs'] as num).toInt(),
      startMs: (json['startMs'] as num?)?.toInt(),
      endMs: (json['endMs'] as num?)?.toInt(),
      startY: (json['startY'] as num?)?.toInt(),
      startM: (json['startM'] as num?)?.toInt(),
      startD: (json['startD'] as num?)?.toInt(),
      endY: (json['endY'] as num?)?.toInt(),
      endM: (json['endM'] as num?)?.toInt(),
      endD: (json['endD'] as num?)?.toInt(),
    );

Map<String, dynamic> _$EventKitEventDtoToJson(_EventKitEventDto instance) =>
    <String, dynamic>{
      'eventIdentifier': instance.eventIdentifier,
      'calendarId': instance.calendarId,
      'title': instance.title,
      'location': instance.location,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'isAllDay': instance.isAllDay,
      'isRecurring': instance.isRecurring,
      'occurrenceStartMs': instance.occurrenceStartMs,
      'startMs': instance.startMs,
      'endMs': instance.endMs,
      'startY': instance.startY,
      'startM': instance.startM,
      'startD': instance.startD,
      'endY': instance.endY,
      'endM': instance.endM,
      'endD': instance.endD,
    };

_EventKitEventInput _$EventKitEventInputFromJson(Map<String, dynamic> json) =>
    _EventKitEventInput(
      eventIdentifier: json['eventIdentifier'] as String?,
      occurrenceStartMs: (json['occurrenceStartMs'] as num?)?.toInt(),
      calendarId: json['calendarId'] as String,
      title: json['title'] as String,
      location: json['location'] as String?,
      isAllDay: json['isAllDay'] as bool,
      startMs: (json['startMs'] as num?)?.toInt(),
      endMs: (json['endMs'] as num?)?.toInt(),
      startY: (json['startY'] as num?)?.toInt(),
      startM: (json['startM'] as num?)?.toInt(),
      startD: (json['startD'] as num?)?.toInt(),
      endY: (json['endY'] as num?)?.toInt(),
      endM: (json['endM'] as num?)?.toInt(),
      endD: (json['endD'] as num?)?.toInt(),
    );

Map<String, dynamic> _$EventKitEventInputToJson(_EventKitEventInput instance) =>
    <String, dynamic>{
      'eventIdentifier': instance.eventIdentifier,
      'occurrenceStartMs': instance.occurrenceStartMs,
      'calendarId': instance.calendarId,
      'title': instance.title,
      'location': instance.location,
      'isAllDay': instance.isAllDay,
      'startMs': instance.startMs,
      'endMs': instance.endMs,
      'startY': instance.startY,
      'startM': instance.startM,
      'startD': instance.startD,
      'endY': instance.endY,
      'endM': instance.endM,
      'endD': instance.endD,
    };
