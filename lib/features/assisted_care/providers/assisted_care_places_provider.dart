import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/features/assisted_care/providers/assisted_care_stops_provider.dart';
import 'package:navigatemyday/features/places/places_selection.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';

// Hand-written (not `@riverpod`): `placeEntriesProvider` reaches
// `drift_flutter`, which riverpod_generator's analyzer cannot link (see
// build.yaml).

/// At most this many Quick Places (AC-R19).
const int assistedCareMaxPlaces = 4;

/// The Quick Places and where they came from (AC-R17..AC-R21).
class AssistedCarePlaces {
  const AssistedCarePlaces({
    this.entries = const <PlaceEntry>[],
    this.groupName,
  });

  /// At most [assistedCareMaxPlaces] places, in Places order, all with an
  /// address (AC-R20).
  final List<PlaceEntry> entries;

  /// The assisted group's name when [entries] are its shared places, null when
  /// they are the user's private places (Q5: the heading follows this).
  final String? groupName;

  /// Whether [entries] are the assisted group's places.
  bool get isGroupSource => groupName != null;
}

/// Picks the Quick Places from [entries] (AC-R17..AC-R20).
///
/// With [group] (id and name of the resolved assisted group): its shared
/// places. When it has none (or none are loaded), and with no group: the
/// private pinned places, else the private saved ones (Q2, Q3). Places with a
/// blank address are dropped before choosing (Q4); order follows Places
/// (`buildPlacesSections`); the first [assistedCareMaxPlaces] are kept.
AssistedCarePlaces selectAssistedCarePlaces(
  List<PlaceEntry> entries, {
  ({String id, String name})? group,
}) {
  final sections = buildPlacesSections([
    for (final e in entries)
      if (e.address.trim().isNotEmpty) e,
  ], query: '');

  if (group != null) {
    for (final section in sections.shared) {
      if (section.groupId == group.id && section.places.isNotEmpty) {
        return AssistedCarePlaces(
          entries: section.places.take(assistedCareMaxPlaces).toList(),
          groupName: group.name,
        );
      }
    }
  }

  final pinnedPrivate = sections.pinned.where((e) => !e.isShared).toList();
  final private = pinnedPrivate.isNotEmpty ? pinnedPrivate : sections.mine;
  return AssistedCarePlaces(
    entries: private.take(assistedCareMaxPlaces).toList(),
  );
}

/// The Quick Places for Assisted Care. Loading and error read as no places
/// (AC-R26).
final assistedCarePlacesProvider = Provider.autoDispose<AssistedCarePlaces>((
  ref,
) {
  final entries = ref.watch(placeEntriesProvider).valueOrNull;
  if (entries == null) return const AssistedCarePlaces();
  final group = ref.watch(assistedCareGroupProvider);
  return selectAssistedCarePlaces(
    entries,
    group: group == null ? null : (id: group.id, name: group.name),
  );
});
