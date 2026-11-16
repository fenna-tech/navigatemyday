import 'package:freezed_annotation/freezed_annotation.dart';

part 'google_dtos.freezed.dart';
part 'google_dtos.g.dart';

/// `start` / `end` of a Google Calendar event: [date] (`yyyy-MM-dd`) for an
/// all-day event, [dateTime] (RFC 3339 with an offset) for a timed one.
///
/// Only what `GoogleCalendarProvider` requests through its `fields` mask. All
/// members are nullable: a missing or malformed value skips that one event,
/// it never fails the whole page.
@freezed
abstract class GoogleEventTimeDto with _$GoogleEventTimeDto {
  const factory GoogleEventTimeDto({String? date, String? dateTime}) =
      _GoogleEventTimeDto;

  factory GoogleEventTimeDto.fromJson(Map<String, dynamic> json) =>
      _$GoogleEventTimeDtoFromJson(json);
}

/// One item of `events.list` / the body of `events.insert` and `events.patch`
/// (`fields=id,status,summary,location,start,end`). `description` is never
/// requested.
@freezed
abstract class GoogleEventDto with _$GoogleEventDto {
  const factory GoogleEventDto({
    String? id,

    /// `confirmed`, `tentative` or `cancelled`.
    String? status,
    String? summary,
    String? location,
    GoogleEventTimeDto? start,
    GoogleEventTimeDto? end,
  }) = _GoogleEventDto;

  factory GoogleEventDto.fromJson(Map<String, dynamic> json) =>
      _$GoogleEventDtoFromJson(json);
}

/// One item of `calendarList.list`.
@freezed
abstract class GoogleCalendarListEntryDto with _$GoogleCalendarListEntryDto {
  const factory GoogleCalendarListEntryDto({
    String? id,
    String? summary,

    /// The user's own name for the calendar; wins over [summary].
    String? summaryOverride,

    /// `#rrggbb`.
    String? backgroundColor,

    /// `freeBusyReader`, `reader`, `writer` or `owner`.
    String? accessRole,
    bool? primary,
    bool? deleted,
    bool? hidden,
  }) = _GoogleCalendarListEntryDto;

  factory GoogleCalendarListEntryDto.fromJson(Map<String, dynamic> json) =>
      _$GoogleCalendarListEntryDtoFromJson(json);
}
