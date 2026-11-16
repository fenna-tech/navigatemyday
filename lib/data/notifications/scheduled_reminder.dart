/// One local notification to schedule: a "leave by" reminder for an event.
class ScheduledReminder {
  ScheduledReminder({
    required this.id,
    required this.title,
    required this.body,
    required this.fireAtUtc,
    required this.payload,
  }) : assert(fireAtUtc.isUtc, 'fireAtUtc must be a UTC DateTime');

  /// Notification id; scheduling the same id again replaces the earlier one.
  final int id;
  final String title;
  final String body;

  /// When the notification fires (UTC).
  final DateTime fireAtUtc;

  /// The event id; handed back to the tap handler.
  final String payload;

  @override
  bool operator ==(Object other) =>
      other is ScheduledReminder &&
      other.id == id &&
      other.title == title &&
      other.body == body &&
      other.fireAtUtc == fireAtUtc &&
      other.payload == payload;

  @override
  int get hashCode => Object.hash(id, title, body, fireAtUtc, payload);

  @override
  String toString() =>
      'ScheduledReminder(id: $id, fireAtUtc: $fireAtUtc, payload: $payload)';
}
