import 'package:navigatemyday/data/calendars/apple/eventkit_channel.dart';
import 'package:navigatemyday/data/calendars/apple/models/eventkit_models.dart';

/// In-memory [EventKitApi] for tests and the demo profile. It holds no sample
/// data: tests set [status], [calendarList] and [eventList] themselves.
///
/// Set [failures] to make one method throw an [EventKitException]. Every call
/// is recorded in [calls].
class FakeEventKitApi implements EventKitApi {
  FakeEventKitApi({
    this.status = EventKitAuthStatus.fullAccess,
    this.requestResult,
    this.calendarList = const <EventKitCalendarDto>[],
    this.eventList = const <EventKitEventDto>[],
    this.defaultCalendar,
  });

  /// What [authorizationStatus] reports. [requestFullAccess] sets it to
  /// [requestResult] (default: unchanged).
  EventKitAuthStatus status;
  EventKitAuthStatus? requestResult;
  List<EventKitCalendarDto> calendarList;
  List<EventKitEventDto> eventList;
  String? defaultCalendar;

  /// Method name -> the exception it throws (`authorizationStatus`,
  /// `requestFullAccess`, `calendars`, `events`, `save`, `delete`,
  /// `defaultCalendarId`).
  final Map<String, EventKitException> failures = {};

  /// Replaces the default echo of [save].
  EventKitEventDto Function(EventKitEventInput input)? onSave;

  /// Method names in call order.
  final List<String> calls = [];
  final List<EventKitEventInput> savedInputs = [];
  final List<({String eventIdentifier, DateTime? occurrenceStartUtc})> deleted =
      [];
  final List<({List<String> calendarIds, DateTime startUtc, DateTime endUtc})>
  eventQueries = [];

  int _created = 0;

  void _enter(String method) {
    calls.add(method);
    final failure = failures[method];
    if (failure != null) throw failure;
  }

  @override
  Future<EventKitAuthStatus> authorizationStatus() async {
    _enter('authorizationStatus');
    return status;
  }

  @override
  Future<EventKitAuthStatus> requestFullAccess() async {
    _enter('requestFullAccess');
    status = requestResult ?? status;
    return status;
  }

  @override
  Future<List<EventKitCalendarDto>> calendars() async {
    _enter('calendars');
    return calendarList;
  }

  @override
  Future<List<EventKitEventDto>> events({
    required List<String> calendarIds,
    required DateTime startUtc,
    required DateTime endUtc,
  }) async {
    _enter('events');
    eventQueries.add((
      calendarIds: calendarIds,
      startUtc: startUtc,
      endUtc: endUtc,
    ));
    return eventList;
  }

  @override
  Future<EventKitEventDto> save(EventKitEventInput input) async {
    _enter('save');
    savedInputs.add(input);
    final custom = onSave;
    if (custom != null) return custom(input);
    final start =
        input.startMs ??
        DateTime(
          input.startY!,
          input.startM!,
          input.startD!,
        ).millisecondsSinceEpoch;
    return EventKitEventDto(
      eventIdentifier: input.eventIdentifier ?? 'created-${++_created}',
      calendarId: input.calendarId,
      title: input.title,
      location: input.location,
      isAllDay: input.isAllDay,
      isRecurring: input.occurrenceStartMs != null,
      occurrenceStartMs: input.isAllDay ? start : input.startMs!,
      startMs: input.startMs,
      endMs: input.endMs,
      startY: input.startY,
      startM: input.startM,
      startD: input.startD,
      endY: input.endY,
      endM: input.endM,
      endD: input.endD,
    );
  }

  @override
  Future<void> delete({
    required String eventIdentifier,
    DateTime? occurrenceStartUtc,
  }) async {
    _enter('delete');
    deleted.add((
      eventIdentifier: eventIdentifier,
      occurrenceStartUtc: occurrenceStartUtc,
    ));
  }

  @override
  Future<String?> defaultCalendarId() async {
    _enter('defaultCalendarId');
    return defaultCalendar;
  }
}
