// Sample data for the Places tests (docs/design/places/spec.md section 6).
//
// The four legacy places come from `buildSamplePlaces` (lib/data/fakes) so
// the fixtures and the demo profile agree. `fxPlacesOverrides` wires the fakes
// into a ProviderContainer for the Events, Home and Assisted Care tests.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:navigatemyday/data/announce/destination_announcer.dart';
import 'package:navigatemyday/data/fakes/fake_address_search.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/fakes/sample_places.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';
import 'package:navigatemyday/data/groups/groups_repository.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/places_providers.dart';
import 'package:navigatemyday/data/places/places_repository.dart';
import 'package:navigatemyday/data/result.dart';

import 'announce_fixtures.dart';

/// The instant the Places fixtures are built relative to (UTC).
final DateTime fxPlacesNow = DateTime.utc(2026, 11, 15, 12);

/// The four places the legacy controller seeded in every build
/// (`buildSamplePlaces` with the Events-only Oak Clinic).
List<SavedPlace> fxDefaultPlaces() =>
    buildSamplePlaces(fxPlacesNow, includeOakClinic: true);

/// Pinned, home, `742 Evergreen Ter`.
final SavedPlace fxHome = fxDefaultPlaces()[0];

/// Fitness, phrase `Take me to Gym`, `200 Fitness Way, Boston`.
final SavedPlace fxGym = fxDefaultPlaces()[1];

/// Clinic, phrase `Clinic`, `450 Oak Ave`.
final SavedPlace fxOakClinic = fxDefaultPlaces()[2];

/// Category other, `115 Tremont St, Boston`.
final SavedPlace fxPharmacy = fxDefaultPlaces()[3];

/// A private place with sensible defaults. [minutesAgo] sets `createdAt` and
/// `updatedAt` (older places have a larger value).
SavedPlace fxSaved(
  String id, {
  String? name,
  String address = '1 Test St',
  bool isPinned = false,
  int? pinOrder,
  String? icon,
  String? phrase,
  PlaceCategory category = PlaceCategory.other,
  int minutesAgo = 60,
  double? lat,
  double? lng,
  String? googlePlaceId,
}) {
  final at = fxPlacesNow.subtract(Duration(minutes: minutesAgo));
  return SavedPlace(
    id: id,
    name: name ?? 'Place $id',
    address: address,
    lat: lat,
    lng: lng,
    googlePlaceId: googlePlaceId,
    category: category,
    pinOrder: pinOrder ?? (isPinned ? 1 : null),
    icon: icon,
    siriPhrase: phrase,
    createdAt: at,
    updatedAt: at,
  );
}

/// Names differing only by case, across pinned and unpinned (P-R2).
List<SavedPlace> fxCaseSortPlaces() => [
  fxSaved('p-b', name: 'bravo', address: '2 B St', isPinned: true),
  fxSaved('p-a', name: 'Alpha', address: '1 A St', isPinned: true),
  fxSaved('p-c', name: 'Charlie', address: '3 C St', isPinned: true),
  fxSaved('m-z', name: 'zulu', address: '26 Z St'),
  fxSaved('m-y', name: 'Yankee', address: '25 Y St'),
];

/// Two places whose names differ only by case; the older one must come first
/// whatever the input order (P-R2 tiebreak).
List<SavedPlace> fxSameNamePlaces() => [
  fxSaved('same-new', name: 'gym', address: '2 New St', minutesAgo: 5),
  fxSaved('same-old', name: 'Gym', address: '1 Old St', minutesAgo: 50),
];

/// A legacy row with a blank address (P-R16, P-R20, Q17).
SavedPlace fxBlankAddress() =>
    fxSaved('place-blank', name: 'Mystery', address: '');

/// Adds a group named [name] to [repo] with the caller's [role], plus
/// [places] (`id`, `name`, `address`). Returns the group.
///
/// `FakeGroupsRepository` creates owner groups with `createGroup` and
/// editor/viewer groups with `joinGroup`, so the name is set afterwards.
Future<SharedGroup> fxAddGroup(
  FakeGroupsRepository repo,
  String name, {
  GroupRole role = GroupRole.owner,
  List<({String id, String name, String address})> places = const [],
}) async {
  final Result<SharedGroup, Object> created = switch (role) {
    GroupRole.owner => await repo.createGroup(name: name),
    GroupRole.editor => await repo.joinGroup(code: 'ED1TOR'),
    GroupRole.viewer => await repo.joinGroup(code: 'V1EWER', asViewer: true),
  };
  var group = (created as Ok<SharedGroup, Object>).value;
  if (group.name != name) {
    final renamed = await repo.updateGroup(group.id, name: name);
    group = renamed.valueOrNull!.copyWith(role: role);
  }
  for (final place in places) {
    await repo.createPlace(
      group.id,
      id: place.id,
      name: place.name,
      address: place.address,
    );
  }
  return group;
}

/// Provider overrides that put the Places fakes behind the providers: the
/// four legacy places by default (so Events/Home/Assisted Care tests that
/// relied on them keep their data), a deterministic address search, and an
/// empty Groups repository.
List<Override> fxPlacesOverrides({
  PlacesRepository? places,
  AddressSearch? search,
  GroupsRepository? groups,
  DestinationAnnouncer? announcer,
  AddressGeocoder? geocoder,
}) => [
  // The announcer and geocoder plugins never run in tests (M12).
  ...fxAnnounceOverrides(announcer: announcer, geocoder: geocoder),
  placesRepositoryProvider.overrideWithValue(
    places ?? FakePlacesRepository(seed: fxDefaultPlaces()),
  ),
  addressSearchProvider.overrideWithValue(search ?? FakeAddressSearch()),
  groupsRepositoryProvider.overrideWithValue(
    groups ?? FakeGroupsRepository.empty(),
  ),
];

/// The ids of [entries] in order.
List<String> fxIds(Iterable<PlaceEntry> entries) => [
  for (final e in entries) e.id,
];

/// The names of [entries] in order.
List<String> fxNames(Iterable<PlaceEntry> entries) => [
  for (final e in entries) e.name,
];
