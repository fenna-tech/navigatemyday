import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:navigatemyday/data/places/models/place_category.dart';

export 'package:navigatemyday/data/places/models/place_category.dart';

part 'saved_place.freezed.dart';

/// A private place saved on this device (drift table `saved_places`).
///
/// Built by the repository, which trims and validates the text fields and sets
/// both timestamps; the UI never creates one directly.
@freezed
abstract class SavedPlace with _$SavedPlace {
  const factory SavedPlace({
    /// UUID v4.
    required String id,

    /// Trimmed, 1..120 characters.
    required String name,

    /// Trimmed, 1..400 characters.
    required String address,

    /// WGS84 degrees from Place Details; null for typed text.
    double? lat,
    double? lng,

    /// Places API (New) place id; null for typed text.
    String? googlePlaceId,

    /// UTC instant [lat] / [lng] were last fetched from Google Place Details.
    /// Google's terms allow caching coordinates for 30 days, so the
    /// `PlaceCoordinateRefresher` renews or clears them. Null when there are no
    /// Google coordinates (typed text, or cleared after a failed refresh).
    DateTime? coordinatesFetchedAt,
    @Default(PlaceCategory.other) PlaceCategory category,
    @Default(false) bool isPinned,

    /// A stored, searchable label (no Siri integration); trimmed, never empty.
    String? siriPhrase,

    /// UTC.
    required DateTime createdAt,

    /// UTC.
    required DateTime updatedAt,
  }) = _SavedPlace;
}

/// Orders places by name (case-insensitive, plain code units after
/// lower-casing), then `createdAt` ascending, then `id` (P-R2).
///
/// `List.sort` is not stable, so callers sorting by name must use this
/// comparator to get a deterministic order for equal names.
int compareSavedPlaces(SavedPlace a, SavedPlace b) {
  final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
  if (byName != 0) return byName;
  final byCreated = a.createdAt.compareTo(b.createdAt);
  if (byCreated != 0) return byCreated;
  return a.id.compareTo(b.id);
}
