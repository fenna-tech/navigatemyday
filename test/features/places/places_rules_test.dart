// Rule tests for the Places feature (docs/design/places/spec.md, section 2).
//
// M6 step 2: these pin the CURRENT behavior of the legacy implementation
// (`lib/features/places/**`, `PlacesController`). Rules whose M6 target
// differs from today (KNOWN BUG or target-only) are written as skipped tests
// (`skip: 'M6 TARGET: P-Rn'` / `'KNOWN BUG: ...'`) so builders un-skip them as
// slices land. Where the target needs types that do not exist yet
// (PlacesRepository, AddressSearch, savedPlacesProvider, ...) the skipped test
// is a placeholder with the expected assertions in comments.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/features/places/models/place.dart';
import 'package:navigatemyday/features/places/places_page.dart';
import 'package:navigatemyday/features/places/widgets/place_editor_sheet.dart';
import 'package:navigatemyday/features/places/widgets/place_row_card.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import '../../fixtures/places_fixtures.dart';

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(body: child),
);

Future<void> _pumpPage(WidgetTester tester, PlacesController controller) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(PlacesPage(controller: controller)));
  await tester.pumpAndSettle();
}

Finder _sheetField(int index) => find
    .descendant(
      of: find.byType(PlaceEditorSheet),
      matching: find.byType(TextField),
    )
    .at(index);

Finder get _nameField => _sheetField(0);
Finder get _addressField => _sheetField(1);
Finder get _phraseField => _sheetField(2);

Future<void> _openRow(WidgetTester tester, String name) async {
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

String _addressText(WidgetTester tester) =>
    tester.widget<TextField>(_addressField).controller!.text;

void main() {
  group('current behavior (legacy)', () {
    // ---------------------------------------------------------------- 2.1
    group('2.1 sections, order, empty state', () {
      testWidgets(
        'P-R1: sections are PINNED, MY PLACES, then SHARED; empty ones are omitted',
        (tester) async {
          await _pumpPage(tester, fxController(fxDefaultPlaces()));

          final pinned = tester.getTopLeft(find.text('PINNED')).dy;
          final mine = tester.getTopLeft(find.text('MY PLACES')).dy;
          final shared = tester
              .getTopLeft(find.text('SHARED · FAMILY GROUP'))
              .dy;
          expect(pinned, lessThan(mine));
          expect(mine, lessThan(shared));
          // A pinned place is never in a shared section.
          expect(find.text('Home'), findsOneWidget);

          // Only private unpinned places: no PINNED and no SHARED header.
          await _pumpPage(tester, fxController([fxGym]));
          expect(find.text('MY PLACES'), findsOneWidget);
          expect(find.text('PINNED'), findsNothing);
          expect(find.textContaining('SHARED'), findsNothing);
        },
      );

      testWidgets(
        'P-R2: places sort by name case-insensitively within a section',
        (tester) async {
          final controller = fxController(fxCaseSortPlaces());
          await _pumpPage(tester, controller);

          expect(controller.pinnedPlaces.map((p) => p.name), [
            'Alpha',
            'bravo',
            'Charlie',
          ]);
          expect(controller.myPlaces.map((p) => p.name), ['Yankee', 'zulu']);
          expect(
            tester.getTopLeft(find.text('Alpha')).dy,
            lessThan(tester.getTopLeft(find.text('bravo')).dy),
          );
        },
      );

      testWidgets(
        'P-R2: shared sections sort by group name case-insensitively',
        (tester) async {
          final controller = fxController(fxSharedGroupsPlaces());
          await _pumpPage(tester, controller);

          expect(controller.groupedPlaces.keys, ['beta team', 'Zeta team']);
          expect(controller.groupedPlaces['beta team']!.map((p) => p.name), [
            'Alpha Pharmacy',
            'Clinic B',
          ]);
          expect(
            tester.getTopLeft(find.text('SHARED · BETA TEAM')).dy,
            lessThan(tester.getTopLeft(find.text('SHARED · ZETA TEAM')).dy),
          );
        },
      );

      testWidgets(
        'P-R3: section headers are uppercase, including the group name',
        (tester) async {
          await _pumpPage(
            tester,
            fxController([
              fxHome,
              fxGym,
              fxOakClinic.copyWith(groupName: 'Family group'),
            ]),
          );
          expect(find.text('PINNED'), findsOneWidget);
          expect(find.text('MY PLACES'), findsOneWidget);
          expect(find.text('SHARED · FAMILY GROUP'), findsOneWidget);
          expect(find.text('Shared · Family group'), findsNothing);
        },
      );

      testWidgets(
        'P-R4: empty state replaces sections but keeps header, search and chips',
        (tester) async {
          await _pumpPage(tester, fxController(const []));

          expect(find.text('No places found'), findsOneWidget);
          expect(
            find.text('Try a different filter or add a new place.'),
            findsOneWidget,
          );
          expect(find.byIcon(CupertinoIcons.map_pin_slash), findsOneWidget);
          expect(find.text('PINNED'), findsNothing);
          expect(find.text('MY PLACES'), findsNothing);
          // Header, search, chips stay.
          expect(find.text('Places'), findsOneWidget);
          expect(find.text('Search saved places'), findsOneWidget);
          expect(find.text('All'), findsOneWidget);
          expect(find.byIcon(CupertinoIcons.add), findsOneWidget);
        },
      );

      testWidgets(
        'P-R4: no matches with places present shows the same empty copy',
        (tester) async {
          final controller = fxController(fxDefaultPlaces());
          await _pumpPage(tester, controller);
          await tester.enterText(find.byType(TextField).first, 'zzzzzz');
          await tester.pumpAndSettle();
          expect(find.text('No places found'), findsOneWidget);
        },
      );

      testWidgets(
        'P-R5: page is one ListView with padding 16 horizontal / 12 vertical',
        (tester) async {
          await _pumpPage(tester, fxController(fxDefaultPlaces()));
          final list = tester.widget<ListView>(find.byType(ListView).first);
          expect(
            list.padding,
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          );
        },
      );

      testWidgets(
        'P-R6: search and filter live in the controller and survive a page rebuild',
        (tester) async {
          final controller = fxController(fxDefaultPlaces());
          await _pumpPage(tester, controller);
          await tester.enterText(find.byType(TextField).first, 'gym');
          await tester.tap(find.text('Private'));
          await tester.pumpAndSettle();

          // Rebuild the page from scratch with the same controller.
          await tester.pumpWidget(_app(const SizedBox()));
          await tester.pumpWidget(_app(PlacesPage(controller: controller)));
          await tester.pumpAndSettle();

          expect(controller.searchQuery, 'gym');
          expect(controller.filter, PlaceFilter.privateOnly);
          expect(
            tester
                .widget<TextField>(find.byType(TextField).first)
                .controller!
                .text,
            'gym',
          );
          expect(find.text('Gym'), findsOneWidget);
          expect(find.text('Home'), findsNothing);
        },
      );
    });

    // ---------------------------------------------------------------- 2.2
    group('2.2 search and filters', () {
      test('P-R7: search is a case-insensitive substring over name, address, phrase and group', () {
        final c = fxController(fxDefaultPlaces());

        List<String> names() => [
          ...c.pinnedPlaces,
          ...c.myPlaces,
          ...c.groupedPlaces.values.expand((l) => l),
        ].map((p) => p.name).toList();

        c.setSearchQuery('EVERGREEN'); // address
        expect(names(), ['Home']);
        c.setSearchQuery('take me'); // phrase
        expect(names(), ['Gym']);
        c.setSearchQuery('family'); // group name
        expect(names(), ['Oak Clinic']);
        c.setSearchQuery('wn Pharm'); // substring, not prefix
        expect(names(), ['Downtown Pharmacy']);
        c.setSearchQuery('  home  '); // trimmed
        expect(names(), ['Home']);
        c.setSearchQuery('');
        expect(names().length, 4);
      });

      test('P-R7: search does not fold diacritics', () {
        final c = fxController(const [
          SavedPlace(id: 'x', name: 'Café', address: '1 Rue'),
        ]);
        c.setSearchQuery('cafe');
        expect(c.myPlaces, isEmpty);
        c.setSearchQuery('café');
        expect(c.myPlaces, hasLength(1));
      });

      testWidgets('P-R7: typing filters on every keystroke without submit', (
        tester,
      ) async {
        await _pumpPage(tester, fxController(fxDefaultPlaces()));
        await tester.enterText(find.byType(TextField).first, 'oak');
        await tester.pump();
        expect(find.text('Oak Clinic'), findsOneWidget);
        expect(find.text('Gym'), findsNothing);
      });

      testWidgets(
        'P-R8: filters All, Pinned, Private, Groups; default is All',
        (tester) async {
          final controller = fxController(fxDefaultPlaces());
          await _pumpPage(tester, controller);
          expect(controller.filter, PlaceFilter.all);
          expect(find.text('Home'), findsOneWidget);
          expect(find.text('Gym'), findsOneWidget);
          expect(find.text('Oak Clinic'), findsOneWidget);

          await tester.tap(find.text('Pinned'));
          await tester.pumpAndSettle();
          expect(find.text('Home'), findsOneWidget);
          expect(find.text('Gym'), findsNothing);
          expect(find.text('Oak Clinic'), findsNothing);

          await tester.tap(find.text('Private'));
          await tester.pumpAndSettle();
          expect(find.text('Home'), findsOneWidget);
          expect(find.text('Gym'), findsOneWidget);
          expect(find.text('Oak Clinic'), findsNothing);

          await tester.tap(find.text('Groups'));
          await tester.pumpAndSettle();
          expect(find.text('Oak Clinic'), findsOneWidget);
          expect(find.text('Home'), findsNothing);

          await tester.tap(find.text('All'));
          await tester.pumpAndSettle();
          expect(find.text('Home'), findsOneWidget);
        },
      );

      testWidgets(
        'P-R8: the chip row scrolls horizontally with bouncing physics',
        (tester) async {
          await _pumpPage(tester, fxController(fxDefaultPlaces()));
          final chips = tester.widget<ListView>(
            find.byWidgetPredicate(
              (w) => w is ListView && w.scrollDirection == Axis.horizontal,
            ),
          );
          expect(chips.physics, isA<BouncingScrollPhysics>());
        },
      );

      test('P-R9: search and filter combine with AND across all sections', () {
        final c = fxController(fxDefaultPlaces());
        c.setFilter(PlaceFilter.groups);
        c.setSearchQuery('gym'); // Gym is private
        expect(c.groupedPlaces, isEmpty);
        expect(c.pinnedPlaces, isEmpty);
        expect(c.myPlaces, isEmpty);
        c.setSearchQuery('oak');
        expect(c.groupedPlaces.values.expand((l) => l), hasLength(1));
        c.setFilter(PlaceFilter.pinned);
        expect(c.groupedPlaces, isEmpty);
      });

      testWidgets(
        'P-R10: clear button shows only with text and empties field and query',
        (tester) async {
          final controller = fxController(fxDefaultPlaces());
          await _pumpPage(tester, controller);
          expect(find.byIcon(CupertinoIcons.clear_circled_solid), findsNothing);

          await tester.enterText(find.byType(TextField).first, 'gym');
          await tester.pumpAndSettle();
          expect(
            find.byIcon(CupertinoIcons.clear_circled_solid),
            findsOneWidget,
          );

          await tester.tap(find.byIcon(CupertinoIcons.clear_circled_solid));
          await tester.pumpAndSettle();
          expect(controller.searchQuery, '');
          expect(
            tester
                .widget<TextField>(find.byType(TextField).first)
                .controller!
                .text,
            '',
          );
          expect(find.byIcon(CupertinoIcons.clear_circled_solid), findsNothing);
        },
      );

      testWidgets(
        'P-R11 (today): the Groups chip is always shown, even with no shared places',
        (tester) async {
          await _pumpPage(tester, fxController([fxGym]));
          expect(find.text('Groups'), findsOneWidget);
        },
      );
    });

    // ---------------------------------------------------------------- 2.3
    group('2.3 row, Go, navigation', () {
      testWidgets(
        'P-R12: row shows category icon, name, address and Go; icons per category',
        (tester) async {
          const icons = {
            PlaceCategory.home: CupertinoIcons.house,
            PlaceCategory.clinic: CupertinoIcons.heart,
            PlaceCategory.fitness: CupertinoIcons.flame,
            PlaceCategory.work: CupertinoIcons.briefcase,
            PlaceCategory.other: CupertinoIcons.map_pin_ellipse,
          };
          for (final entry in icons.entries) {
            await tester.pumpWidget(
              _app(
                PlaceRowCard(
                  place: SavedPlace(
                    id: 'i',
                    name: 'N',
                    address: 'A',
                    category: entry.key,
                  ),
                  onGo: () {},
                  onTap: () {},
                ),
              ),
            );
            expect(
              find.byIcon(entry.value),
              findsOneWidget,
              reason: '${entry.key}',
            );
            expect(find.text('Go'), findsOneWidget);
          }
        },
      );

      testWidgets('P-R12: name and address are single line with ellipsis', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(
            PlaceRowCard(
              place: const SavedPlace(
                id: 'i',
                name:
                    'A very long place name that cannot fit on one line at all',
                address: 'An extremely long address that also cannot fit on one line at all, Boston, MA',
              ),
              onGo: () {},
              onTap: () {},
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
      });

      testWidgets(
        'P-R12: phrase pill (mic + quoted phrase) only for a non-empty phrase',
        (tester) async {
          await tester.pumpWidget(
            _app(PlaceRowCard(place: fxGym, onGo: () {}, onTap: () {})),
          );
          expect(find.text('"Take me to Gym"'), findsOneWidget);
          expect(find.byIcon(CupertinoIcons.mic), findsOneWidget);

          await tester.pumpWidget(
            _app(PlaceRowCard(place: fxHome, onGo: () {}, onTap: () {})),
          );
          expect(find.byIcon(CupertinoIcons.mic), findsNothing);
        },
      );

      testWidgets('P-R13: row tap opens the editor; Go does not', (
        tester,
      ) async {
        await _pumpPage(tester, fxController(fxDefaultPlaces()));

        await tester.tap(find.widgetWithText(CupertinoButton, 'Go').first);
        await tester.pump();
        expect(find.byType(PlaceEditorSheet), findsNothing);

        await _openRow(tester, 'Gym');
        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect(find.text('Edit place'), findsOneWidget);
      });

      testWidgets('P-R14 (today): Go shows a SnackBar stub and opens nothing', (
        tester,
      ) async {
        await _pumpPage(tester, fxController([fxHome]));
        await tester.tap(find.widgetWithText(CupertinoButton, 'Go'));
        await tester.pump();
        expect(find.text('Starting directions to Home...'), findsOneWidget);
        final bar = tester.widget<SnackBar>(find.byType(SnackBar));
        expect(bar.behavior, SnackBarBehavior.floating);
        expect(bar.duration, const Duration(seconds: 2));
      });

      testWidgets(
        'P-R14 (today): tapping Go again replaces the current SnackBar',
        (tester) async {
          await _pumpPage(tester, fxController([fxHome, fxGym]));
          final goButtons = find.widgetWithText(CupertinoButton, 'Go');
          await tester.tap(goButtons.at(0));
          await tester.pump();
          await tester.tap(goButtons.at(1));
          await tester.pump(const Duration(milliseconds: 600));
          expect(find.byType(SnackBar), findsOneWidget);
        },
      );

      testWidgets(
        'P-R17: the header + button opens the editor in Add place mode',
        (tester) async {
          await _pumpPage(tester, fxController(fxDefaultPlaces()));
          await tester.tap(find.byIcon(CupertinoIcons.add));
          await tester.pumpAndSettle();
          expect(find.text('Add place'), findsOneWidget);
          expect(find.text('Delete place'), findsNothing);
          expect(find.text('Move to shared group'), findsNothing);
        },
      );
    });

    // ---------------------------------------------------------------- 2.4
    group('2.4 editor sheet', () {
      testWidgets('P-R18: Cancel discards every edit without confirmation', (
        tester,
      ) async {
        final controller = fxController(fxDefaultPlaces());
        await _pumpPage(tester, controller);
        await _openRow(tester, 'Gym');
        // Prefilled.
        expect(tester.widget<TextField>(_nameField).controller!.text, 'Gym');
        expect(_addressText(tester), '200 Fitness Way, Boston');
        expect(
          tester.widget<TextField>(_phraseField).controller!.text,
          'Take me to Gym',
        );

        await tester.enterText(_nameField, 'Changed');
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        expect(find.byType(PlaceEditorSheet), findsNothing);
        expect(
          controller.allPlaces.firstWhere((p) => p.id == 'place-gym').name,
          'Gym',
        );
      });

      testWidgets(
        'P-R18: the sheet is a modal capped at 88 percent of the screen height',
        (tester) async {
          await _pumpPage(tester, fxController(fxDefaultPlaces()));
          await tester.tap(find.byIcon(CupertinoIcons.add));
          await tester.pumpAndSettle();
          final box = tester.getSize(
            find
                .descendant(
                  of: find.byType(PlaceEditorSheet),
                  matching: find.byType(Container),
                )
                .first,
          );
          expect(box.height, lessThanOrEqualTo(2400 * 0.88 + 0.01));
        },
      );

      testWidgets(
        'P-R19: empty or whitespace name keeps the sheet open with an error that clears on typing',
        (tester) async {
          final controller = fxController(const []);
          await _pumpPage(tester, controller);
          await tester.tap(find.byIcon(CupertinoIcons.add));
          await tester.pumpAndSettle();

          await tester.enterText(_nameField, '   ');
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();
          expect(find.text('Place name is required'), findsOneWidget);
          expect(
            find.byIcon(CupertinoIcons.exclamationmark_circle),
            findsOneWidget,
          );
          expect(find.byType(PlaceEditorSheet), findsOneWidget);
          expect(controller.allPlaces, isEmpty);

          await tester.enterText(_nameField, '  ');
          await tester.pump();
          expect(find.text('Place name is required'), findsOneWidget);

          await tester.enterText(_nameField, 'Office');
          await tester.pump();
          expect(find.text('Place name is required'), findsNothing);
        },
      );

      testWidgets(
        'P-R20 (today, KNOWN BUG): new place with blank address is saved as the literal Custom address',
        (tester) async {
          final controller = fxController(const []);
          await _pumpPage(tester, controller);
          await tester.tap(find.byIcon(CupertinoIcons.add));
          await tester.pumpAndSettle();
          await tester.enterText(_nameField, 'Office');
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();
          expect(controller.allPlaces.single.address, 'Custom address');
        },
      );

      testWidgets(
        'P-R20 (today, KNOWN BUG): editing and blanking the address silently keeps the old one',
        (tester) async {
          final controller = fxController(fxDefaultPlaces());
          await _pumpPage(tester, controller);
          await _openRow(tester, 'Gym');
          await tester.enterText(_addressField, '   ');
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();
          expect(
            controller.allPlaces.firstWhere((p) => p.id == 'place-gym').address,
            '200 Fitness Way, Boston',
          );
        },
      );

      testWidgets(
        'P-R21: phrase is optional, trimmed, and empty saves as null',
        (tester) async {
          final controller = fxController(const []);
          await _pumpPage(tester, controller);
          await tester.tap(find.byIcon(CupertinoIcons.add));
          await tester.pumpAndSettle();
          await tester.enterText(_nameField, 'Office');
          await tester.enterText(_addressField, '1 Main St');
          await tester.enterText(_phraseField, '  Take me to Office  ');
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();
          expect(controller.allPlaces.single.siriPhrase, 'Take me to Office');

          await _openRow(tester, 'Office');
          await tester.enterText(_phraseField, '   ');
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();
          expect(controller.allPlaces.single.siriPhrase, isNull);
        },
      );

      testWidgets(
        'P-R22: category is not editable; new is other, edit keeps the stored one',
        (tester) async {
          final controller = fxController([fxGym]);
          await _pumpPage(tester, controller);
          await _openRow(tester, 'Gym');
          await tester.enterText(_nameField, 'Gym 2');
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();
          expect(controller.allPlaces.single.category, PlaceCategory.fitness);

          await tester.tap(find.byIcon(CupertinoIcons.add));
          await tester.pumpAndSettle();
          await tester.enterText(_nameField, 'New');
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();
          expect(
            controller.allPlaces.firstWhere((p) => p.name == 'New').category,
            PlaceCategory.other,
          );
        },
      );

      testWidgets('P-R23: pin switch (default off) moves a place to PINNED', (
        tester,
      ) async {
        final controller = fxController([fxGym]);
        await _pumpPage(tester, controller);
        expect(find.text('PINNED'), findsNothing);
        await _openRow(tester, 'Gym');
        expect(
          tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).value,
          isFalse,
        );
        await tester.tap(find.byType(CupertinoSwitch));
        await tester.pump();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(find.text('PINNED'), findsOneWidget);
        expect(controller.pinnedPlaces.single.id, 'place-gym');
      });

      testWidgets(
        'P-R23: a shared place cannot be pinned: switch disabled with a note',
        (tester) async {
          await _pumpPage(tester, fxController([fxOakClinic]));
          await _openRow(tester, 'Oak Clinic');
          expect(
            find.text('Shared group places cannot be pinned'),
            findsOneWidget,
          );
          expect(
            tester
                .widget<CupertinoSwitch>(find.byType(CupertinoSwitch))
                .onChanged,
            isNull,
          );
        },
      );

      test(
        'P-R23: the model forces isPinned=false when a place gets a group',
        () {
          final c = fxController([fxHome, fxGym]);
          c.moveToGroup('place-home', 'Care Team');
          expect(
            c.allPlaces.firstWhere((p) => p.id == 'place-home').isPinned,
            isFalse,
          );

          c.addPlace(name: 'X', address: 'a', isPinned: true, groupName: 'G');
          expect(c.allPlaces.last.isPinned, isFalse);

          c.updatePlace(fxGym.copyWith(groupName: 'G', isPinned: true));
          expect(
            c.allPlaces.firstWhere((p) => p.id == 'place-gym').isPinned,
            isFalse,
          );
        },
      );

      testWidgets(
        'P-R24: Save creates a new place (place-<micros> id) and closes the sheet',
        (tester) async {
          final controller = fxController(const []);
          await _pumpPage(tester, controller);
          await tester.tap(find.byIcon(CupertinoIcons.add));
          await tester.pumpAndSettle();
          await tester.enterText(_nameField, '  Office ');
          await tester.enterText(_addressField, ' 1 Main St ');
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();

          expect(find.byType(PlaceEditorSheet), findsNothing);
          final p = controller.allPlaces.single;
          expect(p.name, 'Office');
          expect(p.address, '1 Main St');
          expect(p.isPinned, isFalse);
          expect(p.groupName, isNull);
          expect(
            p.id,
            startsWith('place-'),
          ); // today; target is UUID v4 (P-R48)
          expect(find.text('Office'), findsOneWidget);
        },
      );

      testWidgets(
        'P-R24: Save on an existing place updates it in place (same id) and re-sorts',
        (tester) async {
          final controller = fxController([fxGym, fxPharmacy]);
          await _pumpPage(tester, controller);
          await _openRow(tester, 'Gym');
          await tester.enterText(_nameField, 'Zumba');
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();

          expect(controller.allPlaces, hasLength(2));
          expect(
            controller.allPlaces.any(
              (p) => p.id == 'place-gym' && p.name == 'Zumba',
            ),
            isTrue,
          );
          expect(
            tester.getTopLeft(find.text('Downtown Pharmacy')).dy,
            lessThan(tester.getTopLeft(find.text('Zumba')).dy),
          );
        },
      );

      test('P-R24: updatePlace ignores an id that no longer exists', () {
        final c = fxController([fxGym]);
        c.updatePlace(fxHome);
        expect(c.allPlaces, [fxGym]);
      });

      testWidgets(
        'P-R25: Delete is shown for an existing place and removes it at once, no confirmation',
        (tester) async {
          final controller = fxController([fxGym, fxHome]);
          await _pumpPage(tester, controller);
          await _openRow(tester, 'Gym');
          await tester.tap(find.text('Delete place'));
          await tester.pumpAndSettle();

          expect(find.byType(PlaceEditorSheet), findsNothing);
          expect(find.byType(AlertDialog), findsNothing);
          expect(find.byType(CupertinoAlertDialog), findsNothing);
          expect(controller.allPlaces.map((p) => p.id), ['place-home']);
        },
      );

      testWidgets('P-R26: duplicate names and addresses are allowed', (
        tester,
      ) async {
        final controller = fxController([fxGym]);
        await _pumpPage(tester, controller);
        await tester.tap(find.byIcon(CupertinoIcons.add));
        await tester.pumpAndSettle();
        await tester.enterText(_nameField, 'Gym');
        await tester.enterText(_addressField, '200 Fitness Way, Boston');
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(
          controller.allPlaces.where((p) => p.name == 'Gym'),
          hasLength(2),
        );
      });
    });

    // ---------------------------------------------------------------- 2.5
    group('2.5 address autocomplete (legacy suggestAddresses)', () {
      test('P-R27: suggestions need at least 2 trimmed characters and are capped at 4', () {
        final c = fxController(fxDefaultPlaces());
        expect(c.suggestAddresses(''), isEmpty);
        expect(c.suggestAddresses(' b '), isEmpty);
        expect(c.suggestAddresses('b'), isEmpty);
        expect(c.suggestAddresses('bo'), isNotEmpty);
        expect(c.suggestAddresses(', boston, ma'), hasLength(4));
      });

      test('P-R27: saved addresses come first and results are de-duplicated case-insensitively', () {
        final c = fxController(const [
          SavedPlace(id: 'a', name: 'A', address: '100 BEACON ST, BOSTON, MA'),
        ]);
        final r = c.suggestAddresses('beacon');
        expect(r, ['100 BEACON ST, BOSTON, MA']);
      });

      testWidgets(
        'P-R28: suggestions show on focus and change and hide 150 ms after blur',
        (tester) async {
          await _pumpPage(tester, fxController(fxDefaultPlaces()));
          await tester.tap(find.byIcon(CupertinoIcons.add));
          await tester.pumpAndSettle();

          await tester.tap(_addressField);
          await tester.enterText(_addressField, 'beacon');
          await tester.pump();
          expect(find.text('100 Beacon St, Boston, MA'), findsOneWidget);

          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('100 Beacon St, Boston, MA'), findsOneWidget);
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('100 Beacon St, Boston, MA'), findsNothing);
        },
      );

      testWidgets('P-R28: fewer than 2 characters shows no suggestions', (
        tester,
      ) async {
        await _pumpPage(tester, fxController(fxDefaultPlaces()));
        await tester.tap(find.byIcon(CupertinoIcons.add));
        await tester.pumpAndSettle();
        await tester.tap(_addressField);
        await tester.enterText(_addressField, 'b');
        await tester.pump();
        expect(find.byIcon(CupertinoIcons.location_solid), findsNothing);
      });

      testWidgets(
        'P-R29: choosing a suggestion fills the field, hides the list and unfocuses',
        (tester) async {
          await _pumpPage(tester, fxController(fxDefaultPlaces()));
          await tester.tap(find.byIcon(CupertinoIcons.add));
          await tester.pumpAndSettle();
          await tester.tap(_addressField);
          await tester.enterText(_addressField, 'beacon');
          await tester.pump();

          await tester.tap(find.text('100 Beacon St, Boston, MA'));
          await tester.pumpAndSettle();

          expect(_addressText(tester), '100 Beacon St, Boston, MA');
          expect(find.byIcon(CupertinoIcons.location_solid), findsNothing);
          expect(
            tester.widget<TextField>(_addressField).focusNode!.hasFocus,
            isFalse,
          );
        },
      );
    });

    // ---------------------------------------------------------------- 2.6
    group('2.6 shared groups (legacy string groups)', () {
      test('P-R42 (today): groups are two hard-coded strings', () {
        expect(PlacesController().availableGroups, [
          'Family group',
          'Care Team',
        ]);
      });

      test('P-R38 (today): move to group only relabels the local row and unpins it', () {
        final c = fxController([fxHome]);
        c.moveToGroup('place-home', 'Care Team');
        final p = c.allPlaces.single;
        expect(p.id, 'place-home');
        expect(p.groupName, 'Care Team');
        expect(p.isShared, isTrue);
        expect(p.isPinned, isFalse);
      });

      testWidgets(
        'P-R38: Move to shared group shows for an existing private place only and lists the groups',
        (tester) async {
          await _pumpPage(tester, fxController(fxDefaultPlaces()));
          await _openRow(tester, 'Gym');
          expect(find.text('Move to shared group'), findsOneWidget);
          await tester.tap(find.text('Move to shared group'));
          await tester.pumpAndSettle();
          expect(find.text('Family group'), findsOneWidget);
          expect(find.text('Care Team'), findsOneWidget);
          expect(find.byIcon(CupertinoIcons.chevron_right), findsNWidgets(2));
          await tester.tap(find.text('Cancel').last);
          await tester.pumpAndSettle();
          expect(find.byType(PlaceEditorSheet), findsOneWidget);

          await tester.tap(find.text('Cancel').first);
          await tester.pumpAndSettle();
          await _openRow(tester, 'Oak Clinic');
          expect(find.text('Move to shared group'), findsNothing);
        },
      );

      testWidgets(
        'P-R38: choosing a group closes both sheets and shows the place under the group',
        (tester) async {
          final controller = fxController([fxGym]);
          await _pumpPage(tester, controller);
          await _openRow(tester, 'Gym');
          await tester.tap(find.text('Move to shared group'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Care Team'));
          await tester.pumpAndSettle();
          expect(find.byType(PlaceEditorSheet), findsNothing);
          expect(find.text('SHARED · CARE TEAM'), findsOneWidget);
          expect(find.text('MY PLACES'), findsNothing);
        },
      );

      testWidgets(
        'P-R40 (today, KNOWN BUG): unsaved edits are lost when the user moves to a group',
        (tester) async {
          final controller = fxController([fxGym]);
          await _pumpPage(tester, controller);
          await _openRow(tester, 'Gym');
          await tester.enterText(_nameField, 'Gym renamed');
          await tester.tap(find.text('Move to shared group'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Care Team'));
          await tester.pumpAndSettle();
          final p = controller.allPlaces.single;
          expect(p.name, 'Gym');
          expect(p.groupName, 'Care Team');
        },
      );

      test('P-R41 (today): a shared place keeps whatever category and phrase it had', () {
        // Target: shared places always render as `other` with no phrase pill.
        expect(fxOakClinic.category, PlaceCategory.clinic);
        expect(fxOakClinic.siriPhrase, 'Clinic');
        expect(fxOakClinic.isShared, isTrue);
      });
    });

    // ---------------------------------------------------------------- 2.7
    group('2.7 persistence, loading and errors (today: in memory)', () {
      test(
        'P-R48 (today): ids are place-<microseconds>; there are no timestamps',
        () {
          final c = fxController(const []);
          c.addPlace(name: 'A', address: 'a');
          expect(
            RegExp(r'^place-\d+$').hasMatch(c.allPlaces.single.id),
            isTrue,
          );
        },
      );

      test('P-R44 (today): nothing is persisted; a new controller starts from the seed', () {
        final a = PlacesController();
        a.addPlace(name: 'Extra', address: 'x');
        expect(
          PlacesController().allPlaces.any((p) => p.name == 'Extra'),
          isFalse,
        );
      });
    });

    // ---------------------------------------------------------------- 2.10
    group('2.10 profiles and sample data', () {
      test('P-R56 (today): every build seeds Home, Gym, Oak Clinic and Downtown Pharmacy', () {
        final places = PlacesController().allPlaces;
        expect(places.map((p) => p.id), [
          'place-home',
          'place-gym',
          'place-clinic',
          'place-pharmacy',
        ]);
        expect(places, fxDefaultPlaces());
      });
    });

    // ---------------------------------------------------------------- 2.8
    group('2.8 Events coupling', () {
      test('P-R50: controller exposes every place (private and shared) in insertion order', () {
        final c = fxController(fxDefaultPlaces());
        expect(c.places.map((p) => p.address), [
          '742 Evergreen Ter',
          '200 Fitness Way, Boston',
          '450 Oak Ave',
          '115 Tremont St, Boston',
        ]);
      });
    });
  });

  // ==========================================================================
  // Target behavior. Skipped until the M6 slices land; un-skip per rule.
  // ==========================================================================
  group('M6 target (skipped until built)', () {
    test('P-R2: same-name places sort by createdAt then id', () {
      // Needs SavedPlace.createdAt (freezed model, spec 4.2).
      // Two places 'gym' / 'Gym', createdAt t1 < t2 -> order [t1, t2] in
      // every pump, regardless of input order; equal createdAt -> by id.
      // Two groups with the same name are two sections, tiebroken by group id.
    }, skip: 'M6 TARGET: P-R2');

    test(
      'P-R5/P-R46: page shows a skeleton while loading, never the empty state',
      () {
        // Override placesRepositoryProvider with a stream that has not emitted.
        // expect: header, search, chips visible; progress/skeleton visible;
        // find.text('No places found') findsNothing.
      },
      skip: 'M6 TARGET: P-R46',
    );

    test('P-R11: Groups chip hidden when the user has no groups; filter falls back to All', () {
      // groupsNotifierProvider overridden with no groups:
      //   find.text('Groups') findsNothing; no group strings on the page.
      // Select Groups, then the last group disappears -> filter == all.
    }, skip: 'M6 TARGET: P-R11');

    test('P-R14: Go calls MapsLauncher.openDirections(address, default travel mode)', () {
      // FakeMapsLauncher (lib/data/fakes/fake_maps_launcher.dart) returning true;
      // SettingsController.defaultTravelMode = walking.
      // tap Go on Home -> launcher.calls == [(address: '742 Evergreen Ter', mode: walking)];
      // find.text('Starting directions to Home...') findsNothing; no SnackBar.
    }, skip: 'M6 TARGET: P-R14');

    test('P-R15: launcher returns false -> failure SnackBar', () {
      // FakeMapsLauncher returns false; tap Go ->
      // find.text("Couldn't open Maps. Try again or check that a maps app is installed.")
      // findsOneWidget, floating, 2 s; a second tap replaces it.
    }, skip: 'M6 TARGET: P-R15');

    test('P-R16: Go is disabled or hidden for a blank address', () {
      // Row for fxBlankAddress: Go button absent (or onPressed == null);
      // the launcher is never called.
    }, skip: 'M6 TARGET: P-R16');

    testWidgets(
      'P-R19: name is limited to 120 characters on input (M6 TARGET: P-R19)',
      (tester) async {
        final controller = fxController(const []);
        await _pumpPage(tester, controller);
        await tester.tap(find.byIcon(CupertinoIcons.add));
        await tester.pumpAndSettle();
        await tester.enterText(_nameField, 'x' * 150);
        expect(
          tester.widget<TextField>(_nameField).controller!.text.length,
          120,
        );
      },
      skip: true,
    ); // skip: 'M6 TARGET: P-R19'

    testWidgets(
      'P-R20: address is required for a private place (KNOWN BUG: P-R20)',
      (tester) async {
        final controller = fxController(const []);
        await _pumpPage(tester, controller);
        await tester.tap(find.byIcon(CupertinoIcons.add));
        await tester.pumpAndSettle();
        await tester.enterText(_nameField, 'Office');
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(find.text('Address is required'), findsOneWidget);
        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect(controller.allPlaces, isEmpty);
      },
      skip: true, // skip: 'KNOWN BUG: P-R20 blank address saved as Custom address'
    );

    test('P-R25: delete asks for confirmation', () {
      // Recommendation accepted (Q8): tap Delete place -> confirmation dialog;
      // Cancel keeps the place; Confirm deletes and closes the sheet.
      // Re-read spec P-R25 / Q8 for the exact copy before un-skipping.
    }, skip: 'M6 TARGET: P-R25');

    test('P-R27..P-R29: suggestions come from AddressSearch (2 chars min, 4 max, saved first)', () {
      // FakeAddressSearch returning 6 suggestions for 'be':
      //   after 300 ms debounce -> exactly 4 shown; 1 char -> none.
      // Choosing one sets the field to suggestion.fullText, hides the list, unfocuses.
    }, skip: 'M6 TARGET: P-R27, P-R28, P-R29');

    test('P-R30: no GOOGLE_PLACES_API_KEY -> NoAddressSearch, no suggestions, no error', () {
      // AppEnv with empty key -> addressSearchProvider is NoAddressSearch;
      // typing shows no list and no inline error line.
    }, skip: 'M6 TARGET: P-R30');

    test('P-R31: 300 ms debounce, latest request wins, one session token per choice', () {
      // fakeAsync: type 'b','be','bea' within 300 ms -> a single suggest('bea');
      // out-of-order answer ignored; the details call reuses the session token;
      // a new token starts after a choice; sheet dispose cancels in-flight calls.
    }, skip: 'M6 TARGET: P-R31');

    test('P-R32: Details captured in the background; editing the text discards coordinates', () {
      // Choose suggestion -> text set immediately; details later replace text with
      // formattedAddress only if untouched; save -> lat/lng/googlePlaceId set.
      // Edit text after choosing -> save with lat == lng == googlePlaceId == null.
      // details failure -> chosen text kept, no coordinates, nothing blocking.
    }, skip: 'M6 TARGET: P-R32');

    test('P-R33: autocomplete failure shows an inline non-blocking line and never blocks Save', () {
      // FakeAddressSearch failing (offline / 403 / 429 / 5xx):
      // find.text("Couldn't load address suggestions. You can still type an address.")
      // findsOneWidget; Save still works; empty result shows no message.
    }, skip: 'M6 TARGET: P-R33');

    test('P-R34: stored coordinates are kept; Go still sends the address text', () {
      // Save after choosing a suggestion; reopen the place -> lat/lng retained;
      // Go sends address text, not coordinates.
    }, skip: 'M6 TARGET: P-R34');

    test('P-R35: shared sections come from GroupsState places, not from drift', () {
      // groupsNotifierProvider overridden with buildSampleGroups: section
      // 'SHARED · FAMILY CARE' lists 'Oak Clinic'; PlacesRepository holds no shared rows;
      // before the first sync (isSyncing && !hasSyncedOnce) no shared section.
    }, skip: 'M6 TARGET: P-R35');

    test('P-R36: viewer sees a read-only editor; owner/editor can edit and delete; 403 maps to a message', () {
      // role viewer: fields disabled, no Save/Delete/Move, Go works.
      // role editor/owner: enabled. 403 -> "You don't have permission to change this place."
      // and the sheet stays open.
    }, skip: 'M6 TARGET: P-R36');

    test('P-R37: editing a shared place patches name/address only and shows no pin or phrase', () {
      // updatePlace(groupId, placeId, name:, address:) called once; spinner while
      // pending; Err -> sheet stays open with message; Ok -> closes.
      // find.text('Pin to top') findsNothing; phrase field absent.
    }, skip: 'M6 TARGET: P-R37');

    test('P-R38: move uploads via GroupsNotifier.createPlace then deletes the private copy', () {
      // createPlace(groupId, id: place.id, name:, address:) Ok -> repository.delete(id);
      // createPlace Err -> private copy kept, message shown, sheet open;
      // delete Err after upload Ok -> shown once (P-R49).
      // Only groups where role.canEdit are offered; none -> action hidden.
    }, skip: 'M6 TARGET: P-R38');

    test('P-R39: phrase, pin and category are dropped on move; no way back to private', () {
      // After the move the shared row has no phrase/category/pin and the place
      // is gone from the private list; no "make private" action exists.
    }, skip: 'M6 TARGET: P-R39');

    testWidgets(
      'P-R40: move uses the form values the user sees (KNOWN BUG: P-R40)',
      (tester) async {
        // Same steps as the legacy test, expecting the moved place to carry
        // name 'Gym renamed' (the upload payload) instead of 'Gym'.
        // Un-skip once the move goes through the Groups notifier fake.
        expect(true, isTrue);
      },
      skip: true,
    ); // skip: 'KNOWN BUG: P-R40 unsaved edits lost on move'

    test(
      'P-R41: a shared place renders with the other icon and no phrase pill',
      () {
        // PlaceEntry.shared row -> find.byIcon(CupertinoIcons.map_pin_ellipse),
        // find.byIcon(CupertinoIcons.mic) findsNothing.
      },
      skip: 'M6 TARGET: P-R41',
    );

    test('P-R42: no hard-coded group names appear on Places', () {
      // Pump with no groups: find.text('Family group') / 'Care Team' findsNothing;
      // demo sample group comes from buildSampleGroups ("Family Care").
    }, skip: 'M6 TARGET: P-R42');

    test('P-R43: shared sections absent while the first Groups sync runs; no banner on failure', () {
      // GroupsState(isSyncing: true, hasSyncedOnce: false) -> no shared section;
      // syncFailure set -> no banner on Places.
    }, skip: 'M6 TARGET: P-R43');

    test('P-R44: private places persist in drift and survive a restart', () {
      // DriftPlacesRepository on NativeDatabase.memory(): create, close and reopen
      // the same executor -> getAll returns the place.
    }, skip: 'M6 TARGET: P-R44');

    test('P-R45: watchAll emits after every write', () {
      // FakePlacesRepository.watchAll(): create/update/delete each emit a new list.
    }, skip: 'M6 TARGET: P-R45');

    test('P-R47: failed write keeps the sheet open with a SnackBar; failed read shows Retry', () {
      // create -> Err(StorageFailure): sheet open, Save re-enabled,
      // "Couldn't save this place. Try again."; delete -> "Couldn't delete this place. Try again."
      // watchAll Err: "Couldn't load your places." + Retry button; no raw exception text.
    }, skip: 'M6 TARGET: P-R47');

    test(
      'P-R48: ids are UUID v4 and createdAt/updatedAt are UTC from the clock',
      () {
        // repository.create with FixedClock -> id matches the UUID v4 regex,
        // createdAt == updatedAt == clock.now().toUtc(); update bumps updatedAt only.
      },
      skip: 'M6 TARGET: P-R48',
    );

    test('P-R49: a place present as private and shared with the same id shows once, as shared', () {
      // savedPlacesProvider merge de-duplicates by id, preferring PlaceEntry.shared.
    }, skip: 'M6 TARGET: P-R49');

    test('P-R50: Saved places tab lists private and shared places, deterministic order, blank addresses per Q17', () {
      // Overridden savedPlacesProvider with a private and a shared place;
      // Events editor Saved places tab shows both chips; tap sets location to address.
      // (Today's tab behavior is pinned by test/features/events/events_rules_test.dart R41.)
    }, skip: 'M6 TARGET: P-R50');

    test('P-R51: Events, EventDetailSheet and EventEditorSheet take no placesController', () {
      // Compile-level: constructors have no placesController; places come from
      // savedPlacesProvider ([] while loading or on error).
    }, skip: 'M6 TARGET: P-R51');

    test('P-R52: Events Search tab uses AddressSearch with saved addresses first, de-duplicated, capped at 4', () {
      // Saved-address matches listed first, then provider suggestions, max 4.
    }, skip: 'M6 TARGET: P-R52');

    test('P-R53: PlacesController and its mutators are deleted', () {
      // Compile-level: no import of lib/features/places/models/place.dart exposes
      // PlacesController, suggestAddresses, availableGroups, moveToGroup.
    }, skip: 'M6 TARGET: P-R53');

    test('P-R54: Assisted Care quick places read savedPlacesProvider with deterministic order', () {
      // shared-or-pinned, first 4, else first 4 of all; order pinned A-Z, then
      // private A-Z, then shared. Covered with the assisted_care_home_test rewiring.
    }, skip: 'M6 TARGET: P-R54');

    test(
      'P-R55: Assisted Care place card tap remains a SnackBar stub',
      () {
        // Tap a card -> "Starting directions to <name>..." (until M8).
      },
      skip: 'M6 TARGET: P-R55 (unchanged in M6; pinned by assisted_care_home_test)',
    );

    test('P-R56: outside the demo profile the store starts empty', () {
      // Default (non-demo) providers: placesRepositoryProvider -> empty; no sample
      // places; only FakePlacesRepository seeds the samples.
    }, skip: 'M6 TARGET: P-R56');

    test('P-R57: demo profile shows Oak Clinic from buildSampleGroups, Events fixture keeps 450 Oak Ave', () {
      // Demo overrides: shared Oak Clinic in group "Family Care" on Places and Groups.
    }, skip: 'M6 TARGET: P-R57');

    test('P-R58: AppShell no longer creates a PlacesController; PlacesPage takes none', () {
      // Compile-level: PlacesPage() has no controller parameter; app_shell.dart does
      // not import place.dart.
    }, skip: 'M6 TARGET: P-R58');
  });
}
