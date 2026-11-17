import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';

/// The pins to the Home row for private and shared (group) places, one
/// sequence for both (V-PL-4, V-PL-5, table `place_pins`).
///
/// Every method returns a [Result] and never throws: storage errors are mapped
/// to [AppFailure.storage]. A blank place id is [AppFailure.badRequest] with
/// `kPlaceIdInvalid`. Pins are local: a viewer in a group can pin a shared
/// place too (V-PL-4). There is no reorder: a pin always goes to the end.
abstract interface class PlacePinsRepository {
  /// Place id to `pinOrder`, now and after every change (V-HOME-4). A read
  /// error is emitted as an [Err] and the stream stays open.
  Stream<Result<Map<String, int>, AppFailure>> watchPins();

  /// Pins [placeId] at the end of the Home row (`pinOrder` = max + 1 over all
  /// pins, private and shared, V-PL-5, V-HOME-5) and returns that order. The
  /// max and the insert run in one transaction. A place that is already
  /// pinned keeps its order, which is returned unchanged.
  Future<Result<int, AppFailure>> pin(String placeId);

  /// Removes the pin of [placeId] (V-PL-3). Idempotent: an unpinned or unknown
  /// id is `Ok`. The other pins keep their orders.
  Future<Result<void, AppFailure>> unpin(String placeId);

  /// Removes the pins of all [placeIds] in one transaction (V-PL-4: a shared
  /// place that was tombstoned or whose group was left). Idempotent.
  Future<Result<void, AppFailure>> unpinAll(Iterable<String> placeIds);
}
