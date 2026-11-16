/// What the Next Up selection needs to know about one candidate (H-R3..H-R9).
typedef NextUpKey = ({
  String id,
  String title,
  String? address,
  DateTime startsAt,
  DateTime endsAt,
});

/// Picks and orders the Next Up stops among [items] (H-R3, H-R5..H-R9).
///
/// Shared by Home and Assisted Care (AC-R6, AC-R12, AC-R13, AC-R35). Keeps an
/// item when it passes [include] (calendar choice, all-day: the caller's
/// concern), has a non-blank address, has not ended at [now] (end-exclusive),
/// starts before the next local midnight (`DateTime(y, m, d + 1)`, so 23 and
/// 25-hour days work) and is not a multi-day event. Sorted by start, end, title
/// (case-insensitive), then id.
List<T> selectNextUp<T>(
  Iterable<T> items, {
  required DateTime now,
  required NextUpKey Function(T item) key,
  bool Function(T item)? include,
}) {
  final localNow = now.toLocal();
  final tomorrow = DateTime(localNow.year, localNow.month, localNow.day + 1);

  final selected = <({T item, NextUpKey key})>[];
  for (final item in items) {
    if (include != null && !include(item)) continue;
    final k = key(item);
    final address = k.address?.trim();
    if (address == null || address.isEmpty) continue;
    if (!k.endsAt.isAfter(now)) continue;
    if (!k.startsAt.isBefore(tomorrow)) continue;
    if (_isMultiDay(k)) continue;
    selected.add((item: item, key: k));
  }

  selected.sort((a, b) => compareNextUp(a.key, b.key));
  return [for (final s in selected) s.item];
}

/// Start, end, title (case-insensitive), then id (H-R9).
int compareNextUp(NextUpKey a, NextUpKey b) {
  final byStart = a.startsAt.compareTo(b.startsAt);
  if (byStart != 0) return byStart;
  final byEnd = a.endsAt.compareTo(b.endsAt);
  if (byEnd != 0) return byEnd;
  final byTitle = a.title.toLowerCase().compareTo(b.title.toLowerCase());
  if (byTitle != 0) return byTitle;
  return a.id.compareTo(b.id);
}

/// A timed event covering three or more local days, i.e. crossing two or more
/// local midnights (H-R5, same definition as Events).
bool _isMultiDay(NextUpKey k) {
  final start = k.startsAt.toLocal();
  final secondMidnight = DateTime(start.year, start.month, start.day + 2);
  return k.endsAt.isAfter(secondMidnight);
}
