import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/places/models/place.dart';
import 'package:navigatemyday/features/places/places_page.dart';
import 'package:navigatemyday/features/places/widgets/place_row_card.dart';

Widget _buildTestable(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: child),
  );
}

void main() {
  group('PlaceRowCard', () {
    testWidgets('renders place name, address, category icon, and Go button', (
      tester,
    ) async {
      bool tappedGo = false;
      bool tappedCard = false;

      const place = SavedPlace(
        id: '1',
        name: 'Home Sweet Home',
        address: '123 Main St',
        category: PlaceCategory.home,
      );

      await tester.pumpWidget(
        _buildTestable(
          PlaceRowCard(
            place: place,
            onGo: () => tappedGo = true,
            onTap: () => tappedCard = true,
          ),
        ),
      );

      expect(find.text('Home Sweet Home'), findsOneWidget);
      expect(find.text('123 Main St'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.house), findsOneWidget);
      expect(find.text('Go'), findsOneWidget);

      await tester.tap(find.text('Go'));
      await tester.pump();
      expect(tappedGo, isTrue);
      expect(tappedCard, isFalse);

      await tester.tap(find.text('Home Sweet Home'));
      await tester.pump();
      expect(tappedCard, isTrue);
    });

    testWidgets('renders Siri phrase badge when siriPhrase is set', (
      tester,
    ) async {
      const place = SavedPlace(
        id: '2',
        name: 'Gym',
        address: '200 Fitness Way',
        siriPhrase: 'Take me to Gym',
        category: PlaceCategory.fitness,
      );

      await tester.pumpWidget(
        _buildTestable(PlaceRowCard(place: place, onGo: () {}, onTap: () {})),
      );

      expect(find.text('"Take me to Gym"'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.mic), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.flame), findsOneWidget);
    });
  });

  group('PlacesPage & PlaceEditorSheet', () {
    testWidgets('renders initial sections: PINNED, MY PLACES, and SHARED', (
      tester,
    ) async {
      final controller = PlacesController();

      await tester.pumpWidget(
        _buildTestable(PlacesPage(controller: controller)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Places'), findsOneWidget);
      expect(find.text('PINNED'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('MY PLACES'), findsOneWidget);
      expect(find.text('Gym'), findsOneWidget);
      expect(find.text('SHARED · FAMILY GROUP'), findsOneWidget);
      expect(find.text('Oak Clinic'), findsOneWidget);
    });

    testWidgets(
      'search query filters places and shows empty state if none found',
      (tester) async {
        final controller = PlacesController();

        await tester.pumpWidget(
          _buildTestable(PlacesPage(controller: controller)),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, 'Oak');
        await tester.pumpAndSettle();

        expect(find.text('Oak Clinic'), findsOneWidget);
        expect(find.text('Home'), findsNothing);

        await tester.enterText(
          find.byType(TextField).first,
          'Nonexistent place',
        );
        await tester.pumpAndSettle();

        expect(find.text('No places found'), findsOneWidget);
        expect(
          find.text('Try a different filter or add a new place.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('tapping Go triggers directions snackbar', (tester) async {
      final controller = PlacesController();

      await tester.pumpWidget(
        _buildTestable(PlacesPage(controller: controller)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(CupertinoButton, 'Go').first);
      await tester.pump();

      expect(find.text('Starting directions to Home...'), findsOneWidget);
    });

    testWidgets('filter chips filter places', (tester) async {
      final controller = PlacesController();

      await tester.pumpWidget(
        _buildTestable(PlacesPage(controller: controller)),
      );
      await tester.pumpAndSettle();

      // Tap Pinned chip
      await tester.tap(find.text('Pinned'));
      await tester.pumpAndSettle();

      expect(find.text('PINNED'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('MY PLACES'), findsNothing);

      // Tap Groups chip
      await tester.tap(find.text('Groups'));
      await tester.pumpAndSettle();

      expect(find.text('SHARED · FAMILY GROUP'), findsOneWidget);
      expect(find.text('Oak Clinic'), findsOneWidget);
      expect(find.text('PINNED'), findsNothing);
    });

    testWidgets('opens Add Place sheet and creates new place', (tester) async {
      final controller = PlacesController();

      await tester.pumpWidget(
        _buildTestable(PlacesPage(controller: controller)),
      );
      await tester.pumpAndSettle();

      // Tap "+" button
      await tester.tap(find.byIcon(CupertinoIcons.add));
      await tester.pumpAndSettle();

      expect(find.text('Add place'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);

      // Tap Save without name -> shows validation error
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Place name is required'), findsOneWidget);

      // Enter name and address
      await tester.enterText(find.byType(TextField).first, 'Office');
      await tester.enterText(
        find.byType(TextField).at(1),
        '100 Beacon St, Boston, MA',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Office'), findsOneWidget);
    });

    testWidgets('opens Edit Place sheet, moves to group, and deletes place', (
      tester,
    ) async {
      final controller = PlacesController();

      await tester.pumpWidget(
        _buildTestable(PlacesPage(controller: controller)),
      );
      await tester.pumpAndSettle();

      // Tap Gym card (unpinned private)
      await tester.tap(find.text('Gym'));
      await tester.pumpAndSettle();

      expect(find.text('Edit place'), findsOneWidget);
      expect(find.text('Move to shared group'), findsOneWidget);
      expect(find.text('Delete place'), findsOneWidget);

      // Test delete
      await tester.tap(find.text('Delete place'));
      await tester.pumpAndSettle();

      expect(find.text('Gym'), findsNothing);
    });
  });
}
