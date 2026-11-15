import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';

/// The Places filter chips (P-R8). Exactly one is active; default [all].
enum PlacesFilter { all, pinned, mine, groups }

/// One SHARED section: the places of one group (P-R1).
typedef SharedPlacesSection = ({
  String groupId,
  String groupName,
  List<PlaceEntry> places,
});

/// The sections of the Places list after search and filter (P-R1..P-R9).
class PlacesSections {
  const PlacesSections({
    this.pinned = const <PlaceEntry>[],
    this.mine = const <PlaceEntry>[],
    this.shared = const <SharedPlacesSection>[],
  });

  /// Private places with `isPinned`.
  final List<PlaceEntry> pinned;

  /// Private places that are not pinned.
  final List<PlaceEntry> mine;

  /// One section per group with at least one matching place, ordered by group
  /// name (case-insensitive), then group id.
  final List<SharedPlacesSection> shared;

  /// True when there is nothing to show (P-R4).
  bool get isEmpty => pinned.isEmpty && mine.isEmpty && shared.isEmpty;
}

/// Searches, filters, sections and sorts [entries] (P-R1..P-R10).
///
/// [query] is trimmed and lower-cased; an empty query matches everything. A
/// place matches when the query is a substring of its name, address, voice
/// phrase or group name (P-R7). Search and [filter] combine with AND (P-R9).
/// Within a section places sort by name (case-insensitive), then `createdAt`
/// ascending, then id (P-R2); shared places have no `createdAt`, so they fall
/// back to id.
PlacesSections buildPlacesSections(
  List<PlaceEntry> entries, {
  required String query,
  required PlacesFilter filter,
}) {
  final needle = query.trim().toLowerCase();
  final pinned = <PlaceEntry>[];
  final mine = <PlaceEntry>[];
  final byGroup = <String, List<PlaceEntry>>{};
  final groupNames = <String, String>{};

  for (final entry in entries) {
    if (!_passesFilter(entry, filter)) continue;
    if (!_matches(entry, needle)) continue;
    if (entry is SharedPlaceEntry) {
      final groupId = entry.place.groupId;
      groupNames[groupId] = entry.groupName;
      (byGroup[groupId] ??= <PlaceEntry>[]).add(entry);
    } else if (entry.isPinned) {
      pinned.add(entry);
    } else {
      mine.add(entry);
    }
  }

  pinned.sort(_compareEntries);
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

bool _passesFilter(PlaceEntry entry, PlacesFilter filter) => switch (filter) {
  PlacesFilter.all => true,
  PlacesFilter.pinned => entry.isPinned,
  PlacesFilter.mine => !entry.isShared,
  PlacesFilter.groups => entry.isShared,
};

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
