import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/maps/maps_launcher_provider.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/place_validation.dart';
import 'package:navigatemyday/data/places/places_providers.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/events/providers/settings_controller_provider.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';

/// How often the private copy's delete is tried after a successful upload
/// (P-R38: a failed delete would show the place twice).
const int _deleteAttempts = 3;

/// The Places mutations (P-R14, P-R24, P-R25, P-R36..P-R38, P-R44).
///
/// Every method returns a [Result] and never throws; the UI maps the
/// [AppFailure] to copy. All dependencies are read before the first `await`,
/// so a call completes even if the provider is disposed meanwhile.
class PlacesActions extends AutoDisposeNotifier<void> {
  @override
  void build() {}

  /// Saves a new private place (see `PlacesRepository.create`).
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
          isPinned: isPinned,
          siriPhrase: siriPhrase,
        );
  }

  /// Saves the edited fields of a private place.
  Future<Result<SavedPlace, AppFailure>> update(SavedPlace place) {
    return ref.read(placesRepositoryProvider).update(place);
  }

  /// Flips the pin of a private place (P-R23).
  Future<Result<SavedPlace, AppFailure>> togglePin(SavedPlace place) {
    return ref
        .read(placesRepositoryProvider)
        .update(place.copyWith(isPinned: !place.isPinned));
  }

  /// Deletes a place. A private one goes through the repository; a shared one
  /// through Groups, and only when the user's role can edit (P-R36), else
  /// [AppFailure.forbidden].
  Future<Result<void, AppFailure>> delete(PlaceEntry entry) async {
    switch (entry) {
      case PrivatePlaceEntry(:final place):
        return ref.read(placesRepositoryProvider).delete(place.id);
      case SharedPlaceEntry(:final place, :final role):
        if (!role.canEdit) {
          return const Err<void, AppFailure>(
            AppFailure.forbidden(debugMessage: 'role cannot delete places'),
          );
        }
        final failure = await ref
            .read(groupsNotifierProvider.notifier)
            .deletePlace(place.groupId, place.id);
        return failure == null
            ? const Ok<void, AppFailure>(null)
            : Err<void, AppFailure>(failure);
    }
  }

  /// Moves a private place into a group (P-R38, P-R40).
  ///
  /// Uploads [name] and [address] (the form's current values) through Groups
  /// `createPlace`; only on success is the private copy deleted (pin, phrase
  /// and category are dropped, P-R39). On an upload failure the private copy
  /// stays. Returns `Err` when the group is unknown, the role cannot edit
  /// ([AppFailure.forbidden]), a field is invalid ([AppFailure.badRequest]),
  /// the upload fails, or the private copy could not be deleted after the
  /// upload (the place then shows twice until the next delete).
  Future<Result<void, AppFailure>> moveToGroup({
    required SavedPlace place,
    required String groupId,
    required String name,
    required String address,
  }) async {
    final repository = ref.read(placesRepositoryProvider);
    final groups = ref.read(groupsNotifierProvider.notifier);
    final group = ref
        .read(groupsNotifierProvider)
        .groups
        .where((g) => g.id == groupId)
        .firstOrNull;
    if (group == null) {
      return const Err<void, AppFailure>(
        AppFailure.notFound(debugMessage: 'group not found'),
      );
    }
    if (!group.role.canEdit) {
      return const Err<void, AppFailure>(
        AppFailure.forbidden(debugMessage: 'role cannot add places'),
      );
    }

    final fields = validatePlaceFields(name: name, address: address);
    if (fields case Err<ValidPlaceFields, AppFailure>(:final error)) {
      return Err<void, AppFailure>(error);
    }
    final valid = (fields as Ok<ValidPlaceFields, AppFailure>).value;

    final uploadFailure = await groups.createPlace(
      groupId,
      name: valid.name,
      address: valid.address,
    );
    if (uploadFailure != null) return Err<void, AppFailure>(uploadFailure);

    Result<void, AppFailure> deleted = await repository.delete(place.id);
    for (var i = 1; i < _deleteAttempts && deleted.isErr; i++) {
      deleted = await repository.delete(place.id);
    }
    return deleted;
  }

  /// Opens directions to the place's address with the default travel mode
  /// (P-R14). `Err` when the address is blank (P-R16: the UI hides "Go"
  /// then) or no maps app opened (the UI shows the shared failure copy,
  /// P-R15).
  Future<Result<void, AppFailure>> go(PlaceEntry entry) async {
    final address = entry.address.trim();
    if (address.isEmpty) {
      return const Err<void, AppFailure>(
        AppFailure.badRequest(debugMessage: 'blank address'),
      );
    }
    final launcher = ref.read(mapsLauncherProvider);
    final mode = ref.read(settingsControllerProvider).defaultTravelMode;
    try {
      final opened = await launcher.openDirections(
        address: address,
        mode: mode,
      );
      return opened
          ? const Ok<void, AppFailure>(null)
          : const Err<void, AppFailure>(
              AppFailure.unknown(debugMessage: 'no maps app opened'),
            );
    } catch (e) {
      return Err<void, AppFailure>(AppFailure.unknown(debugMessage: '$e'));
    }
  }
}

/// The [PlacesActions] mutations.
final placesActionsProvider = NotifierProvider.autoDispose<PlacesActions, void>(
  PlacesActions.new,
);
