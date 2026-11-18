import 'dart:ui' show Locale;

import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/features/announce/announced_directions.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/place_validation.dart';
import 'package:navigatemyday/data/places/places_providers.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';

/// How often the private copy's delete is tried after a successful upload
/// (P-R38: a failed delete would show the place twice).
const int _deleteAttempts = 3;

/// What a successful [PlacesActions.moveToGroup] left behind (P-R38).
enum PlaceMoveOutcome {
  /// Uploaded to the group and the private copy deleted.
  moved,

  /// Uploaded to the group, but the private copy could not be deleted after
  /// three tries. The place is listed once, as the shared one
  /// (P-R49); the UI says the private copy remains.
  privateCopyRemains,
}

/// The Places mutations (P-R14, P-R24, P-R25, P-R36..P-R38, P-R44).
///
/// Every method returns a [Result] and never throws; the UI maps the
/// [AppFailure] to copy. All dependencies are read before the first `await`,
/// so a call completes even if the provider is disposed meanwhile.
class PlacesActions extends Notifier<void> {
  @override
  void build() {}

  /// Saves a new private place (see `PlacesRepository.create`): [icon] is an
  /// `AppIcons.placeIconKeys` key or null (V-PL-12), and [pin] appends the
  /// place to the Home row in the same transaction (V-PL-13).
  Future<Result<SavedPlace, AppFailure>> create({
    String? id,
    required String name,
    required String address,
    double? lat,
    double? lng,
    String? googlePlaceId,
    PlaceCategory category = PlaceCategory.other,
    String? icon,
    bool pin = false,
    String? siriPhrase,
  }) {
    return ref
        .read(placesRepositoryProvider)
        .create(
          id: id,
          name: name,
          address: address,
          lat: lat,
          lng: lng,
          googlePlaceId: googlePlaceId,
          category: category,
          icon: icon,
          pin: pin,
          siriPhrase: siriPhrase,
        );
  }

  /// Saves the edited fields of a private place, including its `icon`. Never
  /// changes its pin (use [pin] and [unpin]).
  Future<Result<SavedPlace, AppFailure>> update(SavedPlace place) {
    return ref.read(placesRepositoryProvider).update(place);
  }

  /// Pins the place with [placeId] (private or shared, V-PL-3, V-PL-4) at the
  /// end of the Home row and returns its `pinOrder` (max + 1 over all pins,
  /// V-PL-5, V-HOME-5). Already pinned: the existing order. Pins are local, so
  /// any role may pin a shared place. An id that is a shared place in the
  /// Groups state is pinned with its group (shown as the shared one, P-R49);
  /// any other id must be a saved private place, else
  /// [AppFailure.notFound] and nothing is pinned.
  Future<Result<int, AppFailure>> pin(String placeId) {
    final groupId = _sharedGroupOf(placeId);
    return ref.read(placePinsRepositoryProvider).pin(placeId, groupId: groupId);
  }

  /// The group of the shared place with [placeId] in the Groups state, or
  /// null when there is none.
  String? _sharedGroupOf(String placeId) {
    final id = placeId.trim();
    for (final list in ref.read(groupsNotifierProvider).places.values) {
      for (final place in list) {
        if (place.id == id) return place.groupId;
      }
    }
    return null;
  }

  /// Removes the pin of [placeId] (V-PL-3). Idempotent. The UI asks for the
  /// "Unpin from Home?" confirmation before calling it.
  Future<Result<void, AppFailure>> unpin(String placeId) {
    return ref.read(placePinsRepositoryProvider).unpin(placeId);
  }

  /// Deletes a place and its pin (V-PL-17).
  ///
  /// A private one goes through the repository, which removes only a private
  /// pin. When the id is also a shared place in the Groups state (a private
  /// copy left by P-R38), the pin is first recorded under that group so it
  /// stays with the shared place; if that fails, nothing is deleted and the
  /// failure is returned.
  ///
  /// A shared one goes through Groups, and only when the user's role can edit
  /// (P-R36), else [AppFailure.forbidden]; once the Groups delete worked its
  /// pin is removed by the same rule as the pin cleanup (best effort; the
  /// cleanup also runs): a saved private copy with the same id keeps the pin,
  /// as a private one.
  Future<Result<void, AppFailure>> delete(PlaceEntry entry) async {
    switch (entry) {
      case PrivatePlaceEntry(:final place):
        final repository = ref.read(placesRepositoryProvider);
        final pins = ref.read(placePinsRepositoryProvider);
        final sharedGroupId = _sharedGroupOf(place.id);
        if (sharedGroupId != null) {
          final adopted = await pins.setGroup(place.id, sharedGroupId);
          if (adopted case Err<void, AppFailure>(:final error)) {
            return Err<void, AppFailure>(error);
          }
        }
        return repository.delete(place.id);
      case SharedPlaceEntry(:final place, :final role):
        if (!role.canEdit) {
          return const Err<void, AppFailure>(
            AppFailure.forbidden(debugMessage: 'role cannot delete places'),
          );
        }
        final pins = ref.read(placePinsRepositoryProvider);
        try {
          final failure = await ref
              .read(groupsNotifierProvider.notifier)
              .deletePlace(place.groupId, place.id);
          if (failure != null) return Err<void, AppFailure>(failure);
          await pins.removeShared(placeIds: [place.id]);
          return const Ok<void, AppFailure>(null);
        } catch (e) {
          return Err<void, AppFailure>(AppFailure.unknown(debugMessage: '$e'));
        }
    }
  }

  /// Saves the edited name and address of a shared place (P-R37): only when
  /// the user's role can edit (P-R36, else [AppFailure.forbidden]) and the
  /// fields are valid ([AppFailure.badRequest] with a `kPlace*Invalid`
  /// `serverCode`). The server re-geocodes.
  Future<Result<void, AppFailure>> updateShared(
    PlaceEntry entry, {
    required String name,
    required String address,
  }) async {
    if (entry is! SharedPlaceEntry) {
      return const Err<void, AppFailure>(
        AppFailure.badRequest(debugMessage: 'not a shared place'),
      );
    }
    if (!entry.role.canEdit) {
      return const Err<void, AppFailure>(
        AppFailure.forbidden(debugMessage: 'role cannot edit places'),
      );
    }
    final fields = validatePlaceFields(name: name, address: address);
    if (fields case Err<ValidPlaceFields, AppFailure>(:final error)) {
      return Err<void, AppFailure>(error);
    }
    final valid = (fields as Ok<ValidPlaceFields, AppFailure>).value;

    try {
      final failure = await ref
          .read(groupsNotifierProvider.notifier)
          .updatePlace(
            entry.place.groupId,
            entry.place.id,
            name: valid.name,
            address: valid.address,
          );
      return failure == null
          ? const Ok<void, AppFailure>(null)
          : Err<void, AppFailure>(failure);
    } catch (e) {
      return Err<void, AppFailure>(AppFailure.unknown(debugMessage: '$e'));
    }
  }

  /// Moves a private place into a group (P-R38, P-R40).
  ///
  /// Uploads [name] and [address] (the form's current values) through Groups
  /// `createPlace` with the place's own id as the client id, so a retry after
  /// an interrupted move is idempotent (P-R49); only on success is the private
  /// copy deleted (phrase and category are dropped, P-R39; the pin carries over
  /// because the id is reused, V-PL-18, and is recorded under the group before
  /// the private copy goes; if that fails three times for a pinned place the
  /// private copy is kept, so the pin is never left without a place). On an
  /// upload failure the private copy stays. Returns `Err` when the group is unknown,
  /// the role cannot edit ([AppFailure.forbidden]), a field is invalid
  /// ([AppFailure.badRequest]) or the upload fails. When the upload worked but
  /// the private copy could not be deleted it returns
  /// `Ok(PlaceMoveOutcome.privateCopyRemains)`.
  Future<Result<PlaceMoveOutcome, AppFailure>> moveToGroup({
    required SavedPlace place,
    required String groupId,
    required String name,
    required String address,
  }) async {
    final repository = ref.read(placesRepositoryProvider);
    final pins = ref.read(placePinsRepositoryProvider);
    final groups = ref.read(groupsNotifierProvider.notifier);
    final group = ref
        .read(groupsNotifierProvider)
        .groups
        .where((g) => g.id == groupId)
        .firstOrNull;
    if (group == null) {
      return const Err<PlaceMoveOutcome, AppFailure>(
        AppFailure.notFound(debugMessage: 'group not found'),
      );
    }
    if (!group.role.canEdit) {
      return const Err<PlaceMoveOutcome, AppFailure>(
        AppFailure.forbidden(debugMessage: 'role cannot add places'),
      );
    }

    final fields = validatePlaceFields(name: name, address: address);
    if (fields case Err<ValidPlaceFields, AppFailure>(:final error)) {
      return Err<PlaceMoveOutcome, AppFailure>(error);
    }
    final valid = (fields as Ok<ValidPlaceFields, AppFailure>).value;

    final AppFailure? uploadFailure;
    try {
      uploadFailure = await groups.createPlace(
        groupId,
        id: place.id,
        name: valid.name,
        address: valid.address,
      );
    } catch (e) {
      return Err<PlaceMoveOutcome, AppFailure>(
        AppFailure.unknown(debugMessage: '$e'),
      );
    }
    if (uploadFailure != null) {
      return Err<PlaceMoveOutcome, AppFailure>(uploadFailure);
    }

    Result<void, AppFailure> rehomed = await pins.setGroup(place.id, groupId);
    for (var i = 1; i < _deleteAttempts && rehomed.isErr; i++) {
      rehomed = await pins.setGroup(place.id, groupId);
    }
    // Only a pinned place needs its pin re-homed before the private copy
    // goes; for an unpinned one the update is a no-op.
    if (rehomed.isErr && place.pinOrder != null) {
      return const Ok<PlaceMoveOutcome, AppFailure>(
        PlaceMoveOutcome.privateCopyRemains,
      );
    }

    Result<void, AppFailure> deleted = await repository.delete(
      place.id,
      keepPin: true,
    );
    for (var i = 1; i < _deleteAttempts && deleted.isErr; i++) {
      deleted = await repository.delete(place.id, keepPin: true);
    }
    return Ok<PlaceMoveOutcome, AppFailure>(
      deleted.isOk
          ? PlaceMoveOutcome.moved
          : PlaceMoveOutcome.privateCopyRemains,
    );
  }

  /// Opens directions to the place's address with the default travel mode
  /// (P-R14). `Err` when the address is blank (P-R16: the UI hides "Go"
  /// then) or no maps app opened (the UI shows the shared failure copy,
  /// P-R15).
  Future<Result<void, AppFailure>> go(
    PlaceEntry entry, {
    void Function(String sentence)? screenReaderAnnounce,
  }) async {
    final address = entry.address.trim();
    if (address.isEmpty) {
      return const Err<void, AppFailure>(
        AppFailure.badRequest(debugMessage: 'blank address'),
      );
    }
    final directions = ref.read(announcedDirectionsProvider);
    final settings = ref.read(settingsNotifierProvider);
    try {
      final result = await directions.open(
        target: PlaceAnnounceTarget(entry.name),
        address: address,
        mode: settings.defaultTravelMode,
        settings: settings,
        // English only (l10n decision); the notifier has no BuildContext.
        l10n: lookupAppLocalizations(const Locale('en')),
        screenReaderAnnounce: screenReaderAnnounce,
      );
      // `busy` (double tap) and `cancelled` are Ok so the UI stays silent.
      return result == AnnouncedOpenResult.failed
          ? const Err<void, AppFailure>(
              AppFailure.unknown(debugMessage: 'no maps app opened'),
            )
          : const Ok<void, AppFailure>(null);
    } catch (e) {
      return Err<void, AppFailure>(AppFailure.unknown(debugMessage: '$e'));
    }
  }
}

/// The [PlacesActions] mutations.
///
/// Kept alive (not auto-dispose): Riverpod 3 throws when a disposed
/// notifier's `ref` is used, and callers hold the notifier from
/// `ref.read(placesActionsProvider.notifier)` without listening to it, so an
/// auto-dispose one would be gone before its method runs. [PlacesActions]
/// holds no state, so keeping it alive is safe.
final placesActionsProvider = NotifierProvider<PlacesActions, void>(
  PlacesActions.new,
);
