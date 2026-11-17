// Home's "Add a place" asks the Places tab to open its add editor through
// `placesAddRequestProvider` (V-HOME-5).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/features/places/providers/places_add_request.dart';
import 'package:navigatemyday/features/places/widgets/place_editor_sheet.dart';

import '../../fixtures/places_fixtures.dart';
import 'support/places_test_support.dart';

void main() {
  placesWidgets(
    'PlacesPage opens the add editor when the add request increments',
    (tester) async {
      final h = PlacesHarness(places: fxDefaultPlaces());
      await pumpPlacesPage(tester, h);
      expect(find.byType(PlaceEditorSheet), findsNothing);

      h.container.read(placesAddRequestProvider.notifier).request();
      await tester.pumpAndSettle();

      expect(find.byType(PlaceEditorSheet), findsOneWidget);
      final editor = tester.widget<PlaceEditorSheet>(
        find.byType(PlaceEditorSheet),
      );
      expect(editor.entry, isNull, reason: 'a new place, not an edit');
    },
  );

  placesWidgets('PlacesPage opens the editor again on a second request', (
    tester,
  ) async {
    final h = PlacesHarness(places: fxDefaultPlaces());
    await pumpPlacesPage(tester, h);
    final request = h.container.read(placesAddRequestProvider.notifier);

    request.request();
    await tester.pumpAndSettle();
    expect(find.byType(PlaceEditorSheet), findsOneWidget);
    Navigator.of(tester.element(find.byType(PlaceEditorSheet))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(PlaceEditorSheet), findsNothing);

    request.request();
    await tester.pumpAndSettle();
    expect(find.byType(PlaceEditorSheet), findsOneWidget);
  });

  placesWidgets('PlacesPage does not open the editor on mount', (tester) async {
    final h = PlacesHarness(places: fxDefaultPlaces());
    await pumpPlacesPage(tester, h);

    expect(find.byType(PlaceEditorSheet), findsNothing);
  });

  placesWidgets('PlacesPage opens the editor on mount for a request already '
      'pending, once, and clears it', (tester) async {
    final h = PlacesHarness(places: fxDefaultPlaces());
    h.container.read(placesAddRequestProvider.notifier).request();
    await pumpPlacesPage(tester, h);

    expect(find.byType(PlaceEditorSheet), findsOneWidget);
    expect(h.container.read(placesAddRequestProvider), isFalse);
  });

  placesWidgets('PlacesPage opens one editor when a second request arrives '
      'while the first is open', (tester) async {
    final h = PlacesHarness(places: fxDefaultPlaces());
    await pumpPlacesPage(tester, h);
    final request = h.container.read(placesAddRequestProvider.notifier);

    request.request();
    await tester.pumpAndSettle();
    request.request();
    await tester.pumpAndSettle();

    expect(find.byType(PlaceEditorSheet), findsOneWidget);
  });
}
