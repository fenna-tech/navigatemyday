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

  /// Always false for a shared place (P-R23).
  bool get isPinned => switch (this) {
    PrivatePlaceEntry(:final place) => place.isPinned,
    SharedPlaceEntry() => false,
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
