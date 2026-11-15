import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/result.dart';

/// Private saved places on this device (spec `docs/design/places/spec.md`
/// section 5).
///
/// Every method returns a [Result] and never throws: database errors are
/// mapped to [AppFailure.storage]. Shared (group) places are not here; they
/// come from the Groups repository.
abstract interface class PlacesRepository {
  /// Emits the full private list now and after every write, ordered by
  /// `createdAt` then `id` (callers sort for display). A read error is emitted
  /// as an [Err] and the stream stays open.
  Stream<Result<List<SavedPlace>, AppFailure>> watchAll();

  /// The same list as one [watchAll] emission.
  Future<Result<List<SavedPlace>, AppFailure>> getAll();

  /// The place with [id], or `Ok(null)` when there is none.
  Future<Result<SavedPlace?, AppFailure>> getById(String id);

  /// Saves a new place.
  ///
  /// Generates the UUID v4 id (unless [id] is given, for the move flow,
  /// P-R38) and the UTC `createdAt` / `updatedAt`. Name and address are
  /// trimmed and validated (1..120 / 1..400, P-R19, P-R20): a violation returns
  /// [AppFailure.badRequest] whose `serverCode` is one of the `kPlace*Invalid`
  /// codes. Coordinates must be both set or both null, within range; when
  /// they come with a [googlePlaceId] they are Google's and
  /// `coordinatesFetchedAt` is set to now (30-day policy). A blank
  /// [googlePlaceId] or [siriPhrase] is stored as null. An [id] that already
  /// exists is [AppFailure.conflict].
  Future<Result<SavedPlace, AppFailure>> create({
    String? id,
    required String name,
    required String address,
    double? lat,
    double? lng,
    String? googlePlaceId,
    PlaceCategory category = PlaceCategory.other,
    bool isPinned = false,
    String? siriPhrase,
  });

  /// Replaces the editable fields of [place] (same validation and trimming as
  /// [create]) and bumps `updatedAt`. `id` and `createdAt` are kept from the
  /// stored row. `coordinatesFetchedAt` is derived, never taken from [place]:
  /// null without coordinates; now when the coordinates or place id changed and
  /// a place id is set; otherwise the stored value. A missing id is [AppFailure.notFound]. Returns the stored
  /// place.
  Future<Result<SavedPlace, AppFailure>> update(SavedPlace place);

  /// Stores coordinates fetched from Google for [id] and stamps
  /// `coordinatesFetchedAt` with now, or, when [lat] and [lng] are both null,
  /// clears `lat`, `lng` and `coordinatesFetchedAt` (address and place id stay).
  /// Does not change `updatedAt`: it is a background refresh, not a user edit.
  /// A missing id is [AppFailure.notFound]; one null and one set is
  /// [AppFailure.badRequest].
  Future<Result<SavedPlace, AppFailure>> updateCoordinates(
    String id, {
    required double? lat,
    required double? lng,
  });

  /// Idempotent: deleting a missing id is `Ok`.
  Future<Result<void, AppFailure>> delete(String id);
}
