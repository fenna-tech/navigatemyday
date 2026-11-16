/// The app-wide id of a Google event: `google:<calendarId>:<eventId>`.
///
/// Neither part contains `:` (calendar ids are e-mail-like, event ids are
/// base32hex or custom ids of `a-v0-9`), so the id splits on the last colon.
/// The id of an expanded recurring instance is its own event id
/// (`<seriesId>_<timestamp>`), so it addresses that single occurrence.
final class GoogleEventId {
  const GoogleEventId({required this.calendarId, required this.eventId});

  static const String prefix = 'google:';

  /// The raw Google calendar id (not prefixed).
  final String calendarId;

  /// The raw Google event id.
  final String eventId;

  /// The id stored in `CalendarEvent.id`.
  static String build(String calendarId, String eventId) =>
      '$prefix$calendarId:$eventId';

  /// Splits [id], or returns null when it is not a Google event id.
  static GoogleEventId? tryParse(String id) {
    if (!id.startsWith(prefix)) return null;
    final rest = id.substring(prefix.length);
    final split = rest.lastIndexOf(':');
    if (split <= 0 || split == rest.length - 1) return null;
    return GoogleEventId(
      calendarId: rest.substring(0, split),
      eventId: rest.substring(split + 1),
    );
  }

  @override
  String toString() => build(calendarId, eventId);

  @override
  bool operator ==(Object other) =>
      other is GoogleEventId &&
      other.calendarId == calendarId &&
      other.eventId == eventId;

  @override
  int get hashCode => Object.hash(calendarId, eventId);
}
