// Unit tests for the pure selections behind the Assisted Care providers.
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/features/assisted_care/providers/assisted_care_places_provider.dart';
import 'package:navigatemyday/features/home/next_up_selection.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/places_fixtures.dart';

NextUpKey _key(
  String id,
  DateTime start,
  DateTime end, {
  String title = 'T',
  String? address = '1 A St',
}) => (id: id, title: title, address: address, startsAt: start, endsAt: end);

List<String> _select(List<NextUpKey> keys, {DateTime? now}) => [
  for (final k in selectNextUp<NextUpKey>(
    keys,
    now: now ?? eventsFixtureNow,
    key: (k) => k,
  ))
    k.id,
];

void main() {
  group('selectNextUp (H-R3..H-R9, AC-R35)', () {
    test('keeps remaining events of today with an address, sorted', () {
      expect(
        _select([
          _key('late', fixtureDay(0, 18), fixtureDay(0, 19)),
          _key('done', fixtureDay(0, 6), fixtureDay(0, 7)),
          _key('blank', fixtureDay(0, 10), fixtureDay(0, 11), address: ' '),
          _key('none', fixtureDay(0, 10), fixtureDay(0, 11), address: null),
          _key('tomorrow', fixtureDay(1, 0), fixtureDay(1, 1)),
          _key('multi', fixtureDay(-1, 9), fixtureDay(2, 9)),
          _key('now', fixtureDay(0, 8), fixtureDay(0, 9, 1)),
          _key('b', fixtureDay(0, 12), fixtureDay(0, 13), title: 'Beta'),
          _key('a', fixtureDay(0, 12), fixtureDay(0, 13), title: 'alpha'),
        ]),
        ['now', 'a', 'b', 'late'],
      );
    });

    test('an event ending exactly now is over', () {
      expect(_select([_key('x', fixtureDay(0, 8), fixtureDay(0, 9))]), isEmpty);
    });
  });

  group('selectAssistedCarePlaces (AC-R17..AC-R20)', () {
    PlaceEntry entry(String id, String name, {String address = '1 A St'}) =>
        PlaceEntry.private(fxSaved(id, name: name, address: address));

    test('no group: private saved places, at most four', () {
      final result = selectAssistedCarePlaces([
        for (final n in ['e', 'd', 'c', 'b', 'a']) entry(n, n),
      ]);
      expect([for (final e in result.entries) e.name], ['a', 'b', 'c', 'd']);
      expect(result.isGroupSource, isFalse);
    });

    PlaceEntry pinned(String id, String name, int pinOrder) =>
        PlaceEntry.private(fxSaved(id, name: name, pinOrder: pinOrder));

    PlaceEntry shared(
      String id,
      String name, {
      String groupId = 'g1',
      int? pinOrder,
    }) => PlaceEntry.shared(
      place: GroupPlace(
        id: id,
        groupId: groupId,
        name: name,
        address: '9 Shared Rd',
      ),
      groupName: 'Family',
      role: GroupRole.editor,
      pinOrder: pinOrder,
    );

    test('V-PL-4: pinned private places come in pinOrder, not A-Z', () {
      final result = selectAssistedCarePlaces([
        pinned('p1', 'Zulu', 1),
        entry('m', 'Mike'),
        pinned('p2', 'Alpha', 3),
        pinned('p3', 'Bravo', 2),
      ]);
      expect(
        [for (final e in result.entries) e.name],
        ['Zulu', 'Bravo', 'Alpha'],
      );
      expect(result.isGroupSource, isFalse);
    });

    test('V-PL-4: shared pins never count: private pins only', () {
      final result = selectAssistedCarePlaces([
        shared('s1', 'Shared pin', pinOrder: 1),
        pinned('p1', 'Mine', 2),
        entry('m', 'Plain'),
      ]);
      expect([for (final e in result.entries) e.name], ['Mine']);
    });

    test('V-PL-4: with only a shared pin and no private pin the private saved places show (A-Z), never the shared place', () {
      final result = selectAssistedCarePlaces([
        shared('s1', 'Shared pin', pinOrder: 1),
        entry('b', 'b'),
        entry('a', 'a'),
      ]);
      expect([for (final e in result.entries) e.name], ['a', 'b']);
    });

    test('V-PL-4: a pinned place keeps its pinOrder rank within the four', () {
      final result = selectAssistedCarePlaces([
        for (var i = 0; i < 6; i++) pinned('p$i', 'n${5 - i}', i + 1),
      ]);
      expect(
        [for (final e in result.entries) e.name],
        ['n5', 'n4', 'n3', 'n2'],
      );
    });

    test('with a group, its shared places are used and a pinned one is not special', () {
      final result = selectAssistedCarePlaces(
        [
          pinned('p1', 'Private pin', 1),
          shared('s2', 'Zed'),
          shared('s1', 'Alpha', pinOrder: 5),
        ],
        group: (id: 'g1', name: 'Family'),
      );
      expect([for (final e in result.entries) e.name], ['Alpha', 'Zed']);
      expect(result.groupName, 'Family');
    });

    test('blank addresses are dropped', () {
      final result = selectAssistedCarePlaces([
        entry('a', 'a', address: ' '),
        entry('b', 'b'),
      ]);
      expect([for (final e in result.entries) e.name], ['b']);
    });
  });
}
