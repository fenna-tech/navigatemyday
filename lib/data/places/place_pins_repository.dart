import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';

/// How long a shared pin must stay missing before a complete sync may remove
/// it for absence: its place missing from its group, or its group missing from
/// the user's groups (`PlacePinsRepository.reconcileShared`). Two misses at
/// least this far apart are needed, so two complete syncs in one session (a
/// 410 reset minutes after the startup sync) never remove a pin, nor does a
/// server that briefly answers a group without its places.
const Duration kPinMissingGrace = Duration(hours: 24);

/// What a complete Groups sync (a full sync that finished and returned at
/// least one group) says about shared places, for
/// [PlacePinsRepository.reconcileShared].
class SharedPinsSnapshot {
  const SharedPinsSnapshot({
    required this.groupIds,
    required this.placeIdsByGroup,
  });

  /// Every group the user belongs to after the sync.
  final Set<String> groupIds;

  /// The groups whose full snapshot was in the answer, each with the ids of
  /// all its places. A group that is not a key here says nothing about its
  /// places.
  final Map<String, Set<String>> placeIdsByGroup;
}

/// The pins to the Home row for private and shared (group) places, one
/// sequence for both (V-PL-4, V-PL-5, table `place_pins`).
///
/// Every method returns a [Result] and never throws: storage errors are mapped
/// to [AppFailure.storage]. A blank place id is [AppFailure.badRequest] with
/// `kPlaceIdInvalid`. Pins are local: a viewer in a group can pin a shared
/// place too (V-PL-4). There is no reorder: a pin always goes to the end.
///
/// A shared pin stores its group and is removed only on positive evidence:
/// a place tombstone, its group tombstoned, revoked, left or deleted, or a
/// complete sync ([reconcileShared]). Removing a shared pin whose id is also
/// a saved private place keeps the pin as a private one.
abstract interface class PlacePinsRepository {
  /// Place id to `pinOrder`, now and after every change (V-HOME-4). A read
  /// error is emitted as an [Err] and the stream stays open.
  Stream<Result<Map<String, int>, AppFailure>> watchPins();

  /// Pins [placeId] at the end of the Home row (`pinOrder` = max + 1 over all
  /// pins, private and shared, V-PL-5, V-HOME-5) and returns that order. The
  /// max and the insert run in one transaction. A place that is already
  /// pinned keeps its order (and group), which is returned unchanged.
  ///
  /// [groupId] is the group of a shared place; null pins a private place,
  /// which must exist as a saved place in the same transaction, else
  /// [AppFailure.notFound] and nothing is stored.
  Future<Result<int, AppFailure>> pin(String placeId, {String? groupId});

  /// Records that the pinned place [placeId] now belongs to [groupId] (a
  /// private place moved to a group keeps its pin, V-PL-18). No pin: `Ok`.
  Future<Result<void, AppFailure>> setGroup(String placeId, String groupId);

  /// Removes the pin of [placeId] (V-PL-3). Idempotent: an unpinned or unknown
  /// id is `Ok`. The other pins keep their orders.
  Future<Result<void, AppFailure>> unpin(String placeId);

  /// Removes the pins of all [placeIds] in one transaction. Idempotent.
  Future<Result<void, AppFailure>> unpinAll(Iterable<String> placeIds);

  /// Removes, in one transaction, the pins of the tombstoned [placeIds] and
  /// every pin whose group is in [groupIds] (tombstoned, revoked, left or
  /// deleted; V-PL-4). A pin whose id is also a saved private place becomes
  /// a private pin instead. Idempotent.
  Future<Result<void, AppFailure>> removeShared({
    Iterable<String> placeIds = const [],
    Iterable<String> groupIds = const [],
  });

  /// Applies a complete sync to the shared pins, in one transaction:
  /// - a pin whose place is in the answer takes that place's group and is no
  ///   longer missing;
  /// - a shared pin whose group is present but not in
  ///   [SharedPinsSnapshot.placeIdsByGroup] says nothing about its place; its
  ///   group was seen, so its missing mark is cleared;
  /// - a shared pin that is missing (its group is not in
  ///   [SharedPinsSnapshot.groupIds], or its place is absent from its group's
  ///   full snapshot) is marked missing at [now] (UTC) the first time. It is
  ///   removed only when the mark is at least [kPinMissingGrace] older than
  ///   [now]; a younger mark is left as it is.
  ///
  /// Explicit evidence ([removeShared]) still removes at once. Removal follows
  /// [removeShared] (a saved private place keeps the pin).
  Future<Result<void, AppFailure>> reconcileShared(
    SharedPinsSnapshot snapshot, {
    required DateTime now,
  });

  /// Removes the private pins (no group) whose place is not a saved place.
  Future<Result<void, AppFailure>> removeOrphanedPrivatePins();
}
