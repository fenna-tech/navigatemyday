import 'package:navigatemyday/data/places/models/saved_place.dart';

/// The private sample places for the demo flavor and tests (P-R56, P-R57).
///
/// Seeds three private places; Home is pinned (`pinOrder` 1, which
/// `FakePlacesRepository` registers in its pins). A fourth, "Oak Clinic" at
/// `450 Oak Ave`, is the demo's shared place (`buildSampleGroups`, at
/// `100 Medical Center Way`), so it is left out unless [includeOakClinic]
/// (Events fixtures that still expect `450 Oak Ave`).
///
/// `createdAt` / `updatedAt` are staggered back from [now] so the order is
/// deterministic. Ids are readable (`place-home`, ...).
List<SavedPlace> buildSamplePlaces(
  DateTime now, {
  bool includeOakClinic = false,
}) {
  final base = now.toUtc();
  DateTime at(int minutesAgo) => base.subtract(Duration(minutes: minutesAgo));
  return [
    SavedPlace(
      id: 'place-home',
      name: 'Home',
      address: '742 Evergreen Ter',
      pinOrder: 1,
      icon: 'house',
      category: PlaceCategory.home,
      createdAt: at(40),
      updatedAt: at(40),
    ),
    SavedPlace(
      id: 'place-gym',
      name: 'Gym',
      address: '200 Fitness Way, Boston',
      siriPhrase: 'Take me to Gym',
      icon: 'barbell',
      category: PlaceCategory.fitness,
      createdAt: at(30),
      updatedAt: at(30),
    ),
    if (includeOakClinic)
      SavedPlace(
        id: 'place-clinic',
        name: 'Oak Clinic',
        address: '450 Oak Ave',
        siriPhrase: 'Clinic',
        icon: 'first-aid',
        category: PlaceCategory.clinic,
        createdAt: at(20),
        updatedAt: at(20),
      ),
    SavedPlace(
      id: 'place-pharmacy',
      name: 'Downtown Pharmacy',
      address: '115 Tremont St, Boston',
      createdAt: at(10),
      updatedAt: at(10),
    ),
  ];
}

/// The address pool the demo's autocomplete searches: 12 Boston-area
/// addresses.
const List<String> sampleAddressPool = [
  '742 Evergreen Ter, Boston, MA',
  '200 Fitness Way, Boston, MA',
  '450 Oak Ave, Boston, MA',
  '115 Tremont St, Boston, MA',
  '100 Beacon St, Boston, MA',
  '300 Commonwealth Ave, Boston, MA',
  '500 Boylston St, Boston, MA',
  '250 Washington St, Boston, MA',
  '75 Cambridge St, Boston, MA',
  '120 Charles St, Boston, MA',
  '150 Hanover St, Boston, MA',
  '800 Harvard Ave, Brookline, MA',
];
