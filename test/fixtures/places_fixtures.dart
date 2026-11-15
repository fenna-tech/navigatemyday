// Sample data for the Places rule tests (docs/design/places/spec.md section 6).
//
// Scaffolding only. After M6 these move behind FakePlacesRepository /
// FakeAddressSearch in lib/data/fakes/; until then they pin the legacy
// PlacesController.
import 'package:navigatemyday/features/places/models/place.dart';

/// The four places the legacy controller seeds in every build (`pl:97-132`).
const SavedPlace fxHome = SavedPlace(
  id: 'place-home',
  name: 'Home',
  address: '742 Evergreen Ter',
  isPinned: true,
  category: PlaceCategory.home,
);

const SavedPlace fxGym = SavedPlace(
  id: 'place-gym',
  name: 'Gym',
  address: '200 Fitness Way, Boston',
  siriPhrase: 'Take me to Gym',
  category: PlaceCategory.fitness,
);

const SavedPlace fxOakClinic = SavedPlace(
  id: 'place-clinic',
  name: 'Oak Clinic',
  address: '450 Oak Ave',
  siriPhrase: 'Clinic',
  groupName: 'Family group',
  category: PlaceCategory.clinic,
);

const SavedPlace fxPharmacy = SavedPlace(
  id: 'place-pharmacy',
  name: 'Downtown Pharmacy',
  address: '115 Tremont St, Boston',
);

/// Same content as the controller's default seed, as an explicit list.
List<SavedPlace> fxDefaultPlaces() => [fxHome, fxGym, fxOakClinic, fxPharmacy];

/// A controller with exactly [places] (no seed).
PlacesController fxController(List<SavedPlace> places) =>
    PlacesController(initialPlaces: places);

/// Names differing only by case, across pinned / unpinned (P-R2).
List<SavedPlace> fxCaseSortPlaces() => const [
  SavedPlace(id: 'p-b', name: 'bravo', address: '2 B St', isPinned: true),
  SavedPlace(id: 'p-a', name: 'Alpha', address: '1 A St', isPinned: true),
  SavedPlace(id: 'p-c', name: 'Charlie', address: '3 C St', isPinned: true),
  SavedPlace(id: 'm-z', name: 'zulu', address: '26 Z St'),
  SavedPlace(id: 'm-y', name: 'Yankee', address: '25 Y St'),
];

/// Shared places in two groups whose names sort case-insensitively
/// (`beta team` before `Zeta team`, but `Zeta` < `beta` in code-unit order).
List<SavedPlace> fxSharedGroupsPlaces() => const [
  SavedPlace(
    id: 's-1',
    name: 'Clinic Z',
    address: '9 Z Rd',
    groupName: 'Zeta team',
  ),
  SavedPlace(
    id: 's-2',
    name: 'Clinic B',
    address: '8 B Rd',
    groupName: 'beta team',
  ),
  SavedPlace(
    id: 's-3',
    name: 'Alpha Pharmacy',
    address: '7 A Rd',
    groupName: 'beta team',
  ),
];

/// Legacy row with a blank address (P-R16, P-R20).
const SavedPlace fxBlankAddress = SavedPlace(
  id: 'place-blank',
  name: 'Mystery',
  address: '',
);
