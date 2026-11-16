import 'package:flutter/services.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:navigatemyday/data/calendars/apple/models/eventkit_models.dart';

/// The method channel `ios/Runner/EventKitChannel.swift` answers on.
const String kEventKitChannel = 'nmd/eventkit';

/// Why an EventKit call failed. The Swift side sends the first five as
/// `FlutterError` codes; the last two come from this side.
enum EventKitErrorCode {
  /// Calendar access is not granted.
  denied,
  notFound,

  /// The calendar does not allow changes.
  readOnly,

  /// Invalid arguments, or an attempt to move an event between calendars.
  badRequest,

  /// EventKit failed (save, remove).
  failed,

  /// No native side answered (not iOS, or the channel is not registered).
  unavailable,

  /// The answer was not the expected shape.
  malformed,
}

/// A failed EventKit call. Carries no message text (it could name events);
/// the provider maps the [code] to an `AppFailure`.
class EventKitException implements Exception {
  const EventKitException(this.code);

  final EventKitErrorCode code;

  @override
  String toString() => 'EventKitException(${code.name})';
}

/// The native EventKit operations, behind an interface so nothing else
/// touches the platform channel. Every method throws only
/// [EventKitException].
abstract interface class EventKitApi {
  /// The current authorization. Never shows a prompt.
  Future<EventKitAuthStatus> authorizationStatus();

  /// Asks for full calendar access (iOS 17 `requestFullAccessToEvents`, iOS 16
  /// `requestAccess(to: .event)`) and returns the resulting status. A refusal
  /// is a status, not an exception.
  Future<EventKitAuthStatus> requestFullAccess();

  Future<List<EventKitCalendarDto>> calendars();

  /// Every occurrence overlapping `[startUtc, endUtc)` in [calendarIds].
  Future<List<EventKitEventDto>> events({
    required List<String> calendarIds,
    required DateTime startUtc,
    required DateTime endUtc,
  });

  /// Creates an event, or updates one occurrence (`.thisEvent`), and returns
  /// it as saved.
  Future<EventKitEventDto> save(EventKitEventInput input);

  /// Removes one occurrence (`.thisEvent`). Throws `notFound` if it is gone.
  Future<void> delete({
    required String eventIdentifier,
    DateTime? occurrenceStartUtc,
  });

  /// `defaultCalendarForNewEvents`, or null.
  Future<String?> defaultCalendarId();
}

/// [EventKitApi] over the `nmd/eventkit` method channel. Turns
/// `PlatformException` and malformed answers into [EventKitException].
class MethodChannelEventKitApi implements EventKitApi {
  MethodChannelEventKitApi({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(kEventKitChannel);

  final MethodChannel _channel;

  Future<T> _call<T>(
    String method,
    Map<String, Object?>? arguments,
    T Function(Object? raw) parse,
  ) async {
    try {
      final raw = await _channel.invokeMethod<Object?>(method, arguments);
      return parse(raw);
    } on PlatformException catch (e) {
      throw EventKitException(_codeFor(e.code));
    } on MissingPluginException {
      throw const EventKitException(EventKitErrorCode.unavailable);
    } on TypeError {
      throw const EventKitException(EventKitErrorCode.malformed);
    } on FormatException {
      throw const EventKitException(EventKitErrorCode.malformed);
    } on ArgumentError {
      throw const EventKitException(EventKitErrorCode.malformed);
    } on CheckedFromJsonException {
      throw const EventKitException(EventKitErrorCode.malformed);
    }
  }

  static EventKitErrorCode _codeFor(String code) => switch (code) {
    'denied' => EventKitErrorCode.denied,
    'notFound' => EventKitErrorCode.notFound,
    'readOnly' => EventKitErrorCode.readOnly,
    'badRequest' => EventKitErrorCode.badRequest,
    _ => EventKitErrorCode.failed,
  };

  static Map<String, dynamic> _map(Object? raw) =>
      Map<String, dynamic>.from(raw! as Map<Object?, Object?>);

  static List<T> _list<T>(
    Object? raw,
    T Function(Map<String, dynamic> json) fromJson,
  ) => [for (final item in raw! as List<Object?>) fromJson(_map(item))];

  @override
  Future<EventKitAuthStatus> authorizationStatus() =>
      _call('authorizationStatus', null, EventKitAuthStatus.fromWire);

  @override
  Future<EventKitAuthStatus> requestFullAccess() =>
      _call('requestFullAccess', null, EventKitAuthStatus.fromWire);

  @override
  Future<List<EventKitCalendarDto>> calendars() => _call(
    'calendars',
    null,
    (raw) => _list(raw, EventKitCalendarDto.fromJson),
  );

  @override
  Future<List<EventKitEventDto>> events({
    required List<String> calendarIds,
    required DateTime startUtc,
    required DateTime endUtc,
  }) => _call('events', {
    'calendarIds': calendarIds,
    'startMs': startUtc.millisecondsSinceEpoch,
    'endMs': endUtc.millisecondsSinceEpoch,
  }, (raw) => _list(raw, EventKitEventDto.fromJson));

  @override
  Future<EventKitEventDto> save(EventKitEventInput input) => _call(
    'save',
    // Absent keys, not nulls: the native side tests for presence.
    input.toJson()..removeWhere((_, value) => value == null),
    (raw) => EventKitEventDto.fromJson(_map(raw)),
  );

  @override
  Future<void> delete({
    required String eventIdentifier,
    DateTime? occurrenceStartUtc,
  }) => _call<void>('delete', {
    'eventIdentifier': eventIdentifier,
    if (occurrenceStartUtc != null)
      'occurrenceStartMs': occurrenceStartUtc.millisecondsSinceEpoch,
  }, (_) {});

  @override
  Future<String?> defaultCalendarId() =>
      _call('defaultCalendarId', null, (raw) => raw as String?);
}
