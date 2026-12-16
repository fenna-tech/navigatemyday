import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';

part 'place_entry.freezed.dart';

/// Read model for Places, Events and Assisted Care: a private [SavedPlace] or
/// a shared [GroupPlace] with its group and the user's role in it.
@freezed
sealed class PlaceEntry with _$PlaceEntry {
  const PlaceEntry._();

  const factory PlaceEntry.private(SavedPlace place) = PrivatePlaceEntry;

  const factory PlaceEntry.shared({
    required GroupPlace place,
    required String groupName,

    /// Gates edit, delete and move (P-R36).
    required GroupRole role,

    /// The pin from `place_pins` (V-PL-4); null when not pinned.
    int? pinOrder,
  }) = SharedPlaceEntry;

  String get id => switch (this) {
    PrivatePlaceEntry(:final place) => place.id,
    SharedPlaceEntry(:final place) => place.id,
  };

  String get name => switch (this) {
    PrivatePlaceEntry(:final place) => place.name,
    SharedPlaceEntry(:final place) => place.name,
  };

  String get address => switch (this) {
    PrivatePlaceEntry(:final place) => place.address,
    SharedPlaceEntry(:final place) => place.address,
  };

  bool get isShared => this is SharedPlaceEntry;

  /// Position in the Home row, one sequence across private and shared places
  /// (V-PL-4, V-PL-5); null when not pinned.
  int? get pinOrder => switch (this) {
    PrivatePlaceEntry(:final place) => place.pinOrder,
    SharedPlaceEntry(:final pinOrder) => pinOrder,
  };

  /// Whether the place is pinned to Home, private or shared (V-PL-4).
  bool get isPinned => pinOrder != null;

  /// The `AppIcons.placeIconKeys` key of a private place, or null for the
  /// default map pin. Always null for a shared place (P-R41).
  String? get icon => switch (this) {
    PrivatePlaceEntry(:final place) => place.icon,
    SharedPlaceEntry() => null,
  };

  /// [PlaceCategory.other] for a shared place (P-R41).
  PlaceCategory get category => switch (this) {
    PrivatePlaceEntry(:final place) => place.category,
    SharedPlaceEntry() => PlaceCategory.other,
  };

  /// Null for a shared place (P-R41).
  String? get siriPhrase => switch (this) {
    PrivatePlaceEntry(:final place) => place.siriPhrase,
    SharedPlaceEntry() => null,
  };

  String? get groupId => switch (this) {
    PrivatePlaceEntry() => null,
    SharedPlaceEntry(:final place) => place.groupId,
  };

  String? get groupName => switch (this) {
    PrivatePlaceEntry() => null,
    SharedPlaceEntry(:final groupName) => groupName,
  };
}

/// Google place id helpers for the Maps hand-off.
extension PlaceEntryGooglePlaceId on PlaceEntry {
  /// The Google place id of a private place chosen from address suggestions;
  /// null for typed addresses and for shared places (the server geocodes
  /// those and keeps no Google id).
  String? get googlePlaceId => switch (this) {
    PrivatePlaceEntry(:final place) => place.googlePlaceId,
    _ => null,
  };
}
