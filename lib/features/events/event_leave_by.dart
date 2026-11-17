/// When to leave for an event (V-EV-7).
sealed class LeaveBy {
  const LeaveBy();
}

/// Leave at [at]; the instant is still ahead of "now".
final class LeaveByAt extends LeaveBy {
  const LeaveByAt(this.at);

  final DateTime at;

  @override
  bool operator ==(Object other) => other is LeaveByAt && other.at == at;

  @override
  int get hashCode => Object.hash(LeaveByAt, at);
}

/// Leave now; the leave-by instant is not after "now".
final class LeaveNow extends LeaveBy {
  const LeaveNow();

  @override
  bool operator ==(Object other) => other is LeaveNow;

  @override
  int get hashCode => (LeaveNow).hashCode;
}

/// V-EV-7. The leave-by instant is `startsAt - etaMinutes`.
///
/// Returns null when [etaMinutes] is null (no leave-by without an ETA),
/// [LeaveNow] when that instant is not after [now], else [LeaveByAt].
/// Pure: instants are compared as given and returned unchanged in kind.
LeaveBy? leaveByFor({
  required DateTime startsAt,
  required int? etaMinutes,
  required DateTime now,
}) {
  if (etaMinutes == null) return null;
  final at = startsAt.subtract(Duration(minutes: etaMinutes));
  return at.isAfter(now) ? LeaveByAt(at) : const LeaveNow();
}
