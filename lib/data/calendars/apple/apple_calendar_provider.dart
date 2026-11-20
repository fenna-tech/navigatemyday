import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:navigatemyday/data/calendars/apple/apple_event_id.dart';
import 'package:navigatemyday/data/calendars/apple/eventkit_channel.dart';
import 'package:navigatemyday/data/calendars/apple/models/eventkit_models.dart';
import 'package:navigatemyday/data/calendars/models/calendar_info.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_account.dart';
import 'package:navigatemyday/data/calendars/models/provider_events_page.dart';
import 'package:navigatemyday/data/calendars/providers/calendar_provider.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';

/// Apple Calendar (iOS only) through EventKit and the project's own
/// `nmd/eventkit` method channel.
///
/// There is no account or token: "signed in" means the OS granted full
/// calendar access. There are no sync tokens either: every [events] call is a
/// complete snapshot of the window (`fullResync: true`, `nextSyncToken: null`),
/// because EventKit is a local database and the window is a month.
///
/// Dates: timed events are UTC instants. EventKit stores an all-day event's end
/// as the LAST day (23:59:59, or midnight of it for some sources), so the
/// native side sends the last day's components and this class adds one day to
/// build the exclusive local-midnight end the model requires. (The Swift
/// reference passed `endDate` through unchanged and so never needed this; its
/// UI was happy with an inclusive end, ours is not.)
///
/// An event of a snapshot that cannot be mapped (a missing time or date part)
/// is skipped, not an error for the whole calendar. Notes are never read or
/// written.
class AppleCalendarProvider implements CalendarProvider {
  AppleCalendarProvider({required this._api, TargetPlatform? platform})
    : _platform = platform ?? defaultTargetPlatform;

  final EventKitApi _api;
  final TargetPlatform _platform;

  /// The fixed account id: there is one iCloud-style "account" per device.
  static const String accountId = 'eventkit';

  /// The account label. Data, not UI copy: the UI localizes the display name.
  static const String accountLabel = 'iCloud';

  @override
  CalendarSource get source => CalendarSource.apple;

  /// EventKit exists on iOS only.
  @override
  bool get isConfigured => _platform == TargetPlatform.iOS;

  static const ProviderAccount _account = ProviderAccount(
    source: CalendarSource.apple,
    accountId: accountId,
    label: accountLabel,
  );

  @override
  Future<Result<ProviderAccount?, AppFailure>> restore() => _run(() async {
    final status = await _api.authorizationStatus();
    return switch (status) {
      EventKitAuthStatus.fullAccess => const Ok(_account),
      EventKitAuthStatus.notDetermined => const Ok(null),
      _ => const Err(AppFailure.forbidden()),
    };
  });

  @override
  Future<Result<ProviderAccount, AppFailure>> signIn() => _run(() async {
    final status = await _api.requestFullAccess();
    return switch (status) {
      EventKitAuthStatus.fullAccess => const Ok(_account),
      // The prompt was dismissed without an answer.
      EventKitAuthStatus.notDetermined => const Err(AppFailure.cancelled()),
      // Refused, restricted by policy, or "add events only" (cannot read).
      _ => const Err(AppFailure.forbidden()),
    };
  });

  /// EventKit access cannot be revoked from the app. The caller clears the
  /// cache; the user turns access off in iOS Settings.
  @override
  Future<Result<void, AppFailure>> signOut() =>
      _run<void>(() async => const Ok<void, AppFailure>(null));

  @override
  Future<Result<List<CalendarInfo>, AppFailure>> calendars() => _run(() async {
    final denied = await _accessFailure();
    if (denied != null) return Err(denied);
    final list = await _api.calendars();
    final sorted = [...list]
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return Ok([for (final c in sorted) _info(c)]);
  });

  /// The id of the calendar new events go to by default, or null.
  Future<Result<String?, AppFailure>> defaultCalendarId() => _run(() async {
    final denied = await _accessFailure();
    if (denied != null) return Err(denied);
    return Ok(await _api.defaultCalendarId());
  });

  /// A full snapshot of [calendarId] in [window]. [syncToken] is ignored:
  /// EventKit has none.
  @override
  Future<Result<ProviderEventsPage, AppFailure>> events({
    required String calendarId,
    required ({DateTime startUtc, DateTime endUtc}) window,
    String? syncToken,
  }) => _run(() async {
    final denied = await _accessFailure();
    if (denied != null) return Err(denied);
    final calendars = await _api.calendars();
    final calendar = calendars.where((c) => c.id == calendarId).firstOrNull;
    if (calendar == null) {
      return const Err(AppFailure.notFound());
    }
    final dtos = await _api.events(
      calendarIds: [calendarId],
      startUtc: window.startUtc,
      endUtc: window.endUtc,
    );
    final byId = <String, CalendarEvent>{};
    for (final dto in dtos) {
      if (dto.calendarId != calendarId) continue;
      final CalendarEvent event;
      try {
        event = _toEvent(dto, calendar);
      } on FormatException {
        // One event the native side could not fully describe (no times or
        // date parts) is left out; the others of the calendar still show. Like
        // the Google and Microsoft providers. Nothing about it is logged: an
        // event is the user's data.
        continue;
      }
      byId[event.id] = event;
    }
    final upserts = byId.values.toList()
      ..sort((a, b) {
        final byStart = a.startsAt.compareTo(b.startsAt);
        return byStart != 0 ? byStart : a.id.compareTo(b.id);
      });
    return Ok(
      ProviderEventsPage(
        upserts: upserts,
        removedIds: const <String>{},
        nextSyncToken: null,
        fullResync: true,
      ),
    );
  });

  @override
  Future<Result<CalendarEvent, AppFailure>> createEvent(CalendarEvent event) =>
      _run(() async {
        final denied = await _accessFailure();
        if (denied != null) return Err(denied);
        final saved = await _api.save(_input(event));
        return Ok(_savedEvent(saved, event));
      });

  @override
  Future<Result<CalendarEvent, AppFailure>> updateEvent(CalendarEvent event) =>
      _run(() async {
        final id = AppleEventId.tryParse(event.id);
        if (id == null) {
          return const Err(AppFailure.badRequest());
        }
        final denied = await _accessFailure();
        if (denied != null) return Err(denied);
        final saved = await _api.save(_input(event, id: id));
        return Ok(_savedEvent(saved, event));
      });

  @override
  Future<Result<void, AppFailure>> deleteEvent(CalendarEvent event) =>
      _run<void>(() async {
        final id = AppleEventId.tryParse(event.id);
        if (id == null) {
          return const Err<void, AppFailure>(AppFailure.badRequest());
        }
        final denied = await _accessFailure();
        if (denied != null) return Err<void, AppFailure>(denied);
        try {
          await _api.delete(
            eventIdentifier: id.eventIdentifier,
            occurrenceStartUtc: id.occurrenceStartUtc,
          );
        } on EventKitException catch (e) {
          // Already gone counts as deleted.
          if (e.code != EventKitErrorCode.notFound) rethrow;
        }
        return const Ok<void, AppFailure>(null);
      });

  // -- plumbing --------------------------------------------------------------

  /// Runs [body], returning `notConfigured` off iOS and mapping every failure
  /// to an [AppFailure]. Nothing throws out of here.
  Future<Result<T, AppFailure>> _run<T>(
    Future<Result<T, AppFailure>> Function() body,
  ) async {
    if (!isConfigured) {
      return Err<T, AppFailure>(
        const AppFailure.notConfigured(debugMessage: 'EventKit is iOS only'),
      );
    }
    try {
      return await body();
    } on EventKitException catch (e) {
      return Err<T, AppFailure>(_failure(e));
    } on FormatException {
      return Err<T, AppFailure>(const AppFailure.invalidResponse());
    } on Object {
      return Err<T, AppFailure>(const AppFailure.unknown());
    }
  }

  static AppFailure _failure(EventKitException e) => switch (e.code) {
    EventKitErrorCode.denied || EventKitErrorCode.readOnly =>
      AppFailure.forbidden(debugMessage: e.code.name),
    EventKitErrorCode.notFound => AppFailure.notFound(
      debugMessage: e.code.name,
    ),
    EventKitErrorCode.badRequest => AppFailure.badRequest(
      debugMessage: e.code.name,
    ),
    EventKitErrorCode.failed => AppFailure.unknown(debugMessage: e.code.name),
    EventKitErrorCode.unavailable => AppFailure.notConfigured(
      debugMessage: e.code.name,
    ),
    EventKitErrorCode.malformed => AppFailure.invalidResponse(
      debugMessage: e.code.name,
    ),
  };

  /// Null when full access is granted; otherwise why not: never asked is
  /// `signedOut`, refused / restricted / add-only is `forbidden`.
  Future<AppFailure?> _accessFailure() async {
    final status = await _api.authorizationStatus();
    return switch (status) {
      EventKitAuthStatus.fullAccess => null,
      EventKitAuthStatus.notDetermined => const AppFailure.signedOut(),
      _ => const AppFailure.forbidden(),
    };
  }

  // -- mapping ---------------------------------------------------------------

  static CalendarInfo _info(EventKitCalendarDto c) => CalendarInfo(
    id: c.id,
    name: c.title,
    accountLabel: c.accountLabel.isEmpty ? accountLabel : c.accountLabel,
    colorValue: c.colorValue,
    isWritable: c.allowsContentModifications,
  );

  static CalendarEvent _toEvent(EventKitEventDto dto, EventKitCalendarDto cal) {
    final span = _span(dto);
    // An empty title stays empty: the UI shows its own placeholder.
    final title = dto.title.trim().isEmpty ? '' : dto.title;
    final location = dto.location;
    return CalendarEvent(
      id: AppleEventId.build(
        dto.eventIdentifier,
        occurrenceStart: dto.isRecurring
            ? DateTime.fromMillisecondsSinceEpoch(
                dto.occurrenceStartMs,
                isUtc: true,
              )
            : null,
      ),
      title: title,
      location: location == null || location.isEmpty ? null : location,
      latitude: _coords(dto)?.lat,
      longitude: _coords(dto)?.lng,
      startsAt: span.start,
      endsAt: span.end,
      isAllDay: dto.isAllDay,
      calendarId: cal.id,
      calendarName: cal.title,
      colorValue: cal.colorValue,
      isWritable: cal.allowsContentModifications,
    );
  }

  /// The saved event: what EventKit now holds for the fields we write, with
  /// the calendar's name, color and writability and the app-side fields
  /// (group, travel override) carried over from [sent].
  static CalendarEvent _savedEvent(EventKitEventDto dto, CalendarEvent sent) {
    final span = _span(dto);
    final location = dto.location;
    return sent.copyWith(
      id: AppleEventId.build(
        dto.eventIdentifier,
        occurrenceStart: dto.isRecurring
            ? DateTime.fromMillisecondsSinceEpoch(
                dto.occurrenceStartMs,
                isUtc: true,
              )
            : null,
      ),
      title: dto.title.trim().isEmpty ? '' : dto.title,
      location: location == null || location.isEmpty ? null : location,
      latitude: _coords(dto)?.lat,
      longitude: _coords(dto)?.lng,
      startsAt: span.start,
      endsAt: span.end,
      isAllDay: dto.isAllDay,
    );
  }

  /// The place's coordinates, only when the channel sent both.
  static ({double lat, double lng})? _coords(EventKitEventDto dto) {
    final lat = dto.latitude, lng = dto.longitude;
    return lat == null || lng == null ? null : (lat: lat, lng: lng);
  }

  /// Start and end as the model wants them: UTC instants for timed events,
  /// local midnights with an exclusive end for all-day ones. Throws
  /// [FormatException] if the native side left a needed field out.
  static ({DateTime start, DateTime end}) _span(EventKitEventDto dto) {
    if (!dto.isAllDay) {
      final startMs = dto.startMs;
      final endMs = dto.endMs;
      if (startMs == null || endMs == null) {
        throw const FormatException('timed event without startMs/endMs');
      }
      return (
        start: DateTime.fromMillisecondsSinceEpoch(startMs, isUtc: true),
        end: DateTime.fromMillisecondsSinceEpoch(endMs, isUtc: true),
      );
    }
    final sy = dto.startY, sm = dto.startM, sd = dto.startD;
    final ey = dto.endY, em = dto.endM, ed = dto.endD;
    if (sy == null ||
        sm == null ||
        sd == null ||
        ey == null ||
        em == null ||
        ed == null) {
      throw const FormatException('all-day event without date components');
    }
    final start = DateTime(sy, sm, sd);
    // EventKit's end is the last day, inclusive: add a day for the exclusive
    // end, and never let the end fall on or before the start.
    var end = DateTime(ey, em, ed + 1);
    if (!end.isAfter(start)) end = DateTime(sy, sm, sd + 1);
    return (start: start, end: end);
  }

  /// The channel input for [event]: a new event, or (with [id]) one
  /// occurrence of an existing one. Never carries notes.
  static EventKitEventInput _input(CalendarEvent event, {AppleEventId? id}) {
    final location = event.location;
    final base = EventKitEventInput(
      eventIdentifier: id?.eventIdentifier,
      occurrenceStartMs: id?.occurrenceStartUtc?.millisecondsSinceEpoch,
      calendarId: event.calendarId,
      title: event.title,
      location: location == null || location.isEmpty ? null : location,
      isAllDay: event.isAllDay,
    );
    if (!event.isAllDay) {
      return base.copyWith(
        startMs: event.startsAt.millisecondsSinceEpoch,
        endMs: event.endsAt.millisecondsSinceEpoch,
      );
    }
    final start = event.startsAt;
    // The model's end is exclusive; EventKit wants the last day.
    var last = DateTime(
      event.endsAt.year,
      event.endsAt.month,
      event.endsAt.day - 1,
    );
    final firstDay = DateTime(start.year, start.month, start.day);
    if (last.isBefore(firstDay)) last = firstDay;
    return base.copyWith(
      startY: start.year,
      startM: start.month,
      startD: start.day,
      endY: last.year,
      endM: last.month,
      endD: last.day,
    );
  }
}
