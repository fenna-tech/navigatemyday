// Saved places and pins keep delivering while their subscription is paused
// (Riverpod 2 behavior, see _UnpausableStream in places_providers.dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';

import '../../../fixtures/places_fixtures.dart';
import '../support/places_test_support.dart';

void main() {
  test(
    'T3: savedPlacesProvider keeps delivering while its subscription is paused',
    () async {
      final h = PlacesHarness(places: [fxSaved('p-a', name: 'Alpha')]);
      final container = h.container;

      final sub = container.listen(savedPlacesProvider, (_, _) {});
      await pumpEventQueue();
      expect(
        container.read(savedPlacesProvider).requireValue.map((p) => p.name),
        ['Alpha'],
      );

      sub.pause();
      final created = await h.repo.create(name: 'Bravo', address: '2 B St');
      expect(created.isOk, isTrue);
      await pumpEventQueue();

      expect(
        container.read(savedPlacesProvider).requireValue.map((p) => p.name),
        containsAll(['Alpha', 'Bravo']),
        reason: 'the change reaches the provider while paused',
      );

      sub.resume();
      await pumpEventQueue();
      expect(
        container.read(savedPlacesProvider).requireValue.map((p) => p.name),
        containsAll(['Alpha', 'Bravo']),
      );
    },
  );

  test('T4: placePinsProvider keeps delivering while its subscription is '
      'paused', () async {
    final h = PlacesHarness(places: [fxSaved('p-a', name: 'Alpha')]);
    final container = h.container;

    final sub = container.listen(placePinsProvider, (_, _) {});
    await pumpEventQueue();
    expect(container.read(placePinsProvider).requireValue, isEmpty);

    sub.pause();
    final pinned = await h.repo.pins.pin('p-a');
    expect(pinned.isOk, isTrue);
    await pumpEventQueue();

    expect(container.read(placePinsProvider).requireValue, {
      'p-a': 1,
    }, reason: 'the pin reaches the provider while paused');

    sub.resume();
    await pumpEventQueue();
    expect(container.read(placePinsProvider).requireValue, {'p-a': 1});
  });
}
