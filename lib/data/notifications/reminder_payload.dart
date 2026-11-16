/// The payload of a leave-by notification: the event id and the start time the
/// reminder was planned for.
///
/// Format `v1|<startsAtMs>|<eventId>`: `startsAtMs` is the event start as UTC
/// milliseconds since the epoch, and the event id comes last so a `|` inside
/// it is safe. The start time lets `ReminderSync` tell a reminder that is
/// still right (RM-10) from one planned for an event that has moved.
typedef ReminderPayload = ({String eventId, int? startsAtMs});

const String _versionPrefix = 'v1|';

/// Encodes the payload of the reminder for [eventId] starting at [startsAt].
String encodeReminderPayload({
  required String eventId,
  required DateTime startsAt,
}) => '$_versionPrefix${startsAt.toUtc().millisecondsSinceEpoch}|$eventId';

/// Decodes [payload]. A payload that is not `v1|<ms>|<id>` (an older or
/// foreign one) is returned as-is as the event id, with a null `startsAtMs`.
/// Null in, null out. Never throws.
ReminderPayload? decodeReminderPayload(String? payload) {
  if (payload == null) return null;
  if (payload.startsWith(_versionPrefix)) {
    final separator = payload.indexOf('|', _versionPrefix.length);
    if (separator > 0 && separator < payload.length - 1) {
      final startsAtMs = int.tryParse(
        payload.substring(_versionPrefix.length, separator),
      );
      if (startsAtMs != null) {
        return (
          eventId: payload.substring(separator + 1),
          startsAtMs: startsAtMs,
        );
      }
    }
  }
  return (eventId: payload, startsAtMs: null);
}
