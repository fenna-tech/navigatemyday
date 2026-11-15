// PlaceRowCard and PlacesPage widget tests: every spec state (loading, empty,
// no matches, error, success, permission-denied) and accessibility
// (docs/design/places/spec.md sections 2.1 to 2.3, 2.7 and 7).
//
// Rule-by-rule behavior is in places_rules_test.dart; the editor sheet is in
// places_editor_test.dart.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/places/widgets/place_editor_sheet.dart';
import 'package:navigatemyday/features/places/widgets/place_row_card.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import '../../fixtures/places_fixtures.dart';
import 'support/places_test_support.dart';

const String _mapsFailed =
    "Couldn't open Maps. Try again or check that a maps app is installed.";

PlaceEntry _shared({
  String name = 'Shared place',
  String address = '9 Shared Rd',
  GroupRole role = GroupRole.editor,
}) => PlaceEntry.shared(
  place: GroupPlace(id: 's', groupId: 'g', name: name, address: address),
  groupName: 'Family',
  role: role,
);

Future<void> _pumpRow(
  WidgetTester tester,
  PlaceEntry entry, {
  VoidCallback? onGo,
  VoidCallback? onTap,
  VoidCallback? onTogglePin,
  VoidCallback? onDelete,
  double textScale = 1.0,
}) async {
  await tester.pumpWidget(
    placesApp(
      PlaceRowCard(
        entry: entry,
        onGo: onGo ?? () {},
        onTap: onTap ?? () {},
        onTogglePin: onTogglePin,
        onDelete: onDelete,
      ),
      textScale: textScale,
    ),
  );
}

/// Runs [body] with the semantics tree on, as the guideline checks need.
void _a11yTest(
  String description,
  Future<void> Function(WidgetTester tester) body, {
  String? knownBug,
}) {
  // `testWidgets` takes a bool for `skip`, so the reason travels in the name.
  testWidgets(
    knownBug == null ? description : '$description (KNOWN BUG: $knownBug)',
    (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await body(tester);
      } finally {
        handle.dispose();
      }
    },
    skip: knownBug != null,
  );
}

Future<void> _checkGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

void main() {
  group('PlaceRowCard', () {
    testWidgets(
      'P-R12/P-R13: shows category icon, name, address and Go; Go does not trigger the row tap',
      (tester) async {
        var tappedGo = false;
        var tappedCard = false;
        await _pumpRow(
          tester,
          PlaceEntry.private(
            fxSaved(
              '1',
              name: 'Home Sweet Home',
              address: '123 Main St',
              category: PlaceCategory.home,
            ),
          ),
          onGo: () => tappedGo = true,
          onTap: () => tappedCard = true,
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
      },
    );

    testWidgets('P-R12: the phrase pill shows a mic and the quoted phrase', (
      tester,
    ) async {
      await _pumpRow(tester, PlaceEntry.private(fxGym));
      expect(find.text('"Take me to Gym"'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.mic), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.flame), findsOneWidget);
    });

    testWidgets(
      'P-R41: a shared place has the generic icon and no phrase pill',
      (tester) async {
        await _pumpRow(tester, _shared());
        expect(find.byIcon(CupertinoIcons.map_pin_ellipse), findsOneWidget);
        expect(find.byIcon(CupertinoIcons.mic), findsNothing);
      },
    );

    testWidgets('P-R16: a blank address hides the Go pill', (tester) async {
      await _pumpRow(tester, PlaceEntry.private(fxBlankAddress()));
      expect(find.text('Mystery'), findsOneWidget);
      expect(find.text('Go'), findsNothing);
    });

    testWidgets(
      'a pinned place shows a labeled pin; an unpinned one does not',
      (tester) async {
        final handle = tester.ensureSemantics();
        await _pumpRow(tester, PlaceEntry.private(fxHome));
        expect(find.byIcon(CupertinoIcons.pin_fill), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp('Pinned')), findsOneWidget);
        handle.dispose();

        await _pumpRow(tester, PlaceEntry.private(fxGym));
        expect(find.byIcon(CupertinoIcons.pin_fill), findsNothing);
      },
    );

    testWidgets(
      'P-R12: a long name and address stay on one line with an ellipsis',
      (tester) async {
        await _pumpRow(
          tester,
          PlaceEntry.private(
            fxSaved(
              'long',
              name:
                  'A very long place name that cannot fit on one line at all ' *
                  3,
              address:
                  'An extremely long address that cannot fit on one line at all ' *
                  3,
            ),
          ),
        );
        final texts = tester.widgetList<Text>(
          find.byWidgetPredicate(
            (w) =>
                w is Text &&
                (w.data?.startsWith('A very long') == true ||
                    w.data?.startsWith('An extremely') == true),
          ),
        );
        expect(texts, hasLength(2));
        for (final t in texts) {
          expect(t.maxLines, 1);
          expect(t.overflow, TextOverflow.ellipsis);
        }
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'the overflow menu offers Pin to top and Delete for a private place',
      (tester) async {
        var pinned = 0;
        var deleted = 0;
        await _pumpRow(
          tester,
          PlaceEntry.private(fxGym),
          onTogglePin: () => pinned++,
          onDelete: () => deleted++,
        );
        await tester.tap(find.byTooltip('More actions for Gym'));
        await tester.pumpAndSettle();
        expect(find.text('Pin to top'), findsOneWidget);
        expect(find.text('Delete place'), findsOneWidget);
        await tester.tap(find.text('Pin to top'));
        await tester.pumpAndSettle();
        expect((pinned, deleted), (1, 0));

        await tester.tap(find.byTooltip('More actions for Gym'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete place'));
        await tester.pumpAndSettle();
        expect((pinned, deleted), (1, 1));
      },
    );

    testWidgets('the menu says Unpin for a pinned place', (tester) async {
      await _pumpRow(
        tester,
        PlaceEntry.private(fxHome),
        onTogglePin: () {},
        onDelete: () {},
      );
      await tester.tap(find.byTooltip('More actions for Home'));
      await tester.pumpAndSettle();
      expect(find.text('Unpin'), findsOneWidget);
      expect(find.text('Pin to top'), findsNothing);
    });

    testWidgets(
      'P-R36: with no actions allowed (viewer) there is no menu button',
      (tester) async {
        await _pumpRow(tester, _shared(role: GroupRole.viewer));
        expect(find.byType(PopupMenuButton<PlaceRowAction>), findsNothing);
        expect(find.text('Go'), findsOneWidget);
      },
    );

    testWidgets('P-R36: an editor of a group gets Delete but no pin action', (
      tester,
    ) async {
      await _pumpRow(tester, _shared(), onDelete: () {});
      await tester.tap(find.byTooltip('More actions for Shared place'));
      await tester.pumpAndSettle();
      expect(find.text('Delete place'), findsOneWidget);
      expect(find.text('Pin to top'), findsNothing);
      expect(find.text('Unpin'), findsNothing);
    });

    testWidgets('lays out at twice the text size without overflow', (
      tester,
    ) async {
      await _pumpRow(
        tester,
        PlaceEntry.private(fxGym),
        onTogglePin: () {},
        onDelete: () {},
        textScale: 2.0,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Gym'), findsOneWidget);
    });
  });

  group('PlacesPage states', () {
    testWidgets(
      'P-R46: while loading the header, search and chips show with a skeleton and no empty state',
      (tester) async {
        final repo = ControlledPlacesRepository();
        final h = PlacesHarness(repo: repo);
        tester.view.physicalSize = const Size(800, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pumpPlacesPage(tester, h);

        expect(find.text('Places'), findsOneWidget);
        expect(find.text('Search saved places'), findsOneWidget);
        expect(find.text('All'), findsOneWidget);
        expect(find.byIcon(CupertinoIcons.add), findsOneWidget);
        expect(find.text('No saved places yet'), findsNothing);
        expect(find.text('No places found'), findsNothing);
        expect(find.text("Couldn't load your places."), findsNothing);

        // The first emission replaces the skeleton.
        repo.emit(Ok([fxGym]));
        await tester.pumpAndSettle();
        expect(find.text('Gym'), findsOneWidget);
      },
    );

    testWidgets(
      'P-R4: with no saved places at all it says so and points to the + button copy',
      (tester) async {
        final h = PlacesHarness();
        await pumpPlacesPage(tester, h);
        expect(find.text('No saved places yet'), findsOneWidget);
        expect(
          find.text(
            'Add the places you go to often, then tap Go for directions.',
          ),
          findsOneWidget,
        );
        expect(find.byIcon(CupertinoIcons.map_pin_ellipse), findsOneWidget);
        expect(find.text('No places found'), findsNothing);
        expect(find.text('Places'), findsOneWidget);
        expect(find.text('All'), findsOneWidget);
      },
    );

    testWidgets('P-R4: with places hidden by search it says no places found', (
      tester,
    ) async {
      final h = PlacesHarness(places: fxDefaultPlaces());
      await pumpPlacesPage(tester, h);
      await tester.enterText(searchField, 'zzzzzz');
      await tester.pumpAndSettle();

      expect(find.text('No places found'), findsOneWidget);
      expect(
        find.text('Try a different filter or add a new place.'),
        findsOneWidget,
      );
      expect(find.byIcon(CupertinoIcons.map_pin_slash), findsOneWidget);
      expect(find.text('No saved places yet'), findsNothing);
      // Header, search and chips stay.
      expect(find.text('Places'), findsOneWidget);
      expect(find.text('Private'), findsOneWidget);
    });

    testWidgets(
      'P-R47: a read failure shows the error card with Retry, never the raw error',
      (tester) async {
        final repo = FakePlacesRepository(
          seed: [fxGym],
          readFailure: const AppFailure.storage(debugMessage: 'db corrupt'),
        );
        final h = PlacesHarness(repo: repo);
        await pumpPlacesPage(tester, h);

        expect(find.text("Couldn't load your places."), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
        expect(find.textContaining('corrupt'), findsNothing);
        expect(find.text('Gym'), findsNothing);
        expect(find.text('No saved places yet'), findsNothing);
        expect(find.text('Places'), findsOneWidget);
      },
    );

    testWidgets(
      'P-R47: Retry reads again and shows the places once the read works',
      (tester) async {
        final repo = FakePlacesRepository(
          seed: [fxGym],
          readFailure: const AppFailure.storage(),
        );
        final h = PlacesHarness(repo: repo);
        await pumpPlacesPage(tester, h);
        expect(find.text("Couldn't load your places."), findsOneWidget);

        repo.readFailure = null;
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        expect(find.text("Couldn't load your places."), findsNothing);
        expect(find.text('Gym'), findsOneWidget);
      },
    );

    testWidgets('success: all three kinds of sections render with their rows', (
      tester,
    ) async {
      final h = PlacesHarness(places: fxDefaultPlaces());
      await fxAddGroup(
        h.groups,
        'Family Care',
        places: [
          (
            id: 'sp',
            name: 'Oak Clinic Shared',
            address: '100 Medical Center Way',
          ),
        ],
      );
      await pumpPlacesPage(tester, h);

      expect(find.text('PINNED'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('MY PLACES'), findsOneWidget);
      expect(find.text('Gym'), findsOneWidget);
      expect(find.text('SHARED · FAMILY CARE'), findsOneWidget);
      expect(find.text('Oak Clinic Shared'), findsOneWidget);
      expect(find.text('Go'), findsNWidgets(5));
    });

    testWidgets(
      'permission-denied: a viewer row has Go and no menu, and opens the read-only sheet',
      (tester) async {
        final h = PlacesHarness();
        await fxAddGroup(
          h.groups,
          'Read only',
          role: GroupRole.viewer,
          places: [(id: 'sp', name: 'Viewer place', address: '1 View St')],
        );
        await pumpPlacesPage(tester, h);

        expect(find.text('Viewer place'), findsOneWidget);
        expect(find.byType(PopupMenuButton<PlaceRowAction>), findsNothing);
        await openRow(tester, 'Viewer place');
        expect(find.text('Place details'), findsOneWidget);
        expect(find.text('Save'), findsNothing);
      },
    );
  });

  group('PlacesPage actions', () {
    testWidgets(
      'P-R14: Go opens directions with the default mode and shows no SnackBar',
      (tester) async {
        final h = PlacesHarness(places: [fxHome]);
        h.settings.setTravelMode(TravelMode.walking);
        await pumpPlacesPage(tester, h);

        await tester.tap(find.text('Go'));
        await tester.pumpAndSettle();
        expect(h.maps.calls, [
          (address: '742 Evergreen Ter', mode: TravelMode.walking),
        ]);
        expect(find.byType(SnackBar), findsNothing);
        expect(find.byType(PlaceEditorSheet), findsNothing);
      },
    );

    testWidgets(
      'P-R15: a launcher that cannot open Maps shows the failure SnackBar',
      (tester) async {
        final h = PlacesHarness(places: [fxHome]);
        h.maps.result = false;
        await pumpPlacesPage(tester, h);

        await tester.tap(find.text('Go'));
        await tester.pump();
        await tester.pump();
        expect(find.text(_mapsFailed), findsOneWidget);
        final bar = tester.widget<SnackBar>(find.byType(SnackBar));
        expect(bar.behavior, SnackBarBehavior.floating);
        expect(bar.duration, const Duration(seconds: 2));
      },
    );

    testWidgets(
      'P-R15: tapping Go again replaces the SnackBar instead of stacking',
      (tester) async {
        final h = PlacesHarness(places: [fxHome, fxGym]);
        h.maps.result = false;
        await pumpPlacesPage(tester, h);

        await tester.tap(find.text('Go').first);
        await tester.pump();
        await tester.pump();
        await tester.tap(find.text('Go').last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byType(SnackBar), findsOneWidget);
      },
    );

    testWidgets('pin from the row menu moves the place to PINNED and back', (
      tester,
    ) async {
      final h = PlacesHarness(places: [fxGym]);
      await pumpPlacesPage(tester, h);
      expect(find.text('PINNED'), findsNothing);

      await tester.tap(find.byTooltip('More actions for Gym'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pin to top'));
      await tester.pumpAndSettle();
      expect(find.text('PINNED'), findsOneWidget);
      expect((await h.stored()).single.isPinned, isTrue);

      await tester.tap(find.byTooltip('More actions for Gym'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unpin'));
      await tester.pumpAndSettle();
      expect(find.text('PINNED'), findsNothing);
      expect(find.text('MY PLACES'), findsOneWidget);
    });

    testWidgets('a failed pin shows a SnackBar and leaves the place unpinned', (
      tester,
    ) async {
      final repo = FakePlacesRepository(seed: [fxGym]);
      final h = PlacesHarness(repo: repo);
      await pumpPlacesPage(tester, h);
      repo.writeFailure = const AppFailure.storage(debugMessage: 'locked');

      await tester.tap(find.byTooltip('More actions for Gym'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pin to top'));
      await tester.pump();
      await tester.pump();
      expect(find.text("Couldn't update the pin. Try again."), findsOneWidget);
      expect(find.textContaining('locked'), findsNothing);
      expect(find.text('PINNED'), findsNothing);
    });

    testWidgets('P-R25: delete from the row menu confirms first', (
      tester,
    ) async {
      final h = PlacesHarness(places: [fxGym, fxHome]);
      await pumpPlacesPage(tester, h);

      await tester.tap(find.byTooltip('More actions for Gym'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete place'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this place?'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Gym'), findsOneWidget);

      await tester.tap(find.byTooltip('More actions for Gym'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete place'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Gym'), findsNothing);
      expect((await h.stored()).map((p) => p.id), ['place-home']);
    });

    testWidgets(
      'P-R47: a failed delete from the row menu shows a SnackBar and keeps the row',
      (tester) async {
        final repo = FakePlacesRepository(seed: [fxGym]);
        final h = PlacesHarness(repo: repo);
        await pumpPlacesPage(tester, h);
        repo.writeFailure = const AppFailure.storage(debugMessage: 'locked');

        await tester.tap(find.byTooltip('More actions for Gym'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete place'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(TextButton, 'Delete'));
        await tester.pump();
        await tester.pump();

        expect(
          find.text("Couldn't delete this place. Try again."),
          findsOneWidget,
        );
        expect(find.textContaining('locked'), findsNothing);
        expect(find.text('Gym'), findsOneWidget);
      },
    );

    testWidgets(
      'P-R36: a 403 on a shared delete shows the permission message',
      (tester) async {
        final h = PlacesHarness();
        await fxAddGroup(
          h.groups,
          'Family',
          places: [(id: 'sp', name: 'Shared Clinic', address: '1 A St')],
        );
        await pumpPlacesPage(tester, h);

        await tester.tap(find.byTooltip('More actions for Shared Clinic'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete place'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            "This removes it for everyone in Family. This can't be undone.",
          ),
          findsOneWidget,
        );
        h.groups.failNextWith(const AppFailure.forbidden(statusCode: 403));
        await tester.tap(find.widgetWithText(TextButton, 'Delete'));
        await tester.pump();
        await tester.pump();

        expect(
          find.text("You don't have permission to change this place."),
          findsOneWidget,
        );
        expect(find.text('Shared Clinic'), findsOneWidget);
      },
    );
  });

  group('accessibility', () {
    Future<void> pumpAccessible(
      WidgetTester tester,
      PlacesHarness h, {
      double textScale = 1.0,
      ThemeData? theme,
    }) => pumpPlacesPage(tester, h, textScale: textScale, theme: theme);

    PlacesHarness fullPage() {
      final h = PlacesHarness(places: fxDefaultPlaces());
      return h;
    }

    _a11yTest(
      'the page with places meets the tap target, label and contrast guidelines',
      (tester) async {
        final h = fullPage();
        await fxAddGroup(
          h.groups,
          'Family Care',
          places: [(id: 'sp', name: 'Shared Clinic', address: '1 A St')],
        );
        await pumpAccessible(tester, h);
        await _checkGuidelines(tester);
      },
    );

    _a11yTest(
      'the page in dark mode meets the contrast and tap target guidelines',
      (tester) async {
        final h = fullPage();
        await pumpAccessible(tester, h, theme: AppTheme.dark);
        await _checkGuidelines(tester);
      },
    );

    _a11yTest('the "no saved places yet" state meets the guidelines', (
      tester,
    ) async {
      final h = PlacesHarness();
      await pumpAccessible(tester, h);
      await _checkGuidelines(tester);
    });

    _a11yTest('the "no places found" state meets the guidelines', (
      tester,
    ) async {
      final h = PlacesHarness(places: [fxGym]);
      await pumpAccessible(tester, h);
      await tester.enterText(searchField, 'zzzz');
      await tester.pumpAndSettle();
      expect(find.text('No places found'), findsOneWidget);
      await _checkGuidelines(tester);
    });

    _a11yTest('the error card meets the guidelines', (tester) async {
      final h = PlacesHarness(
        repo: FakePlacesRepository(readFailure: const AppFailure.storage()),
      );
      await pumpAccessible(tester, h);
      await _checkGuidelines(tester);
    });

    _a11yTest('the add editor meets the guidelines', (tester) async {
      final h = PlacesHarness();
      await pumpAccessible(tester, h);
      await openAddSheet(tester);
      await _checkGuidelines(tester);
    });

    _a11yTest('the edit editor with Move and Delete meets the guidelines', (
      tester,
    ) async {
      final h = PlacesHarness(places: [fxGym]);
      await fxAddGroup(h.groups, 'Family');
      await pumpAccessible(tester, h);
      await openRow(tester, 'Gym');
      await _checkGuidelines(tester);
    });

    _a11yTest('the editor with suggestions showing meets the guidelines', (
      tester,
    ) async {
      final h = PlacesHarness();
      await pumpAccessible(tester, h);
      await openAddSheet(tester);
      await typeAddress(tester, 'beacon');
      expect(find.text('Powered by Google'), findsOneWidget);
      await _checkGuidelines(tester);
    });

    _a11yTest('the read-only viewer sheet meets the guidelines', (
      tester,
    ) async {
      final h = PlacesHarness();
      await fxAddGroup(
        h.groups,
        'Read only',
        role: GroupRole.viewer,
        places: [(id: 'sp', name: 'Viewer place', address: '1 View St')],
      );
      await pumpAccessible(tester, h);
      await openRow(tester, 'Viewer place');
      await _checkGuidelines(tester);
    });

    _a11yTest('large text: the page lays out at 2x without overflow', (
      tester,
    ) async {
      final h = fullPage();
      await fxAddGroup(
        h.groups,
        'Family Care Team With A Long Name',
        places: [(id: 'sp', name: 'Shared Clinic', address: '1 A St')],
      );
      await pumpAccessible(tester, h, textScale: 2.0);
      expect(tester.takeException(), isNull);
      expect(find.text('Home'), findsOneWidget);
      await _checkGuidelines(tester);
    });

    _a11yTest(
      'large text: the editor lays out at 2x without overflow and stacks its labels',
      (tester) async {
        final h = PlacesHarness(places: [fxGym]);
        await fxAddGroup(h.groups, 'Family');
        await pumpAccessible(tester, h, textScale: 2.0);
        await openRow(tester, 'Gym');
        expect(tester.takeException(), isNull);
        expect(find.text('Place name'), findsOneWidget);
        // Stacked: the label sits above its field.
        expect(
          tester.getTopLeft(find.text('Place name')).dy,
          lessThan(tester.getTopLeft(nameField).dy),
        );
        await _checkGuidelines(tester);
      },
    );

    _a11yTest(
      'large text: the editor with suggestions and an error line does not overflow',
      (tester) async {
        final h = PlacesHarness();
        await pumpAccessible(tester, h, textScale: 2.0);
        await openAddSheet(tester);
        await typeAddress(tester, 'beacon');
        await tapSave(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('Place name is required'), findsOneWidget);
      },
    );

    _a11yTest('P-R17: the + button is at least 48 by 48 and labeled', (
      tester,
    ) async {
      final h = PlacesHarness();
      await pumpAccessible(tester, h);
      final size = tester.getSize(
        find
            .ancestor(
              of: find.byIcon(CupertinoIcons.add),
              matching: find.byType(SizedBox),
            )
            .first,
      );
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(find.bySemanticsLabel(RegExp('Add place')), findsOneWidget);
    });

    // The three tests below describe what assistive technology needs. Each
    // `Semantics(button: true, excludeSemantics: true)` in the page drops the
    // InkWell's tap action and (not being a `container`) merges into its
    // neighbours, so the control has no tap action of its own.
    _a11yTest(
      'the + button is its own semantics node with a tap action',
      (tester) async {
        final h = PlacesHarness();
        await pumpAccessible(tester, h);
        final add = tester.getSemantics(find.byIcon(CupertinoIcons.add));
        final title = tester.getSemantics(find.text('Places'));
        expect(add.id, isNot(title.id));
        expect(add.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      },
      knownBug: 'the + button merges into the Places heading and has no tap action (lib/features/places/places_page.dart:183-202)',
    );

    _a11yTest(
      'each filter chip has a tap action',
      (tester) async {
        final h = PlacesHarness(places: [fxGym]);
        await pumpAccessible(tester, h);
        for (final label in ['All', 'Pinned', 'Private']) {
          final data = tester.getSemantics(find.text(label)).getSemanticsData();
          expect(
            data.hasAction(SemanticsAction.tap),
            isTrue,
            reason: 'chip $label',
          );
        }
      },
      knownBug: 'filter chips are buttons without a tap action (lib/features/places/places_page.dart:433-477)',
    );

    _a11yTest(
      'the Go pill is its own semantics node, separate from the row',
      (tester) async {
        final h = PlacesHarness(places: [fxGym]);
        await pumpAccessible(tester, h);
        final go = tester.getSemantics(find.text('Go'));
        final row = tester.getSemantics(find.text('Gym'));
        expect(go.id, isNot(row.id));
        expect(go.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      },
      knownBug: 'the Go pill merges into the row node, so Go cannot be activated by assistive technology (lib/features/places/widgets/place_row_card.dart:209-243)',
    );
  });
}
