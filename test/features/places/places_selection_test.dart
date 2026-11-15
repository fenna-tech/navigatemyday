import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/features/places/places_selection.dart';

import '../../fixtures/places_fixtures.dart';

PlaceEntry _private(
  String id, {
  String? name,
  String address = '1 Test St',
  bool isPinned = false,
  String? phrase,
  int minutesAgo = 60,
}) => PlaceEntry.private(
  fxSaved(
    id,
    name: name,
    address: address,
    isPinned: isPinned,
    phrase: phrase,
    minutesAgo: minutesAgo,
  ),
);

PlaceEntry _shared(
  String id, {
  required String groupId,
  required String groupName,
  String? name,
  String address = '9 Shared Rd',
  GroupRole role = GroupRole.editor,
}) => PlaceEntry.shared(
  place: GroupPlace(
    id: id,
    groupId: groupId,
    name: name ?? 'Shared $id',
    address: address,
  ),
  groupName: groupName,
  role: role,
);

PlacesSections _build(
  List<PlaceEntry> entries, {
  String query = '',
  PlacesFilter filter = PlacesFilter.all,
}) => buildPlacesSections(entries, query: query, filter: filter);

List<PlaceEntry> _legacy() => [
  for (final p in fxDefaultPlaces()) PlaceEntry.private(p),
  _shared(
    'clinic-shared',
    groupId: 'g-family',
    groupName: 'Family group',
    name: 'Oak Clinic',
    address: '450 Oak Ave',
  ),
];

Iterable<String> _allNames(PlacesSections s) => [
  ...fxNames(s.pinned),
  ...fxNames(s.mine),
  for (final section in s.shared) ...fxNames(section.places),
];

void main() {
  group('buildPlacesSections sections', () {
    test('no entries gives empty sections', () {
      final sections = _build(const []);
      expect(sections.isEmpty, isTrue);
      expect(sections.pinned, isEmpty);
      expect(sections.mine, isEmpty);
      expect(sections.shared, isEmpty);
    });

    test('P-R1: private pinned, private unpinned and shared land in their sections', () {
      final sections = _build(_legacy());
      expect(fxNames(sections.pinned), ['Home']);
      expect(fxNames(sections.mine), [
        'Downtown Pharmacy',
        'Gym',
        'Oak Clinic',
      ]);
      expect(sections.shared, hasLength(1));
      expect(sections.shared.single.groupId, 'g-family');
      expect(sections.shared.single.groupName, 'Family group');
      expect(fxNames(sections.shared.single.places), ['Oak Clinic']);
      expect(sections.isEmpty, isFalse);
    });

    test('P-R1: a section with no matching places is empty, never padded', () {
      final sections = _build([_private('a', name: 'Solo')]);
      expect(sections.pinned, isEmpty);
      expect(sections.shared, isEmpty);
      expect(fxNames(sections.mine), ['Solo']);
    });

    test('P-R1: a shared place is never in PINNED', () {
      final sections = _build([_shared('s', groupId: 'g', groupName: 'G')]);
      expect(sections.pinned, isEmpty);
      expect(sections.mine, isEmpty);
      expect(sections.shared.single.places, hasLength(1));
    });

    test('the input list is not reordered or modified', () {
      final input = [
        _private('b', name: 'Bravo'),
        _private('a', name: 'Alpha'),
      ];
      final before = List<PlaceEntry>.of(input);
      _build(input);
      expect(input, before);
    });
  });

  group('buildPlacesSections order', () {
    test('P-R2: names sort case-insensitively within PINNED and MY PLACES', () {
      final sections = _build([
        for (final p in fxCaseSortPlaces()) PlaceEntry.private(p),
      ]);
      expect(fxNames(sections.pinned), ['Alpha', 'bravo', 'Charlie']);
      expect(fxNames(sections.mine), ['Yankee', 'zulu']);
    });

    test('P-R2: same name (ignoring case) orders by createdAt ascending, whatever the input order', () {
      final places = [
        for (final p in fxSameNamePlaces()) PlaceEntry.private(p),
      ];
      expect(fxIds(_build(places).mine), ['same-old', 'same-new']);
      expect(fxIds(_build(places.reversed.toList()).mine), [
        'same-old',
        'same-new',
      ]);
    });

    test('P-R2: same name and same createdAt orders by id', () {
      final sections = _build([
        _private('z-id', name: 'Twin'),
        _private('a-id', name: 'Twin'),
      ]);
      expect(fxIds(sections.mine), ['a-id', 'z-id']);
    });

    test('P-R2: names sort by plain code unit after lower-casing (accented after z)', () {
      final sections = _build([
        _private('e', name: 'Éclair'),
        _private('z', name: 'Zoo'),
        _private('a', name: 'apple'),
      ]);
      expect(fxNames(sections.mine), ['apple', 'Zoo', 'Éclair']);
    });

    test('P-R2: shared sections sort by group name case-insensitively', () {
      final sections = _build([
        _shared('1', groupId: 'g-z', groupName: 'Zeta team'),
        _shared('2', groupId: 'g-b', groupName: 'beta team'),
      ]);
      expect(
        [for (final s in sections.shared) s.groupName],
        ['beta team', 'Zeta team'],
      );
    });

    test('P-R2: two groups with the same name are two sections ordered by group id', () {
      final sections = _build([
        _shared('1', groupId: 'g-2', groupName: 'Family'),
        _shared('2', groupId: 'g-1', groupName: 'Family'),
      ]);
      expect([for (final s in sections.shared) s.groupId], ['g-1', 'g-2']);
      expect(sections.shared.every((s) => s.places.length == 1), isTrue);
    });

    test('P-R2: places inside a shared section sort by name, then id', () {
      final sections = _build([
        _shared('s-2', groupId: 'g', groupName: 'G', name: 'Clinic B'),
        _shared('s-3', groupId: 'g', groupName: 'G', name: 'alpha pharmacy'),
        _shared('s-1', groupId: 'g', groupName: 'G', name: 'Clinic B'),
      ]);
      expect(fxIds(sections.shared.single.places), ['s-3', 's-1', 's-2']);
    });
  });

  group('buildPlacesSections search', () {
    test('P-R7: matches name, address, phrase and group name (case-insensitive substring)', () {
      final entries = _legacy();
      expect(_allNames(_build(entries, query: 'EVERGREEN')), ['Home']);
      expect(_allNames(_build(entries, query: 'take me')), ['Gym']);
      expect(_allNames(_build(entries, query: 'wn Pharm')), [
        'Downtown Pharmacy',
      ]);
      // Group name matches the shared place only.
      expect(_allNames(_build(entries, query: 'family')), ['Oak Clinic']);
      expect(_build(entries, query: 'family').shared, hasLength(1));
      expect(_build(entries, query: 'family').mine, isEmpty);
    });

    test(
      'P-R7: the query is trimmed; an empty or blank query matches everything',
      () {
        final entries = _legacy();
        expect(_allNames(_build(entries, query: '  home  ')), ['Home']);
        expect(_allNames(_build(entries, query: '')), hasLength(5));
        expect(_allNames(_build(entries, query: '   ')), hasLength(5));
      },
    );

    test('P-R7: search does not fold diacritics', () {
      final entries = [_private('x', name: 'Café', address: '1 Rue')];
      expect(_build(entries, query: 'cafe').isEmpty, isTrue);
      expect(_build(entries, query: 'café').isEmpty, isFalse);
    });

    test(
      'P-R7: a place without phrase or group simply does not match on them',
      () {
        final entries = [_private('x', name: 'Plain', address: '1 A St')];
        expect(_build(entries, query: 'take me').isEmpty, isTrue);
        expect(_build(entries, query: 'group').isEmpty, isTrue);
      },
    );

    test(
      'P-R7: a shared place has no phrase, so it never matches a phrase',
      () {
        final entries = [
          _shared('s', groupId: 'g', groupName: 'G', name: 'Clinic'),
        ];
        expect(_build(entries, query: 'clinic').shared, hasLength(1));
        expect(_build(entries, query: 'phrase').isEmpty, isTrue);
      },
    );
  });

  group('buildPlacesSections filters', () {
    test('P-R8: All shows everything', () {
      expect(_allNames(_build(_legacy())), hasLength(5));
    });

    test('P-R8: Pinned shows pinned private places only, never shared', () {
      final s = _build(_legacy(), filter: PlacesFilter.pinned);
      expect(fxNames(s.pinned), ['Home']);
      expect(s.mine, isEmpty);
      expect(s.shared, isEmpty);
    });

    test('P-R8: Private shows all private places and no shared ones', () {
      final s = _build(_legacy(), filter: PlacesFilter.mine);
      expect(fxNames(s.pinned), ['Home']);
      expect(fxNames(s.mine), hasLength(3));
      expect(s.shared, isEmpty);
    });

    test('P-R8: Groups shows shared places only', () {
      final s = _build(_legacy(), filter: PlacesFilter.groups);
      expect(s.pinned, isEmpty);
      expect(s.mine, isEmpty);
      expect(fxNames(s.shared.single.places), ['Oak Clinic']);
    });

    test('P-R9: search and filter combine with AND across all sections', () {
      final entries = _legacy();
      expect(
        _build(entries, filter: PlacesFilter.groups, query: 'gym').isEmpty,
        isTrue,
      );
      expect(
        _allNames(_build(entries, filter: PlacesFilter.groups, query: 'oak')),
        ['Oak Clinic'],
      );
      expect(
        _build(entries, filter: PlacesFilter.pinned, query: 'oak').isEmpty,
        isTrue,
      );
      // Private filter + "oak" finds only the private Oak Clinic.
      final privateOak = _build(
        entries,
        filter: PlacesFilter.mine,
        query: 'oak',
      );
      expect(privateOak.shared, isEmpty);
      expect(fxNames(privateOak.mine), ['Oak Clinic']);
    });
  });
}
