import 'package:freezed_annotation/freezed_annotation.dart';

part 'eventkit_models.freezed.dart';
part 'eventkit_models.g.dart';

/// EventKit's calendar authorization, as the `nmd/eventkit` channel names it.
///
/// `writeOnly` is iOS 17's "add events only" answer: not enough to read, so
/// the provider treats it like a refusal.
enum EventKitAuthStatus {
  notDetermined,
  denied,
  restricted,
  writeOnly,
  fullAccess;

  /// Parses the channel's string; throws [ArgumentError] for an unknown name.
  static EventKitAuthStatus fromWire(Object? value) => switch (value) {
    final String name => values.byName(name),
    _ => throw ArgumentError.value(value, 'status', 'not a string'),
  };
}

/// One EventKit calendar as the channel returns it.
@freezed
abstract class EventKitCalendarDto with _$EventKitCalendarDto {
  const factory EventKitCalendarDto({
    /// `EKCalendar.calendarIdentifier`.
    required String id,
    required String title,

    /// `EKCalendar.source.title` (iCloud, Gmail, On My iPhone, ...).
    @Default('') String accountLabel,
    required bool allowsContentModifications,

    /// ARGB from the calendar's `cgColor`.
    required int colorValue,
  }) = _EventKitCalendarDto;

  factory EventKitCalendarDto.fromJson(Map<String, dynamic> json) =>
      _$EventKitCalendarDtoFromJson(json);
}

/// One EventKit event occurrence as the channel returns it.
///
/// Timed events carry [startMs]/[endMs] (UTC epoch milliseconds). All-day
/// events carry local calendar components instead: `start*` is the first day
/// and `end*` is the LAST day, inclusive (EventKit's own convention); the
/// provider adds the day that makes the end exclusive.
@freezed
abstract class EventKitEventDto with _$EventKitEventDto {
  const factory EventKitEventDto({
    /// `EKEvent.eventIdentifier`. Shared by every occurrence of a series.
    required String eventIdentifier,
    required String calendarId,
    @Default('') String title,
    String? location,

    /// `EKStructuredLocation.geoLocation` of a Maps-picked place; the channel
    /// sends both or neither, and only when valid.
    double? latitude,
    double? longitude,
    required bool isAllDay,

    /// True for a series occurrence or a detached one, so the id must carry
    /// the occurrence start to stay unique.
    @Default(false) bool isRecurring,

    /// This occurrence's `startDate` (UTC epoch ms).
    required int occurrenceStartMs,
    int? startMs,
    int? endMs,
    int? startY,
    int? startM,
    int? startD,
    int? endY,
    int? endM,
    int? endD,
  }) = _EventKitEventDto;

  factory EventKitEventDto.fromJson(Map<String, dynamic> json) =>
      _$EventKitEventDtoFromJson(json);
}

/// What `save` sends: a new event (no [eventIdentifier]) or one occurrence of
/// an existing event. Notes are deliberately not part of it.
@freezed
abstract class EventKitEventInput with _$EventKitEventInput {
  const factory EventKitEventInput({
    String? eventIdentifier,

    /// The occurrence being edited (UTC epoch ms), for recurring events.
    int? occurrenceStartMs,
    required String calendarId,
    required String title,
    String? location,
    required bool isAllDay,
    int? startMs,
    int? endMs,
    int? startY,
    int? startM,
    int? startD,
    int? endY,
    int? endM,
    int? endD,
  }) = _EventKitEventInput;

  factory EventKitEventInput.fromJson(Map<String, dynamic> json) =>
      _$EventKitEventInputFromJson(json);
}
