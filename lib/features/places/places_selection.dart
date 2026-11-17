import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';

/// One SHARED section: the places of one group (P-R1).
typedef SharedPlacesSection = ({
  String groupId,
  String groupName,
  List<PlaceEntry> places,
});

/// The sections of the Places list after search (V-PL-4, V-PL-6, V-PL-7).
class PlacesSections {
  const PlacesSections({
    this.pinned = const <PlaceEntry>[],
    this.mine = const <PlaceEntry>[],
    this.shared = const <SharedPlacesSection>[],
  });

  /// Every matching pinned place, private and shared, by `pinOrder` then id.
  /// The list does not render it; CarPlay and Assisted Care use it (V-PL-4).
  final List<PlaceEntry> pinned;

  /// Every matching private place, pinned included, in P-R2 order.
  final List<PlaceEntry> mine;

  /// One section per group with at least one matching place (pinned ones
  /// included), ordered by group name (case-insensitive), then group id.
  final List<SharedPlacesSection> shared;

  /// True when there is nothing to show in the list (V-PL-8).
  bool get isEmpty => mine.isEmpty && shared.isEmpty;
}

/// Searches, sections and sorts [entries] (V-PL-4, V-PL-6, V-PL-7).
///
/// [query] is trimmed and lower-cased; an empty query matches everything. A
/// place matches when the query is a substring of its name, address, voice
/// phrase or group name. Within a section places sort by name
/// (case-insensitive), then `createdAt` ascending, then id (P-R2); shared
/// places have no `createdAt`, so they fall back to id.
PlacesSections buildPlacesSections(
  List<PlaceEntry> entries, {
  required String query,
}) {
  final needle = query.trim().toLowerCase();
  final pinned = <PlaceEntry>[];
  final mine = <PlaceEntry>[];
  final byGroup = <String, List<PlaceEntry>>{};
  final groupNames = <String, String>{};

  for (final entry in entries) {
    if (!_matches(entry, needle)) continue;
    if (entry.isPinned) pinned.add(entry);
    if (entry is SharedPlaceEntry) {
      final groupId = entry.place.groupId;
      groupNames[groupId] = entry.groupName;
      (byGroup[groupId] ??= <PlaceEntry>[]).add(entry);
    } else {
      mine.add(entry);
    }
  }

  pinned.sort((a, b) {
    final byOrder = a.pinOrder!.compareTo(b.pinOrder!);
    return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
  });
  mine.sort(_compareEntries);

  final groupIds = byGroup.keys.toList()
    ..sort((a, b) {
      final byName = groupNames[a]!.toLowerCase().compareTo(
        groupNames[b]!.toLowerCase(),
      );
      return byName != 0 ? byName : a.compareTo(b);
    });

  return PlacesSections(
    pinned: pinned,
    mine: mine,
    shared: [
      for (final id in groupIds)
        (
          groupId: id,
          groupName: groupNames[id]!,
          places: byGroup[id]!..sort(_compareEntries),
        ),
    ],
  );
}

bool _matches(PlaceEntry entry, String needle) {
  if (needle.isEmpty) return true;
  return entry.name.toLowerCase().contains(needle) ||
      entry.address.toLowerCase().contains(needle) ||
      (entry.siriPhrase?.toLowerCase().contains(needle) ?? false) ||
      (entry.groupName?.toLowerCase().contains(needle) ?? false);
}

int _compareEntries(PlaceEntry a, PlaceEntry b) {
  if (a is PrivatePlaceEntry && b is PrivatePlaceEntry) {
    return compareSavedPlaces(a.place, b.place);
  }
  final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
  return byName != 0 ? byName : a.id.compareTo(b.id);
}
