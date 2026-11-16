/// The id of an Apple Calendar event in our model: `apple:<eventIdentifier>`
/// for a single event, `apple:<eventIdentifier>@<occurrenceStartUtc>` for an
/// occurrence of a recurring event.
///
/// EventKit gives every occurrence of a series the same `eventIdentifier`, so
/// the occurrence start (UTC ISO 8601) is what tells them apart, and it is
/// what the native side uses to find the right one to edit or delete.
///
/// A single event keeps a stable id when its time changes, which is why the
/// start is only added for recurring ones.
final class AppleEventId {
  const AppleEventId(this.eventIdentifier, [this.occurrenceStartUtc]);

  /// The prefix of every Apple event id.
  static const String prefix = 'apple:';

  /// `EKEvent.eventIdentifier`. May itself contain `:`.
  final String eventIdentifier;

  /// The occurrence start (UTC) for a recurring event, else null.
  final DateTime? occurrenceStartUtc;

  /// The id string for [eventIdentifier] and an optional occurrence start.
  static String build(String eventIdentifier, {DateTime? occurrenceStart}) {
    if (occurrenceStart == null) return '$prefix$eventIdentifier';
    return '$prefix$eventIdentifier@'
        '${occurrenceStart.toUtc().toIso8601String()}';
  }

  /// Parses [id], or returns null if it is not an Apple event id.
  ///
  /// Splits at the last `@`. If what follows is not a UTC timestamp the whole
  /// remainder is the identifier (an identifier that happens to contain `@`).
  static AppleEventId? tryParse(String id) {
    if (!id.startsWith(prefix)) return null;
    final rest = id.substring(prefix.length);
    if (rest.isEmpty) return null;
    final at = rest.lastIndexOf('@');
    if (at > 0 && at < rest.length - 1) {
      final time = DateTime.tryParse(rest.substring(at + 1));
      if (time != null && time.isUtc) {
        return AppleEventId(rest.substring(0, at), time);
      }
    }
    return AppleEventId(rest);
  }

  @override
  String toString() =>
      build(eventIdentifier, occurrenceStart: occurrenceStartUtc);

  @override
  bool operator ==(Object other) =>
      other is AppleEventId &&
      other.eventIdentifier == eventIdentifier &&
      other.occurrenceStartUtc == occurrenceStartUtc;

  @override
  int get hashCode => Object.hash(eventIdentifier, occurrenceStartUtc);
}
