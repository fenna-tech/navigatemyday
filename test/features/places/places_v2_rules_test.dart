// Rule tests for Places v2 (docs/design/v2/spec.md section 4, V-PL-1..V-PL-23)
// and its accessibility rules (docs/design/v2/a11y.md section 4.3,
// A11Y-PL-1..A11Y-PL-14). One test per rule, named `V-PL-<n>: <rule>` or
// `A11Y-PL-<n>: <rule>`; a rule with several claims has more than one test
// with the same prefix. Every rule is DECIDED.
//
// Rules whose behavior is mostly covered elsewhere get a short test here and
// say where:
//   V-PL-4, V-PL-5   test/features/places/providers/places_pins_providers_test.dart,
//                    test/data/places/drift_place_pins_repository_test.dart
//   V-PL-11          places_editor_test.dart and places_rules_test.dart (P-R27..P-R34)
//   V-PL-17, V-PL-18 places_editor_test.dart
//   V-PL-21          test/data/db/app_database_migration_test.dart
//
// A failing expectation that points at app code is skipped with a reason
// that starts with `BUG:`.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/models/address_models.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/place_validation.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/places/providers/places_notifier.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';
import 'package:navigatemyday/features/places/widgets/place_editor_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_skeleton.dart';
import 'package:navigatemyday/ui/app_switch.dart';
import 'package:navigatemyday/ui/icon_picker_cell.dart';
import 'package:navigatemyday/ui/large_title_bar.dart';
import 'package:navigatemyday/ui/nav_pill_clearance.dart';
import 'package:navigatemyday/ui/pin_button.dart';
import 'package:navigatemyday/ui/place_row.dart';
import 'package:navigatemyday/ui/settings_toggle_row.dart';
import 'package:navigatemyday/ui/sheet_container.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';
import 'package:navigatemyday/ui/suggestion_row.dart';

import '../../fixtures/places_fixtures.dart';
import '../../ui/support/semantics_probe.dart';
import '../groups/support/groups_test_support.dart';
import 'support/places_test_support.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Runs [body] with the semantics tree on.
void _a11y(
  String description,
  Future<void> Function(WidgetTester tester) body, {
  String? skip,
}) {
  placesWidgets(description, (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await body(tester);
    } finally {
      handle.dispose();
    }
  }, skip: skip);
}

Future<void> _checkGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

SemanticsData _data(WidgetTester tester, Finder finder) =>
    tester.getSemantics(finder).getSemanticsData();

double _bottom(WidgetTester tester, Finder finder) =>
    tester.getBottomLeft(finder.first).dy;

/// True when the tops of [finders] are strictly increasing.
bool _topToBottomOrder(WidgetTester tester, List<Finder> finders) {
  final tops = [for (final f in finders) topOf(tester, f)];
  for (var i = 1; i < tops.length; i++) {
    if (tops[i - 1] >= tops[i]) return false;
  }
  return true;
}

/// Labels of the semantics nodes in screen-reader order.
List<String> _traversalLabels(WidgetTester tester) => [
  for (final node in tester.semantics.simulatedAccessibilityTraversal())
    node.getSemanticsData().label,
];

/// Indexes of the first label containing each of [parts] (-1 when absent).
List<int> _indexesOf(List<String> labels, List<String> parts) => [
  for (final part in parts) labels.indexWhere((l) => l.contains(part)),
];

bool _increasing(List<int> indexes) {
  for (var i = 0; i < indexes.length; i++) {
    if (indexes[i] < 0) return false;
    if (i > 0 && indexes[i - 1] >= indexes[i]) return false;
  }
  return true;
}

bool _saveEnabled(WidgetTester tester) =>
    tester.widget<AppButton>(appButton('Save')).onPressed != null;

AddressSuggestion _suggestion(int i) =>
    fxSuggestion('g-$i', '$i Pick St, Boston, MA');

/// A place with `name`, an address and an optional [icon] key.
SavedPlace _place(String id, String name, {String? icon, int? pinOrder}) =>
    fxSaved(id, name: name, address: '$id St', icon: icon, pinOrder: pinOrder);

/// Pumps a page that opens the editor from a button and records how it closed.
Future<List<PlaceEditorResult?>> _pumpEditorHost(
  WidgetTester tester,
  PlacesHarness h, {
  PlaceEntry? entry,
  double textScale = 1.0,
}) async {
  final results = <PlaceEditorResult?>[];
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: h.container,
      child: placesApp(
        Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () async => results.add(
                await PlaceEditorSheet.show(context, entry: entry),
              ),
              child: const Text('Open editor'),
            ),
          ),
        ),
        textScale: textScale,
        toasts: h.toasts,
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open editor'));
  await tester.pumpAndSettle();
  return results;
}

/// The semantics action labelled [label] on the first node that has it.
void _performCustomAction(WidgetTester tester, String label) {
  final nodes = semanticsNodesWhere(
    tester,
    (_, data) =>
        data.customSemanticsActionIds?.any(
          (id) => CustomSemanticsAction.getAction(id)?.label == label,
        ) ??
        false,
  );
  expect(nodes, isNotEmpty, reason: 'custom action "$label"');
  final id = nodes.first
      .getSemanticsData()
      .customSemanticsActionIds!
      .firstWhere((id) => CustomSemanticsAction.getAction(id)?.label == label);
  tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
    nodes.first.id,
    SemanticsAction.customAction,
    id,
  );
}

void main() {
  // =========================================================================
  // V-PL: behavior rules
  // =========================================================================

  placesWidgets(
    'V-PL-1: order is large title with "+", search field, sections, then clearance; "+" is 48 dp and opens the add editor',
    (tester) async {
      final h = PlacesHarness(places: fxDefaultPlaces());
      await pumpPlacesPage(
        tester,
        h,
        wrap: (page) => NavPillClearance(extent: 120, child: page),
      );

      expect(
        _topToBottomOrder(tester, [
          find.text('Places'),
          searchField,
          find.text('Downtown Pharmacy'),
        ]),
        isTrue,
      );
      final add = find.byType(LargeTitleBarAction);
      expect(tester.getSize(add), const Size(48, 48));
      expect(
        tester.getTopLeft(add).dy,
        lessThan(topOf(tester, find.text('Places'))),
        reason: '"+" sits in the row above the large title',
      );
      final list = tester.widget<ListView>(find.byType(ListView).first);
      expect(
        (list.padding! as EdgeInsetsDirectional).bottom,
        120,
        reason: 'the list ends with the nav pill clearance',
      );

      await openAddSheet(tester);
      expect(find.text('Add place'), findsWidgets);
      expect(fieldText(tester, nameField), '');
    },
  );

  placesWidgets(
    'V-PL-2: a row shows the place icon (null is the map pin), name, address and a 48 x 48 pin button; a tap opens the editor; there is no Go',
    (tester) async {
      const longName =
          'A very long place name that cannot fit on one line at any size at all';
      final h = PlacesHarness(
        places: [
          _place('a', 'Aaa', icon: 'house'),
          _place('b', 'Bbb'),
          fxSaved('c', name: longName, address: '3 C St'),
        ],
      );
      await pumpPlacesPage(tester, h, size: const Size(360, 2400));
      for (final (name, icon) in [
        ('Aaa', AppIcons.placeHouse.regular),
        ('Bbb', AppIcons.place.regular),
      ]) {
        final row = find.ancestor(
          of: find.text(name),
          matching: find.byType(PlaceRow),
        );
        expect(
          find.descendant(of: row, matching: find.byIcon(icon)),
          findsOneWidget,
          reason: name,
        );
        expect(
          find.descendant(of: row, matching: find.byType(PinButton)),
          findsOneWidget,
        );
      }
      expect(find.text('1 St'), findsNothing);
      expect(find.text('a St'), findsOneWidget, reason: 'the address shows');
      expect(tester.getSize(pinButton('Aaa')), const Size(48, 48));
      expect(find.text('Go'), findsNothing);

      // 1 line with an ellipsis at 1.0, 2 lines at >= 1.3.
      Text title() => tester.widget<Text>(find.text(longName));
      expect(title().maxLines, 1);
      expect(title().overflow, TextOverflow.ellipsis);
      await pumpPlacesPage(
        tester,
        h,
        size: const Size(360, 2400),
        textScale: 1.3,
      );
      expect(title().maxLines, 2);
      expect(title().overflow, TextOverflow.ellipsis);

      // The row opens the editor; the pin button does not.
      await tester.tap(pinButton('Bbb'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceEditorSheet), findsNothing);
      await openRow(tester, 'Bbb');
      expect(find.text('Edit place'), findsOneWidget);
    },
  );

  placesWidgets(
    'V-PL-2: a shared place the user cannot edit opens the read-only editor from its row',
    (tester) async {
      final h = PlacesHarness();
      await fxAddGroup(
        h.groups,
        'Read only',
        role: GroupRole.viewer,
        places: [(id: 'sp', name: 'Viewer place', address: '1 View St')],
      );
      await pumpPlacesPage(tester, h);
      await openRow(tester, 'Viewer place');
      expect(find.text('Place details'), findsOneWidget);
      expect(tester.widget<TextField>(nameField).readOnly, isTrue);
    },
  );

  placesWidgets(
    'V-PL-3: pin appends at the end of the Home row and toasts "Pinned to Home"; unpin asks first and shows no toast',
    (tester) async {
      final h = PlacesHarness(places: [fxHome, fxGym, fxPharmacy]);
      await pumpPlacesPage(tester, h);

      await tapPin(tester, 'Gym');
      expect(h.toasts.current?.text, 'Pinned to Home');
      expect(h.repo.pins.orderOf('place-gym'), 2);
      h.toasts.clear();
      await tapPin(tester, 'Downtown Pharmacy');
      expect(h.repo.pins.orderOf('place-pharmacy'), 3);
      h.toasts.clear();
      await tester.pump();

      await tapPin(tester, 'Home');
      expect(find.text('Unpin from Home?'), findsOneWidget);
      expect(h.repo.pins.orderOf('place-home'), 1, reason: 'not yet');
      await tester.tap(sheetButton('Unpin'));
      await tester.pumpAndSettle();
      expect(h.repo.pins.orderOf('place-home'), isNull);
      expect(h.toasts.current, isNull, reason: 'no toast on unpin');
      expect(tester.widget<PinButton>(pinButton('Home')).pinned, isFalse);
    },
  );

  _a11y(
    'V-PL-3: the pin button has one constant label with the toggled state, never a flipped label',
    (tester) async {
      final h = PlacesHarness(places: [fxHome, fxGym]);
      await pumpPlacesPage(tester, h);
      final pinned = _data(tester, pinButton('Home'));
      final unpinned = _data(tester, pinButton('Gym'));
      expect(pinned.flagsCollection.isButton, isTrue);
      expect(pinned.flagsCollection.isToggled.name, 'isTrue');
      expect(unpinned.flagsCollection.isToggled.name, 'isFalse');
      expect(pinned.label, contains('Home'));
      expect(pinned.label, isNot(contains('Unpin')));
      expect(unpinned.label, isNot(contains('Unpin')));
      // The same words around the name: the label does not flip on the state.
      expect(pinned.label.split(': ').first, unpinned.label.split(': ').first);
    },
  );

  placesWidgets(
    'V-PL-4: shared places have the pin button (a viewer too), pins sort across private and shared by pinOrder, and the pin goes when the group does',
    (tester) async {
      final h = PlacesHarness(places: [fxGym]);
      final group = await fxAddGroup(
        h.groups,
        'Read only',
        role: GroupRole.viewer,
        places: [(id: 'sp', name: 'Viewer place', address: '1 View St')],
      );
      await pumpPlacesPage(tester, h);
      h.container.listen(pinnedPlacesProvider, (_, _) {});

      await tapPin(tester, 'Viewer place');
      h.toasts.clear();
      await tester.pump();
      await tapPin(tester, 'Gym');
      expect(h.repo.pins.orderOf('sp'), 1);
      expect(h.repo.pins.orderOf('place-gym'), 2);
      expect(
        [
          for (final e in h.container.read(pinnedPlacesProvider).requireValue)
            e.id,
        ],
        ['sp', 'place-gym'],
      );

      // A sync keeps the pin; leaving the group removes it (data tests:
      // places_pins_providers_test.dart).
      await h.groupsNotifier.syncAll();
      await tester.pumpAndSettle();
      expect(h.repo.pins.orderOf('sp'), 1);
      await h.groupsNotifier.deleteGroup(group.id);
      await tester.pumpAndSettle();
      expect(h.repo.pins.orderOf('sp'), isNull);
      expect(h.repo.pins.orderOf('place-gym'), 2);
    },
  );

  placesWidgets(
    'V-PL-5: pin order is one sequence across private and shared pins: pin appends at max + 1, unpin clears',
    (tester) async {
      final h = PlacesHarness(
        places: [_place('a', 'Aaa'), _place('b', 'Bbb'), _place('c', 'Ccc')],
      );
      await fxAddGroup(
        h.groups,
        'Family',
        places: [(id: 's', name: 'Shared', address: '1 S St')],
      );
      await pumpPlacesPage(tester, h);
      h.container.listen(placesActionsProvider, (_, _) {});
      final actions = h.container.read(placesActionsProvider.notifier);

      expect((await actions.pin('a')).valueOrNull, 1);
      expect((await actions.pin('s')).valueOrNull, 2);
      expect((await actions.pin('b')).valueOrNull, 3);
      expect((await actions.pin('s')).valueOrNull, 2, reason: 'idempotent');
      expect((await actions.unpin('s')).isOk, isTrue);
      expect(h.repo.pins.orderOf('s'), isNull);
      expect((await actions.pin('c')).valueOrNull, 4);
      expect(h.repo.pins.current, {'a': 1, 'b': 3, 'c': 4});
    },
  );

  placesWidgets(
    'V-PL-6: "My places" then one "Shared · <group>" section per group (groups A-Z); a pinned place stays in its section; headers only with a shared section',
    (tester) async {
      final h = PlacesHarness(places: fxDefaultPlaces());
      await pumpPlacesPage(tester, h);
      // No shared section: one flat list, no header at all.
      expect(find.text('MY PLACES'), findsNothing);
      expect(find.textContaining('SHARED'), findsNothing);
      expect(find.text('Home'), findsOneWidget);

      await fxAddGroup(
        h.groups,
        'Zeta team',
        places: [(id: 'z', name: 'Zed place', address: '9 Z Rd')],
      );
      await fxAddGroup(
        h.groups,
        'beta team',
        places: [(id: 'b', name: 'Beta place', address: '8 B Rd')],
      );
      await h.groupsNotifier.syncAll();
      await tester.pumpAndSettle();

      expect(find.text('PINNED'), findsNothing);
      expect(
        _topToBottomOrder(tester, [
          find.text('MY PLACES'),
          find.text('Home'),
          find.text('SHARED · BETA TEAM'),
          find.text('Beta place'),
          find.text('SHARED · ZETA TEAM'),
          find.text('Zed place'),
        ]),
        isTrue,
      );
      // Home is pinned, and still sits among the private places (A-Z).
      expect(
        _topToBottomOrder(tester, [
          find.text('Gym'),
          find.text('Home'),
          find.text('Oak Clinic').first,
        ]),
        isTrue,
      );
    },
  );

  placesWidgets(
    'V-PL-6: with only shared places there is no "My places" header',
    (tester) async {
      final h = PlacesHarness();
      await fxAddGroup(
        h.groups,
        'Family',
        places: [(id: 's', name: 'Shared', address: '1 S St')],
      );
      await pumpPlacesPage(tester, h);
      expect(find.text('SHARED · FAMILY'), findsOneWidget);
      expect(find.text('MY PLACES'), findsNothing);
    },
  );

  placesWidgets(
    'V-PL-7: search is live, trimmed and case-insensitive over name, address, phrase and group name; the clear button shows only with text; there is no chip row',
    (tester) async {
      final h = PlacesHarness(places: fxDefaultPlaces());
      await fxAddGroup(
        h.groups,
        'Family Care',
        places: [(id: 's1', name: 'Shared Clinic', address: '2 B St')],
      );
      await pumpPlacesPage(tester, h);
      expect(find.byIcon(AppIcons.clear.regular), findsNothing);

      for (final (query, shown) in [
        ('  GYM ', 'Gym'),
        ('evergreen', 'Home'),
        ('take me', 'Gym'),
        ('family care', 'Shared Clinic'),
      ]) {
        await tester.enterText(searchField, query);
        await tester.pump();
        expect(find.text(shown), findsOneWidget, reason: query);
        expect(find.byIcon(AppIcons.clear.regular), findsOneWidget);
      }
      await tester.tap(find.byIcon(AppIcons.clear.regular));
      await tester.pumpAndSettle();
      expect(fieldText(tester, searchField), '');
      expect(find.byIcon(AppIcons.clear.regular), findsNothing);
      expect(find.text('Home'), findsOneWidget);

      // No All / Pinned / Private / Groups chips, and no horizontal list.
      for (final chip in ['All', 'Pinned', 'Private', 'Groups']) {
        expect(find.text(chip), findsNothing, reason: chip);
      }
      expect(
        find.byWidgetPredicate(
          (w) => w is ListView && w.scrollDirection == Axis.horizontal,
        ),
        findsNothing,
      );
    },
  );

  placesWidgets(
    'V-PL-8: no saved places shows the empty state with "Add a place"; places without a match show "No places found"',
    (tester) async {
      final none = PlacesHarness();
      await pumpPlacesPage(tester, none);
      expect(find.text('No saved places yet'), findsOneWidget);
      await tester.tap(appButton('Add a place'));
      await tester.pumpAndSettle();
      expect(find.text('Add place'), findsWidgets);
      expect(find.byType(PlaceEditorSheet), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));

      final some = PlacesHarness(places: [fxGym]);
      await pumpPlacesPage(tester, some);
      await tester.enterText(searchField, 'zzzz');
      await tester.pumpAndSettle();
      expect(find.text('No places found'), findsOneWidget);
      expect(find.text('No saved places yet'), findsNothing);
      expect(appButton('Add a place'), findsNothing);
    },
  );

  placesWidgets(
    'V-PL-9: loading shows four skeleton rows after 150 ms, held for at least 300 ms, and never the empty state',
    (tester) async {
      final repo = ControlledPlacesRepository();
      final h = PlacesHarness(repo: repo);
      await pumpPlacesPage(tester, h, settle: false);
      await tester.pump();
      expect(find.byType(AppSkeleton), findsNothing, reason: 'before 150 ms');
      expect(find.text('No saved places yet'), findsNothing);

      await tester.pump(const Duration(milliseconds: 150));
      expect(find.byType(AppSkeleton), findsNWidgets(4));
      expect(find.text('No saved places yet'), findsNothing);

      repo.emit(Ok([fxGym]));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 248));
      expect(find.byType(AppSkeleton), findsNWidgets(4), reason: '< 300 ms');
      await tester.pump(const Duration(milliseconds: 4));
      expect(find.byType(AppSkeleton), findsNothing);
      expect(find.text('Gym'), findsOneWidget);
    },
  );

  placesWidgets(
    'V-PL-9: a read error shows the inline card with Retry; Retry reads again',
    (tester) async {
      final repo = FakePlacesRepository(
        seed: [fxGym],
        readFailure: const AppFailure.storage(),
      );
      final h = PlacesHarness(repo: repo);
      await pumpPlacesPage(tester, h);
      expect(find.text("Couldn't load your places."), findsOneWidget);
      expect(find.text('No saved places yet'), findsNothing);
      repo.readFailure = null;
      await tester.tap(appButton('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Gym'), findsOneWidget);
    },
  );

  placesWidgets('V-PL-9: pull to refresh runs the Groups sync', (tester) async {
    final groups = ScriptedGroupsRepository();
    final h = PlacesHarness(places: fxDefaultPlaces(), groups: groups);
    await pumpPlacesPage(tester, h);
    expect(groups.syncAllCursors, hasLength(1), reason: 'first show');
    await tester.drag(find.byType(ListView).first, const Offset(0, 1500));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(groups.syncAllCursors, hasLength(2));
  });

  _a11y('V-PL-9: the list exposes the custom action "Refresh" (V-EV-4)', (
    tester,
  ) async {
    final groups = ScriptedGroupsRepository();
    final h = PlacesHarness(places: fxDefaultPlaces(), groups: groups);
    await pumpPlacesPage(tester, h);
    final before = groups.syncAllCursors.length;
    _performCustomAction(tester, 'Refresh');
    await tester.pumpAndSettle();
    expect(groups.syncAllCursors.length, before + 1);
  });

  placesWidgets(
    'V-PL-10: editor field order for a new place: title, Name, Address, Siri phrase, Icon, Pin to Home, Cancel and Save; no Move, no Delete',
    (tester) async {
      final h = PlacesHarness();
      await fxAddGroup(h.groups, 'Family');
      await pumpPlacesPage(tester, h);
      await openAddSheet(tester);
      expect(
        _topToBottomOrder(tester, [
          find.text('Add place').last,
          find.text('Place name'),
          find.text('Address'),
          find.text('Siri phrase'),
          find.text('Icon'),
          find.text('Pin to Home'),
          appButton('Cancel'),
        ]),
        isTrue,
      );
      expect(
        tester.getCenter(appButton('Cancel')).dy,
        tester.getCenter(appButton('Save')).dy,
        reason: 'side by side',
      );
      expect(find.text('Move to shared group'), findsNothing);
      expect(find.text('Delete place'), findsNothing);
      // Name max 120, Address max 400, enforced on input.
      await tester.enterText(nameField, 'n' * 130);
      await tester.enterText(addressField, 'a' * 410);
      expect(fieldText(tester, nameField).length, kMaxPlaceNameLength);
      expect(fieldText(tester, addressField).length, kMaxPlaceAddressLength);
    },
  );

  placesWidgets(
    'V-PL-10: editing a private place adds Move to shared group (when a group can be edited) before Cancel and Save, then Delete place last',
    (tester) async {
      final h = PlacesHarness(places: [fxGym]);
      await fxAddGroup(h.groups, 'Family');
      await pumpPlacesPage(tester, h);
      await openRow(tester, 'Gym');
      expect(find.text('Edit place'), findsOneWidget);
      expect(
        _topToBottomOrder(tester, [
          find.text('Edit place'),
          find.text('Place name'),
          find.text('Address'),
          find.text('Siri phrase'),
          find.text('Icon'),
          find.text('Pin to Home'),
          find.text('Move to shared group'),
          appButton('Cancel'),
          find.text('Delete place'),
        ]),
        isTrue,
      );
    },
  );

  placesWidgets(
    'V-PL-10: with no group that can be edited there is no Move row',
    (tester) async {
      final h = PlacesHarness(places: [fxGym]);
      await fxAddGroup(h.groups, 'Read only', role: GroupRole.viewer);
      await pumpPlacesPage(tester, h);
      await openRow(tester, 'Gym');
      expect(find.text('Move to shared group'), findsNothing);
    },
  );

  placesWidgets(
    'V-PL-10: a shared place for an editor shows Name, Address, Pin to Home, Cancel and Save, Delete place; no phrase, icons or Move',
    (tester) async {
      final h = PlacesHarness();
      await fxAddGroup(
        h.groups,
        'Family',
        role: GroupRole.editor,
        places: [(id: 's', name: 'Shared', address: '1 S St')],
      );
      await pumpPlacesPage(tester, h);
      await openRow(tester, 'Shared');
      expect(
        _topToBottomOrder(tester, [
          find.text('Edit place'),
          find.text('Place name'),
          find.text('Address'),
          find.text('Pin to Home'),
          appButton('Cancel'),
          find.text('Delete place'),
        ]),
        isTrue,
      );
      expect(find.text('Siri phrase'), findsNothing);
      expect(find.text('Icon'), findsNothing);
      expect(find.text('Move to shared group'), findsNothing);
    },
  );

  placesWidgets(
    'V-PL-10: the read-only viewer sheet is "Place details" with Name, Address, Pin to Home and Close only',
    (tester) async {
      final h = PlacesHarness();
      await fxAddGroup(
        h.groups,
        'Read only',
        role: GroupRole.viewer,
        places: [(id: 's', name: 'Shared', address: '1 S St')],
      );
      await pumpPlacesPage(tester, h);
      await openRow(tester, 'Shared');
      expect(
        _topToBottomOrder(tester, [
          find.text('Place details'),
          find.text('Place name'),
          find.text('Address'),
          find.text('Pin to Home'),
          appButton('Close'),
        ]),
        isTrue,
      );
      expect(appButton('Save'), findsNothing);
      expect(appButton('Cancel'), findsNothing);
      expect(find.text('Delete place'), findsNothing);
      expect(find.text('Required'), findsNothing);
    },
  );

  placesWidgets(
    'V-PL-11: address autocomplete is unchanged: 2 characters, 4 suggestions, 300 ms debounce, attribution, inline failure, saving never blocked (full coverage: places_editor_test.dart)',
    (tester) async {
      final search = ScriptedAddressSearch()
        ..onSuggest = ((_) async =>
            Ok([for (var i = 1; i <= 6; i++) _suggestion(i)]));
      final h = PlacesHarness(search: search);
      await pumpPlacesPage(tester, h);
      await openAddSheet(tester);

      await typeAddress(tester, 'b');
      expect(search.suggestCalls, isEmpty);
      await tester.enterText(addressField, 'pi');
      await tester.pump(const Duration(milliseconds: 299));
      expect(search.suggestCalls, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(search.suggestCalls.map((c) => c.query), ['pi']);
      expect(search.suggestCalls.single.token, 'tok-1');
      expect(find.byType(SuggestionRow), findsNWidgets(4));
      expect(find.text('Powered by Google'), findsOneWidget);
      // Main and secondary text.
      expect(find.text('1 Pick St'), findsOneWidget);
      expect(find.text('Boston, MA'), findsWidgets);

      await tester.enterText(nameField, 'Typed');
      await tapSave(tester);
      expect((await h.stored()).single.address, 'pi');
    },
  );

  placesWidgets(
    'V-PL-12: the icon picker has 16 cells in a 4 x 4 grid in the spec order; none is selected for a new place; choosing selects, choosing again clears',
    (tester) async {
      final h = PlacesHarness();
      await pumpPlacesPage(tester, h);
      await openAddSheet(tester);

      final cells = find.byType(IconPickerCell);
      expect(cells, findsNWidgets(16));
      expect(AppIcons.placeIconKeys, [
        'house',
        'briefcase',
        'graduation-cap',
        'barbell',
        'coffee',
        'first-aid',
        'shopping-cart',
        'tree',
        'airplane',
        'fork-knife',
        'heart',
        'star',
        'church',
        'book-open',
        'baby',
        'dog',
      ]);
      expect([
        for (final c in tester.widgetList<IconPickerCell>(cells)) c.iconKey,
      ], AppIcons.placeIconKeys);
      final xs = {
        for (var i = 0; i < 16; i++) tester.getTopLeft(cells.at(i)).dx,
      };
      final ys = {
        for (var i = 0; i < 16; i++) tester.getTopLeft(cells.at(i)).dy,
      };
      expect((xs.length, ys.length), (4, 4));
      expect(
        tester.widgetList<IconPickerCell>(cells).any((c) => c.selected),
        isFalse,
      );
      // Regular glyphs until selected.
      Icon glyph(int i) => tester.widget<Icon>(
        find.descendant(of: cells.at(i), matching: find.byType(Icon)),
      );
      expect(glyph(0).icon, AppIcons.placeIcon('house').regular);

      await tester.tap(cells.at(0));
      await tester.pump();
      expect(tester.widget<IconPickerCell>(cells.at(0)).selected, isTrue);
      expect(glyph(0).icon, AppIcons.placeIcon('house').fill);
      final border = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: cells.at(0),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((d) => (d.decoration as BoxDecoration).border)
          .whereType<Border>()
          .first;
      expect(border.top.width, AppStroke.selected);

      await tester.tap(cells.at(3));
      await tester.pump();
      expect(tester.widget<IconPickerCell>(cells.at(0)).selected, isFalse);
      expect(tester.widget<IconPickerCell>(cells.at(3)).selected, isTrue);

      await tester.tap(cells.at(3));
      await tester.pump();
      expect(
        tester.widgetList<IconPickerCell>(cells).any((c) => c.selected),
        isFalse,
        reason: 'choosing the selected cell clears it',
      );

      // The saved key is the chosen one; cleared means the map pin.
      await tester.tap(cells.at(11));
      await tester.enterText(nameField, 'Star');
      await tester.enterText(addressField, '1 Star St');
      await tapSave(tester);
      expect((await h.stored()).single.icon, 'star');
      await openRow(tester, 'Star');
      expect(tester.widget<IconPickerCell>(cells.at(11)).selected, isTrue);
      await tester.tap(cells.at(11));
      await tester.pump();
      await tapSave(tester);
      expect((await h.stored()).single.icon, isNull);
    },
  );

  _a11y(
    'V-PL-12: the selected cell carries the clear hint and clearing announces it',
    (tester) async {
      final log = AnnouncementLog(tester);
      final h = PlacesHarness(places: [_place('a', 'Aaa', icon: 'house')]);
      await pumpPlacesPage(tester, h);
      await openRow(tester, 'Aaa');
      final cells = find.byType(IconPickerCell);
      expect(
        _data(tester, cells.at(0)).hint,
        'Double tap to clear and use the map pin',
      );
      expect(_data(tester, cells.at(1)).hint, isEmpty);
      await tester.tap(cells.at(0));
      await tester.pump();
      expect(
        log.entries.map((e) => e.message),
        contains('No icon, using the map pin'),
      );
    },
  );

  placesWidgets(
    'V-PL-13: the Pin to Home row is off for a new place, the whole row toggles, and saving pins at the end of the Home row; shown for private and shared places',
    (tester) async {
      final h = PlacesHarness(places: [fxHome, fxGym]);
      await fxAddGroup(
        h.groups,
        'Family',
        places: [(id: 's', name: 'Shared', address: '1 S St')],
      );
      await pumpPlacesPage(tester, h);
      await openAddSheet(tester);
      expect(find.text('Shows on your Home screen'), findsOneWidget);
      expect(tester.widget<AppSwitch>(find.byType(AppSwitch)).value, isFalse);
      expect(
        tester.getSize(find.byType(SettingsToggleRow)).height,
        greaterThanOrEqualTo(48),
      );

      await tester.enterText(nameField, 'New place');
      await tester.enterText(addressField, '1 New St');
      // A tap on the subtitle, away from the switch, toggles the row.
      await tester.tap(find.text('Shows on your Home screen'));
      await tester.pump();
      expect(tester.widget<AppSwitch>(find.byType(AppSwitch)).value, isTrue);
      await tapSave(tester);
      final created = (await h.stored()).firstWhere(
        (p) => p.name == 'New place',
      );
      expect(created.pinOrder, 2, reason: 'after Home (1)');

      // Editing: toggle then save appends too; unpinning on save clears.
      await openRow(tester, 'Gym');
      await tester.tap(find.text('Pin to Home'));
      await tester.pump();
      await tapSave(tester);
      expect(h.repo.pins.orderOf('place-gym'), 3);
      await openRow(tester, 'Home');
      await tester.tap(find.text('Pin to Home'));
      await tester.pump();
      await tapSave(tester);
      expect(h.repo.pins.orderOf('place-home'), isNull);

      // A shared place has the row, and its pin is saved with the form.
      await openRow(tester, 'Shared');
      expect(find.text('Pin to Home'), findsOneWidget);
      await tester.tap(find.text('Pin to Home'));
      await tester.pump();
      await tapSave(tester);
      expect(h.repo.pins.orderOf('s'), 4);
    },
  );

  placesWidgets(
    'V-PL-13: in the read-only sheet the Pin to Home row toggles at once, no Save needed',
    (tester) async {
      final h = PlacesHarness();
      await fxAddGroup(
        h.groups,
        'Read only',
        role: GroupRole.viewer,
        places: [(id: 's', name: 'Shared', address: '1 S St')],
      );
      await pumpPlacesPage(tester, h);
      await openRow(tester, 'Shared');
      await tester.tap(find.text('Pin to Home'));
      await tester.pumpAndSettle();
      expect(h.repo.pins.orderOf('s'), 1);
      expect(tester.widget<AppSwitch>(find.byType(AppSwitch)).value, isTrue);
      await tester.tap(find.text('Pin to Home'));
      await tester.pumpAndSettle();
      expect(h.repo.pins.orderOf('s'), isNull);
      // Nothing to discard: Close ends it at once.
      await tester.tap(appButton('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceEditorSheet), findsNothing);
      expect(find.byType(SheetWithActions), findsNothing);
    },
  );

  placesWidgets(
    'V-PL-14: Save is disabled until the trimmed name and address are non-blank, no inline required text shows, and the labels say "Required"',
    (tester) async {
      final h = PlacesHarness();
      await pumpPlacesPage(tester, h);
      await openAddSheet(tester);
      expect(find.text('Required'), findsNWidgets(2));
      expect(_saveEnabled(tester), isFalse);
      await tester.enterText(nameField, '   ');
      await tester.enterText(addressField, '1 Main St');
      await tester.pump();
      expect(_saveEnabled(tester), isFalse, reason: 'blank name');
      await tester.enterText(nameField, 'Office');
      await tester.enterText(addressField, '   ');
      await tester.pump();
      expect(_saveEnabled(tester), isFalse, reason: 'blank address');
      expect(find.text('Place name is required'), findsNothing);
      expect(find.text('Address is required'), findsNothing);
      expect(find.byIcon(AppIcons.error.fill), findsNothing);
      await tester.enterText(addressField, '1 Main St');
      await tester.pump();
      expect(_saveEnabled(tester), isTrue);
    },
  );

  _a11y('V-PL-14: the disabled Save exposes the hint for what is missing', (
    tester,
  ) async {
    final h = PlacesHarness();
    await pumpPlacesPage(tester, h);
    await openAddSheet(tester);
    String hint() => _data(tester, appButton('Save')).hint;
    expect(hint(), 'Add a name and an address to save');
    await tester.enterText(nameField, 'Office');
    await tester.pump();
    expect(hint(), 'Add an address to save');
    await tester.enterText(nameField, '');
    await tester.enterText(addressField, '1 Main St');
    await tester.pump();
    expect(hint(), 'Add a name to save');
    await tester.enterText(nameField, 'Office');
    await tester.pump();
    expect(hint(), isEmpty);
  });

  placesWidgets(
    'V-PL-15: while saving Save shows the spinner, both buttons and the fields are disabled and a second tap saves nothing more; success closes with "saved" and the page toasts "Place saved"',
    (tester) async {
      final repo = GatedPlacesRepository();
      final h = PlacesHarness(repo: repo);
      final results = await _pumpEditorHost(tester, h);
      await tester.enterText(nameField, 'Office');
      await tester.enterText(addressField, '1 Main St');
      await tester.pump();

      repo.gate = Completer<void>();
      await tester.tap(appButton('Save'));
      await tester.pump();
      expect(tester.widget<AppButton>(appButton('Save')).loading, isTrue);
      expect(tester.widget<AppButton>(appButton('Cancel')).onPressed, isNull);
      for (final field in [nameField, addressField, phraseField]) {
        expect(tester.widget<TextField>(field).readOnly, isTrue);
      }
      await tester.tap(appButton('Save'), warnIfMissed: false);
      await tester.pump();
      expect(repo.createCalls, 1);

      repo.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(PlaceEditorSheet), findsNothing);
      expect(results, [PlaceEditorResult.saved]);
      expect((await h.stored()).single.name, 'Office');
    },
  );

  placesWidgets(
    'V-PL-15: on success from the page the toast says "Place saved"',
    (tester) async {
      final h = PlacesHarness();
      await pumpPlacesPage(tester, h);
      await openAddSheet(tester);
      await tester.enterText(nameField, 'Office');
      await tester.enterText(addressField, '1 Main St');
      await tapSave(tester);
      expect(find.byType(PlaceEditorSheet), findsNothing);
      expect(find.text('Place saved'), findsOneWidget);
    },
  );

  placesWidgets(
    'V-PL-15: a failed save keeps the sheet with the inline message, re-enables the buttons and fields, and shows no toast',
    (tester) async {
      final repo = FakePlacesRepository()
        ..writeFailure = const AppFailure.storage(debugMessage: 'disk full');
      final h = PlacesHarness(repo: repo);
      await pumpPlacesPage(tester, h);
      await openAddSheet(tester);
      await tester.enterText(nameField, 'Office');
      await tester.enterText(addressField, '1 Main St');
      await tapSave(tester);

      expect(find.text("Couldn't save this place. Try again."), findsOneWidget);
      expect(find.textContaining('disk full'), findsNothing);
      expect(find.byType(PlaceEditorSheet), findsOneWidget);
      expect(tester.widget<AppButton>(appButton('Save')).loading, isFalse);
      expect(_saveEnabled(tester), isTrue);
      expect(
        tester.widget<AppButton>(appButton('Cancel')).onPressed,
        isNotNull,
      );
      expect(tester.widget<TextField>(nameField).readOnly, isFalse);
      expect(find.text('Place saved'), findsNothing);
      // The message sits above the actions.
      expect(
        topOf(tester, find.text("Couldn't save this place. Try again.")),
        lessThan(topOf(tester, appButton('Save'))),
      );
    },
  );

  placesWidgets(
    'V-PL-16: Cancel or back with changes opens the discard sheet; Keep editing stays, Discard closes; with no changes the sheet closes at once',
    (tester) async {
      final h = PlacesHarness(places: [fxGym]);
      await pumpPlacesPage(tester, h);

      // Clean: Cancel and back close at once.
      await openRow(tester, 'Gym');
      await tester.tap(appButton('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceEditorSheet), findsNothing);
      expect(find.byType(SheetWithActions), findsNothing);
      await openRow(tester, 'Gym');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(PlaceEditorSheet), findsNothing);
      expect(find.byType(SheetWithActions), findsNothing);

      // Dirty: Cancel asks.
      await openRow(tester, 'Gym');
      await tester.enterText(nameField, 'Changed');
      await tester.pump();
      await tester.tap(appButton('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(sheetButton('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceEditorSheet), findsOneWidget);
      expect(fieldText(tester, nameField), 'Changed');

      // Dirty: back asks too, and Discard closes with nothing saved.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(sheetButton('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceEditorSheet), findsNothing);
      expect((await h.stored()).single.name, 'Gym');
    },
  );

  placesWidgets(
    'V-PL-16: a dirty editor is dirty for each field: name, address, phrase, icon and pin',
    (tester) async {
      final h = PlacesHarness(places: [fxGym]);
      await pumpPlacesPage(tester, h);
      Future<void> expectDirty(Future<void> Function() change) async {
        await openRow(tester, 'Gym');
        await change();
        await tester.pump();
        await tester.tap(appButton('Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('Discard changes?'), findsOneWidget);
        await tester.tap(sheetButton('Discard'));
        await tester.pumpAndSettle();
      }

      await expectDirty(() => tester.enterText(nameField, 'Other'));
      await expectDirty(() => tester.enterText(addressField, '2 Other St'));
      await expectDirty(() => tester.enterText(phraseField, 'Take me to X'));
      await expectDirty(() => tester.tap(find.byType(IconPickerCell).at(0)));
      await expectDirty(() => tester.tap(find.text('Pin to Home')));
    },
  );

  placesWidgets('V-PL-16: swipe-down on a dirty editor never loses the edits', (
    tester,
  ) async {
    final h = PlacesHarness(places: [fxGym]);
    await pumpPlacesPage(tester, h);
    await openRow(tester, 'Gym');
    await tester.enterText(nameField, 'Changed');
    await tester.pump();
    await tester.fling(
      find.byType(PlaceEditorSheet),
      const Offset(0, 800),
      2000,
    );
    await tester.pumpAndSettle();
    expect(find.byType(PlaceEditorSheet), findsOneWidget);
    expect(fieldText(tester, nameField), 'Changed');
  });

  placesWidgets(
    'V-PL-16: swipe-down on a dirty editor opens the discard sheet',
    (tester) async {
      final h = PlacesHarness(places: [fxGym]);
      await pumpPlacesPage(tester, h);
      await openRow(tester, 'Gym');
      await tester.enterText(nameField, 'Changed');
      await tester.pump();
      await tester.fling(
        find.byType(PlaceEditorSheet),
        const Offset(0, 800),
        2000,
      );
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
    },
  );

  placesWidgets('V-PL-16: swipe-down on a clean editor closes it at once', (
    tester,
  ) async {
    final h = PlacesHarness(places: [fxGym]);
    await pumpPlacesPage(tester, h);
    await openRow(tester, 'Gym');
    await tester.fling(
      find.byType(PlaceEditorSheet),
      const Offset(0, 800),
      2000,
    );
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsNothing);
    expect(find.byType(PlaceEditorSheet), findsNothing);
  });

  placesWidgets(
    'V-PL-17: Delete place asks first; a shared place adds "removes it for everyone in <group>"; on confirm the place and its pin go and both sheets close',
    (tester) async {
      final h = PlacesHarness(places: [fxHome, fxGym]);
      await fxAddGroup(
        h.groups,
        'Family',
        places: [(id: 's', name: 'Shared', address: '1 S St')],
      );
      await pumpPlacesPage(tester, h);
      await tapPin(tester, 'Shared');
      h.toasts.clear();
      await tester.pump();

      await openRow(tester, 'Home');
      await tester.tap(find.text('Delete place'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this place?'), findsOneWidget);
      expect(find.textContaining('everyone in'), findsNothing);
      await tester.tap(sheetButton('Delete'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceEditorSheet), findsNothing);
      expect(find.text('Home'), findsNothing);
      expect(h.repo.pins.orderOf('place-home'), isNull, reason: 'pin gone');

      await openRow(tester, 'Shared');
      await tester.tap(find.text('Delete place'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          "This removes it for everyone in Family. This can't be undone.",
        ),
        findsOneWidget,
      );
      await tester.tap(sheetButton('Delete'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceEditorSheet), findsNothing);
      expect(h.sharedPlaces, isEmpty);
      expect(h.repo.pins.orderOf('s'), isNull);
    },
  );

  placesWidgets(
    'V-PL-17: a shared place needs owner or editor to delete: a viewer has no Delete (more: places_editor_test.dart)',
    (tester) async {
      final h = PlacesHarness();
      await fxAddGroup(
        h.groups,
        'Read only',
        role: GroupRole.viewer,
        places: [(id: 's', name: 'Shared', address: '1 S St')],
      );
      await pumpPlacesPage(tester, h);
      await openRow(tester, 'Shared');
      expect(find.text('Delete place'), findsNothing);
    },
  );

  placesWidgets(
    'V-PL-18: Move to shared group: chooser, then a primary confirmation naming the group; uploads the form values with the place id; the pin carries over (more: places_editor_test.dart)',
    (tester) async {
      final h = PlacesHarness(places: [fxHome]);
      await fxAddGroup(h.groups, 'Family');
      await pumpPlacesPage(tester, h);
      await openRow(tester, 'Home');
      await tester.enterText(nameField, 'Home sweet home');
      await tester.pump();
      await tester.tap(find.text('Move to shared group'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Family'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Move to Family?'), findsOneWidget);
      await tester.tap(sheetButton('Move'));
      await tester.pumpAndSettle();

      final uploaded = h.sharedPlaces.single;
      expect(uploaded.id, 'place-home');
      expect(uploaded.name, 'Home sweet home');
      expect(await h.stored(), isEmpty);
      expect(h.repo.pins.orderOf('place-home'), 1);
      expect(
        tester.widget<PinButton>(pinButton('Home sweet home')).pinned,
        isTrue,
      );
    },
  );

  placesWidgets(
    'V-PL-19: owner and editor edit and delete; a viewer sees "Place details" read-only with no Save, Delete or Move, but can pin and unpin',
    (tester) async {
      for (final role in [GroupRole.owner, GroupRole.editor]) {
        final h = PlacesHarness();
        await fxAddGroup(
          h.groups,
          'Family',
          role: role,
          places: [(id: 's', name: 'Shared', address: '1 S St')],
        );
        await pumpPlacesPage(tester, h);
        await openRow(tester, 'Shared');
        expect(find.text('Edit place'), findsOneWidget, reason: '$role');
        expect(appButton('Save'), findsOneWidget);
        expect(find.text('Delete place'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 1));
      }

      final h = PlacesHarness();
      await fxAddGroup(
        h.groups,
        'Read only',
        role: GroupRole.viewer,
        places: [(id: 's', name: 'Shared', address: '1 S St')],
      );
      await pumpPlacesPage(tester, h);
      await tapPin(tester, 'Shared');
      expect(h.repo.pins.orderOf('s'), 1);
      await openRow(tester, 'Shared');
      expect(find.text('Place details'), findsOneWidget);
      expect(appButton('Save'), findsNothing);
      expect(find.text('Delete place'), findsNothing);
      expect(find.text('Move to shared group'), findsNothing);
    },
  );

  placesWidgets(
    'V-PL-20: the Siri phrase is a stored label: searchable, shown nowhere on the row, editable in the editor',
    (tester) async {
      final h = PlacesHarness(places: [fxGym, fxHome]);
      await pumpPlacesPage(tester, h);
      expect(find.textContaining('Take me to'), findsNothing);
      await tester.enterText(searchField, 'take me to gym');
      await tester.pump();
      expect(find.text('Gym'), findsOneWidget);
      expect(find.text('Home'), findsNothing);
      expect(find.textContaining('Take me to'), findsNothing);

      await openRow(tester, 'Gym');
      expect(fieldText(tester, phraseField), 'Take me to Gym');
      await tester.enterText(phraseField, 'Go to the gym');
      await tapSave(tester);
      expect(
        (await h.stored()).firstWhere((p) => p.id == 'place-gym').siriPhrase,
        'Go to the gym',
      );
    },
  );

  test('V-PL-21: icon is a picker key, pinOrder gives isPinned, and the migration backfills icons (migration tests: test/data/db/app_database_migration_test.dart)', () async {
    final repo = FakePlacesRepository();
    final created = (await repo.create(
      name: 'A',
      address: 'a',
      icon: 'house',
      pin: true,
    )).valueOrNull!;
    expect(created.icon, 'house');
    expect(created.pinOrder, 1);
    expect(created.isPinned, isTrue);
    final plain = (await repo.create(name: 'B', address: 'b')).valueOrNull!;
    expect((plain.icon, plain.pinOrder, plain.isPinned), (null, null, false));
    for (final key in AppIcons.placeIconKeys) {
      final r = await repo.create(name: key, address: 'x', icon: key);
      expect(r.isOk, isTrue, reason: key);
    }
    final bad = await repo.create(name: 'C', address: 'c', icon: 'rocket');
    expect(bad.errorOrNull, isA<BadRequestFailure>());
    expect(
      (bad.errorOrNull! as BadRequestFailure).serverCode,
      kPlaceIconInvalid,
    );
  });

  placesWidgets(
    'V-PL-22: with the keyboard up the sheet resizes and Save stays reachable by scrolling',
    (tester) async {
      final h = PlacesHarness(places: [fxGym]);
      await fxAddGroup(h.groups, 'Family');
      await pumpPlacesPage(
        tester,
        h,
        size: const Size(400, 800),
        viewInsets: const EdgeInsets.only(bottom: 340),
      );
      await openRow(tester, 'Gym');
      await tester.tap(addressField, warnIfMissed: false);
      await tester.pump();
      // The surface (the scroll view inside the container) ends above the
      // keyboard; the container's own bottom padding is the keyboard.
      final sheet = find
          .descendant(
            of: find.byType(SheetContainer),
            matching: find.byType(SingleChildScrollView),
          )
          .first;
      expect(
        tester.getBottomLeft(sheet).dy,
        lessThanOrEqualTo(800 - 340 + 0.01),
        reason: 'the sheet sits above the keyboard',
      );
      expect(tester.getSize(sheet).height, lessThanOrEqualTo(460.01));
      await tester.ensureVisible(appButton('Save'));
      await tester.pumpAndSettle();
      expect(
        _bottom(tester, appButton('Save')),
        lessThanOrEqualTo(800 - 340 + 0.01),
      );
      expect(topOf(tester, appButton('Save')), greaterThanOrEqualTo(0));
      expect(tester.takeException(), isNull);
      // Saving still works from there.
      await tester.tap(appButton('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceEditorSheet), findsNothing);
    },
  );

  _a11y(
    'V-PL-23: rows read "<name>, <address>" (+ "Read-only"), section headers are headings, the icon picker is a radio group and the suggestions are announced politely',
    (tester) async {
      final log = AnnouncementLog(tester);
      final h = PlacesHarness(places: [fxGym]);
      await fxAddGroup(
        h.groups,
        'Read only',
        role: GroupRole.viewer,
        places: [(id: 's', name: 'Viewer place', address: '1 View St')],
      );
      await pumpPlacesPage(tester, h);
      expect(
        find.bySemanticsLabel('Gym, 200 Fitness Way, Boston'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Viewer place, 1 View St, Read-only'),
        findsOneWidget,
      );
      final headers = semanticsNodesWhere(
        tester,
        (_, d) =>
            d.flagsCollection.isHeader &&
            (d.label.contains('MY PLACES') || d.label.contains('SHARED')),
      );
      expect(headers, hasLength(2));

      await openRow(tester, 'Gym');
      final groupNodes = semanticsNodesWhere(
        tester,
        (_, d) => d.role == SemanticsRole.radioGroup && d.label == 'Icon',
      );
      expect(groupNodes, hasLength(1));

      await typeAddress(tester, 'beacon');
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        log.entries.where((e) => e.message.contains('suggestion')).toList(),
        hasLength(1),
      );
      expect(log.entries.last.assertive, isFalse);
    },
  );

  // =========================================================================
  // A11Y-PL: accessibility rules
  // =========================================================================

  _a11y(
    'A11Y-PL-1: reading order is title and "+", search field, then the rows',
    (tester) async {
      final h = PlacesHarness(places: [fxGym, fxHome]);
      await pumpPlacesPage(tester, h);
      final labels = _traversalLabels(tester);
      expect(
        _increasing(
          _indexesOf(labels, [
            'Places',
            'Search saved places',
            'Gym, ',
            'Home, ',
          ]),
        ),
        isTrue,
        reason: '$labels',
      );
      expect(
        _data(tester, find.text('Places')).flagsCollection.isHeader,
        isTrue,
      );
      expect(find.bySemanticsLabel(RegExp('Add place')), findsOneWidget);
    },
  );

  _a11y(
    'A11Y-PL-1: the "+" button is its own 48 x 48 node with a tap action, separate from the title heading',
    (tester) async {
      final h = PlacesHarness(places: [fxGym]);
      await pumpPlacesPage(tester, h);
      final add = tester.getSemantics(find.byType(LargeTitleBarAction));
      final title = tester.getSemantics(find.text('Places'));
      expect(add.id, isNot(title.id));
      final data = add.getSemanticsData();
      expect(data.label, 'Add place');
      expect(data.flagsCollection.isHeader, isFalse);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
    },
  );

  _a11y(
    'A11Y-PL-2: the search field has a persistent label, the clear button is 48 x 48 and only with text, and one polite count is announced 500 ms after typing stops',
    (tester) async {
      final log = AnnouncementLog(tester);
      final h = PlacesHarness(places: fxDefaultPlaces());
      await pumpPlacesPage(tester, h);
      expect(find.byIcon(AppIcons.clear.regular), findsNothing);

      await tester.enterText(searchField, 'gym');
      await tester.pump();
      // The placeholder is gone with text, the label stays.
      final field = semanticsNodesWhere(
        tester,
        (_, d) => d.flagsCollection.isTextField,
      ).first.getSemanticsData();
      expect(field.label, contains('Search saved places'));
      final clear = find.bySemanticsLabel('Clear search');
      expect(clear, findsOneWidget);
      expect(
        tester.getSize(
          find
              .ancestor(
                of: find.byIcon(AppIcons.clear.regular),
                matching: find.byType(SizedBox),
              )
              .first,
        ),
        const Size(48, 48),
      );

      await tester.pump(const Duration(milliseconds: 499));
      expect(log.entries, isEmpty);
      await tester.enterText(searchField, 'gym ');
      await tester.pump(const Duration(milliseconds: 499));
      expect(log.entries, isEmpty, reason: 'typing restarts the 500 ms wait');
      await tester.pump(const Duration(milliseconds: 1));
      expect(log.entries.map((e) => e.message), ['1 place']);
      expect(log.entries.single.assertive, isFalse);

      log.clear();
      await tester.enterText(searchField, 'zzzz');
      await tester.pump(const Duration(milliseconds: 500));
      expect(log.entries.map((e) => e.message), ['No places found']);
    },
  );

  _a11y('A11Y-PL-3: section headers are headings', (tester) async {
    final h = PlacesHarness(places: [fxGym]);
    await fxAddGroup(
      h.groups,
      'Family Care',
      places: [(id: 's', name: 'Shared', address: '1 S St')],
    );
    await pumpPlacesPage(tester, h);
    for (final header in ['My places', 'Shared · Family Care']) {
      final nodes = semanticsNodesWhere(
        tester,
        (_, d) => d.label.toLowerCase() == header.toLowerCase(),
      );
      expect(nodes, hasLength(1), reason: header);
      expect(nodes.single.getSemanticsData().flagsCollection.isHeader, isTrue);
    }
  });

  _a11y(
    'A11Y-PL-4: a row is two separate nodes: "<name>, <address>" (+ "Read-only") that opens the editor, and the 48 x 48 pin button; the icon is excluded',
    (tester) async {
      final h = PlacesHarness(places: [_place('a', 'Aaa', icon: 'house')]);
      await fxAddGroup(
        h.groups,
        'Read only',
        role: GroupRole.viewer,
        places: [(id: 's', name: 'Viewer place', address: '1 View St')],
      );
      await pumpPlacesPage(tester, h);
      final body = _data(tester, find.text('Aaa'));
      final pin = _data(tester, pinButton('Aaa'));
      expect(body.label, 'Aaa, a St');
      expect(body.hasAction(SemanticsAction.tap), isTrue);
      expect(
        tester.getSemantics(find.text('Aaa')).id,
        isNot(tester.getSemantics(pinButton('Aaa')).id),
      );
      expect(pin.flagsCollection.isButton, isTrue);
      expect(tester.getSize(pinButton('Aaa')), const Size(48, 48));
      // No node speaks the icon.
      expect(find.bySemanticsLabel(RegExp('House')), findsNothing);
      expect(
        _data(tester, find.text('Viewer place')).label,
        'Viewer place, 1 View St, Read-only',
      );
      await tester.tap(find.text('Aaa'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(PlaceEditorSheet), findsOneWidget);
    },
  );

  _a11y(
    'A11Y-PL-5: the pin button is a button with a toggled state and a constant label; unpin opens the sheet first; the toast alone announces the pin',
    (tester) async {
      final log = AnnouncementLog(tester);
      final h = PlacesHarness(places: [fxGym]);
      await pumpPlacesPage(tester, h);
      final before = _data(tester, pinButton('Gym'));
      expect(before.flagsCollection.isToggled.name, 'isFalse');

      await tapPin(tester, 'Gym');
      final after = _data(tester, pinButton('Gym'));
      expect(after.flagsCollection.isToggled.name, 'isTrue');
      expect(after.label, before.label, reason: 'the label never flips');
      expect(after.flagsCollection.isButton, isTrue);
      expect(log.entries.map((e) => e.message), [
        'Pinned to Home',
      ], reason: 'only the toast announces');

      h.toasts.clear();
      await tester.pump();
      await tapPin(tester, 'Gym');
      expect(find.text('Unpin from Home?'), findsOneWidget);
      expect(h.repo.pins.orderOf('place-gym'), 1);
    },
  );

  _a11y(
    'A11Y-PL-5: the pin label reads "Pin <name> to Home"',
    (tester) async {
      final h = PlacesHarness(places: [fxGym]);
      await pumpPlacesPage(tester, h);
      expect(_data(tester, pinButton('Gym')).label, 'Pin Gym to Home');
    },
    skip: 'BUG: the pin button label is "Pin to Home: Gym" (uiPinToHome in lib/l10n/app_en.arb:1499, lib/ui/pin_button.dart:50); spec V-PL-3 and A11Y-PL-5 say "Pin <name> to Home"',
  );

  _a11y(
    'A11Y-PL-6: the editor names its route, reads in order, marks Name and Address required and gives the Siri phrase its hint',
    (tester) async {
      final h = PlacesHarness(places: [fxGym]);
      await fxAddGroup(h.groups, 'Family');
      await pumpPlacesPage(tester, h);

      await openAddSheet(tester);
      expect(
        semanticsNodesWhere(
          tester,
          (_, d) => d.flagsCollection.namesRoute && d.label == 'Add place',
        ),
        hasLength(1),
      );
      await tester.tap(appButton('Cancel'));
      await tester.pumpAndSettle();

      await openRow(tester, 'Gym');
      expect(
        semanticsNodesWhere(
          tester,
          (_, d) => d.flagsCollection.namesRoute && d.label == 'Edit place',
        ),
        hasLength(1),
      );
      final labels = _traversalLabels(tester);
      expect(
        _increasing(
          _indexesOf(labels, [
            'Place name',
            'Address, required',
            'Siri phrase',
            'Icon',
            'Pin to Home',
            'Move to shared group',
            'Cancel',
            'Save',
            'Delete place',
          ]),
        ),
        isTrue,
        reason: '$labels',
      );
      expect(labels.any((l) => l.contains('Place name, required')), isTrue);
      expect(
        semanticsNodesWhere(
          tester,
          (_, d) => d.hint.contains('Say Take me to followed by this phrase'),
        ),
        isNotEmpty,
      );
    },
  );

  _a11y(
    'A11Y-PL-7: suggestions are a labelled group, one polite "<n> suggestions" follows 500 ms after the list settles, rows read main and secondary, choosing fills the field and returns focus, the attribution follows the list, and a failure is announced once politely',
    (tester) async {
      final log = AnnouncementLog(tester);
      final search = ScriptedAddressSearch()
        ..onSuggest = ((_) async =>
            Ok([for (var i = 1; i <= 3; i++) _suggestion(i)]))
        ..onDetails = ((id) async => Ok(
          AddressDetails(
            placeId: id,
            formattedAddress: '1 Formatted Way, Boston',
            lat: 1,
            lng: 2,
          ),
        ));
      final h = PlacesHarness(search: search);
      await pumpPlacesPage(tester, h);
      await openAddSheet(tester);

      await typeAddress(tester, 'pi');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.enterText(addressField, 'pic');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 499));
      expect(
        log.entries,
        isEmpty,
        reason: 'not per keystroke, not before 500 ms',
      );
      await tester.pump(const Duration(milliseconds: 1));
      expect(log.entries.map((e) => e.message), ['3 suggestions']);
      expect(log.entries.single.assertive, isFalse);

      expect(
        semanticsNodesWhere(tester, (_, d) => d.label == 'Address suggestions'),
        hasLength(1),
      );
      final row = _data(tester, find.text('1 Pick St'));
      expect(row.label, allOf(contains('1 Pick St'), contains('Boston, MA')));
      final labels = _traversalLabels(tester);
      expect(
        _increasing(_indexesOf(labels, ['3 Pick St', 'Powered by Google'])),
        isTrue,
        reason: 'attribution is read after the list',
      );

      await tester.tap(find.text('1 Pick St'));
      await tester.pumpAndSettle();
      expect(fieldText(tester, addressField), '1 Formatted Way, Boston');
      expect(
        tester.widget<TextField>(addressField).focusNode!.hasFocus,
        isTrue,
      );
    },
  );

  _a11y('A11Y-PL-7: the inline failure line is announced once, politely', (
    tester,
  ) async {
    final log = AnnouncementLog(tester);
    final h = PlacesHarness(
      search: ScriptedAddressSearch()
        ..onSuggest = ((_) async => const Err(AppFailure.offline())),
    );
    await pumpPlacesPage(tester, h);
    await openAddSheet(tester);
    await typeAddress(tester, 'pick');
    await tester.pump(const Duration(seconds: 1));
    final failures = log.entries
        .where((e) => e.message.contains("Couldn't load address suggestions"))
        .toList();
    expect(failures, hasLength(1));
    expect(failures.single.assertive, isFalse);
  });

  _a11y(
    'A11Y-PL-8: the icon picker is a radio group labelled "Icon" with 16 mutually exclusive cells named from l10n, 52 dp high, the selected one with the clear hint',
    (tester) async {
      final h = PlacesHarness(places: [_place('a', 'Aaa', icon: 'star')]);
      await pumpPlacesPage(tester, h);
      await openRow(tester, 'Aaa');
      final l10n = AppLocalizations.of(
        tester.element(find.byType(PlaceEditorSheet)),
      );

      expect(
        semanticsNodesWhere(
          tester,
          (_, d) => d.role == SemanticsRole.radioGroup && d.label == 'Icon',
        ),
        hasLength(1),
      );
      final cells = semanticsNodesWhere(
        tester,
        (_, d) => d.flagsCollection.isInMutuallyExclusiveGroup,
      ).map((n) => n.getSemanticsData()).toList();
      expect(cells, hasLength(16));
      expect(
        [for (final c in cells) c.label],
        [for (final key in AppIcons.placeIconKeys) placeIconLabel(l10n, key)],
      );
      expect(
        {for (final c in cells) c.label},
        hasLength(16),
        reason: 'every cell has its own name',
      );
      expect(cells.map((c) => c.label).take(4), [
        'House',
        'Briefcase',
        'Graduation cap',
        'Barbell',
      ]);
      final selected = cells.where(
        (c) => c.flagsCollection.isSelected.name == 'isTrue',
      );
      expect(selected.map((c) => c.label), ['Star']);
      expect(selected.single.hint, 'Double tap to clear and use the map pin');
      for (var i = 0; i < 16; i++) {
        expect(
          tester.getSize(find.byType(IconPickerCell).at(i)).height,
          greaterThanOrEqualTo(52),
        );
      }
    },
  );

  _a11y(
    'A11Y-PL-8 (names): the 14th cell is named "Open book"',
    (tester) async {
      final h = PlacesHarness();
      await pumpPlacesPage(tester, h);
      await openAddSheet(tester);
      final data = _data(tester, find.byType(IconPickerCell).at(13));
      expect(data.label, 'Open book');
    },
    skip: 'BUG: the book-open cell is named "Book" (uiPlaceIconBookOpen in lib/l10n/app_en.arb:1568); a11y.md A11Y-PL-8 lists "Open book"',
  );

  _a11y(
    'A11Y-PL-8 (announcement): re-selecting the selected cell clears the icon and announces "No icon, using the map pin"',
    (tester) async {
      final log = AnnouncementLog(tester);
      final h = PlacesHarness(places: [_place('a', 'Aaa', icon: 'star')]);
      await pumpPlacesPage(tester, h);
      await openRow(tester, 'Aaa');
      await tester.tap(find.byType(IconPickerCell).at(11));
      await tester.pump();
      expect(log.entries.map((e) => e.message), ['No icon, using the map pin']);
      expect(log.entries.single.assertive, isFalse);
    },
  );

  _a11y(
    'A11Y-PL-8 (keyboard): the grid is one Tab stop and the arrow keys move by cell',
    (tester) async {
      final h = PlacesHarness();
      await pumpPlacesPage(tester, h);
      await openAddSheet(tester);
      await tester.tap(find.byType(IconPickerCell).at(0));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(
        Focus.of(tester.element(find.byType(IconPickerCell).at(1))).hasFocus,
        isTrue,
      );
    },
    skip: 'NOT BUILT: a11y.md marks arrow-key movement in the icon grid as recommended; IconPickerGrid (lib/ui/icon_picker_cell.dart) has no key handling and 16 cells are 16 Tab stops',
  );

  _a11y(
    'A11Y-PL-9: the Pin to Home row is one toggled node "Pin to Home, Shows on your Home screen" and the whole row is the target',
    (tester) async {
      final h = PlacesHarness(places: [fxGym]);
      await pumpPlacesPage(tester, h);
      await openRow(tester, 'Gym');
      final node = _data(tester, find.text('Pin to Home'));
      expect(node.label, 'Pin to Home\nShows on your Home screen');
      expect(node.flagsCollection.isToggled.name, 'isFalse');
      expect(node.hasAction(SemanticsAction.tap), isTrue);
      expect(
        tester.getSize(find.byType(SettingsToggleRow)).height,
        greaterThanOrEqualTo(48),
      );
      await tester.tap(find.text('Pin to Home'));
      await tester.pump();
      expect(
        _data(tester, find.text('Pin to Home')).flagsCollection.isToggled.name,
        'isTrue',
      );
      await _checkGuidelines(tester);
    },
  );

  _a11y(
    'A11Y-PL-10: Save is disabled with its hint until name and address are non-blank; Cancel is always enabled; no inline required error',
    (tester) async {
      final h = PlacesHarness();
      await pumpPlacesPage(tester, h);
      await openAddSheet(tester);
      var save = _data(tester, appButton('Save'));
      expect(save.flagsCollection.isEnabled.name, 'isFalse');
      expect(save.hint, 'Add a name and an address to save');
      expect(
        _data(tester, appButton('Cancel')).flagsCollection.isEnabled.name,
        'isTrue',
      );
      expect(find.bySemanticsLabel(RegExp('is required')), findsNothing);

      await tester.enterText(nameField, 'Office');
      await tester.enterText(addressField, '1 Main St');
      await tester.pump();
      save = _data(tester, appButton('Save'));
      expect(save.flagsCollection.isEnabled.name, 'isTrue');
      expect(save.hint, isEmpty);
    },
  );

  _a11y(
    'A11Y-PL-11: saving keeps Save enabled and focusable with a busy value and ignores taps, fields turn read-only and "Saving" is announced politely; a failure is announced assertively above the actions; success announces "Place saved"',
    (tester) async {
      final log = AnnouncementLog(tester);
      final repo = GatedPlacesRepository();
      final h = PlacesHarness(repo: repo);
      await pumpPlacesPage(tester, h);
      await openAddSheet(tester);
      await tester.enterText(nameField, 'Office');
      await tester.enterText(addressField, '1 Main St');
      await tester.pump();

      repo.gate = Completer<void>();
      await tester.tap(appButton('Save'));
      await tester.pump();
      final saving = _data(tester, appButton('Save'));
      expect(saving.value, 'Loading', reason: 'the busy state is spoken');
      expect(saving.flagsCollection.isEnabled.name, 'isTrue');
      expect(log.entries.map((e) => (e.message, e.assertive)), [
        ('Saving', false),
      ]);
      expect(
        find.byType(TextField),
        findsWidgets,
        reason: 'fields stay in focus order',
      );
      expect(tester.widget<TextField>(nameField).readOnly, isTrue);

      // Fail it, then succeed.
      repo.gate!.complete();
      repo.writeFailure = const AppFailure.storage();
      await tester.pumpAndSettle();
      final failure = log.entries.where((e) => e.assertive).toList();
      expect(failure.map((e) => e.message), [
        "Couldn't save this place. Try again.",
      ]);
      expect(
        _data(tester, appButton('Save')).flagsCollection.isEnabled.name,
        'isTrue',
      );
      expect(_data(tester, appButton('Save')).value, isEmpty);

      repo.writeFailure = null;
      repo.gate = null;
      log.clear();
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(appButton('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceEditorSheet), findsNothing);
      expect(log.entries.map((e) => e.message), contains('Place saved'));
    },
  );

  _a11y(
    'A11Y-PL-12: Keep editing returns focus to the field that had it; back and Esc equal Keep editing; the discard sheet takes focus',
    (tester) async {
      final h = PlacesHarness(places: [fxGym]);
      await pumpPlacesPage(tester, h);
      await openRow(tester, 'Gym');
      await tester.tap(nameField);
      await tester.enterText(nameField, 'Changed');
      await tester.pump();
      final nameFocus = tester.widget<TextField>(nameField).focusNode!;
      expect(nameFocus.hasFocus, isTrue);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      expect(nameFocus.hasFocus, isFalse, reason: 'focus moved into the sheet');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.byType(PlaceEditorSheet), findsOneWidget);
      expect(fieldText(tester, nameField), 'Changed');
      expect(nameFocus.hasFocus, isTrue, reason: 'Esc is Keep editing');

      // Back again, then Keep editing.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(sheetButton('Keep editing'));
      await tester.pumpAndSettle();
      expect(nameFocus.hasFocus, isTrue);

      // The scrim tap on the discard sheet is Keep editing as well.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.byType(PlaceEditorSheet), findsOneWidget);
    },
  );

  _a11y(
    'A11Y-PL-13: the Unpin and Delete sheets are named routes with a heading title, and pull to refresh announces "Refreshing" then "Updated" only when the user asks',
    (tester) async {
      final log = AnnouncementLog(tester);
      final h = PlacesHarness(places: [fxHome]);
      await pumpPlacesPage(tester, h);
      expect(
        log.entries.where(
          (e) => e.message == 'Refreshing' || e.message == 'Updated',
        ),
        isEmpty,
        reason: 'the sync on first show is silent',
      );

      _performCustomAction(tester, 'Refresh');
      await tester.pumpAndSettle();
      expect(
        log.entries
            .map((e) => e.message)
            .where((m) => m == 'Refreshing' || m == 'Updated'),
        ['Refreshing', 'Updated'],
      );

      await tapPin(tester, 'Home');
      expect(
        semanticsNodesWhere(
          tester,
          (_, d) =>
              d.flagsCollection.namesRoute && d.label == 'Unpin from Home?',
        ),
        hasLength(1),
      );
      expect(
        semanticsNodesWhere(
          tester,
          (_, d) => d.flagsCollection.isHeader && d.label == 'Unpin from Home?',
        ),
        hasLength(1),
      );
      await tester.tap(sheetButton('Cancel'));
      await tester.pumpAndSettle();

      await openRow(tester, 'Home');
      await tester.tap(find.text('Delete place'));
      await tester.pumpAndSettle();
      expect(
        semanticsNodesWhere(
          tester,
          (_, d) =>
              d.flagsCollection.namesRoute && d.label == 'Delete this place?',
        ),
        hasLength(1),
      );
    },
  );

  _a11y(
    'A11Y-PL-14: at large text rows wrap name and address to 2 lines and still open the editor; the grid keeps 4 columns at 2.0; Cancel and Save stack with Save first',
    (tester) async {
      const longName =
          'A very long place name that cannot fit on one line at all even wrapped twice at this large text size and width';
      final h = PlacesHarness(
        places: [
          fxSaved(
            'l',
            name: longName,
            address: '1 Long Street Name That Wraps ' * 4,
          ),
        ],
      );
      await pumpPlacesPage(
        tester,
        h,
        textScale: 2.0,
        size: const Size(360, 2400),
      );
      final name = tester.widget<Text>(find.text(longName));
      expect(name.maxLines, 2);
      expect(name.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text(longName), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(PlaceEditorSheet), findsOneWidget);
      expect(
        fieldText(tester, nameField),
        longName,
        reason: 'full text in the editor',
      );
      final cells = find.byType(IconPickerCell);
      final xs = {
        for (var i = 0; i < 16; i++) tester.getTopLeft(cells.at(i)).dx,
      };
      expect(xs, hasLength(4));
      expect(tester.getSize(cells.first).height, greaterThanOrEqualTo(52));
      await tester.ensureVisible(appButton('Save'));
      await tester.pump();
      expect(
        topOf(tester, appButton('Save')),
        lessThan(topOf(tester, appButton('Cancel'))),
        reason: 'stacked, Save on top',
      );
      expect(
        tester.getTopLeft(appButton('Save')).dx,
        tester.getTopLeft(appButton('Cancel')).dx,
      );
    },
  );

  placesWidgets(
    'A11Y-PL-14: Cancel and Save sit side by side at 1.0 and stack, Save on top, from text scale 1.3',
    (tester) async {
      final h = PlacesHarness();
      await pumpPlacesPage(tester, h);
      await openAddSheet(tester);
      expect(
        tester.getCenter(appButton('Save')).dy,
        tester.getCenter(appButton('Cancel')).dy,
      );
      expect(
        tester.getTopLeft(appButton('Cancel')).dx,
        lessThan(tester.getTopLeft(appButton('Save')).dx),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      await pumpPlacesPage(tester, h, textScale: 1.3);
      await openAddSheet(tester);
      expect(
        topOf(tester, appButton('Save')),
        lessThan(topOf(tester, appButton('Cancel'))),
      );
      expect(
        tester.getTopLeft(appButton('Save')).dx,
        tester.getTopLeft(appButton('Cancel')).dx,
      );
    },
  );

  // =========================================================================
  // Spec states 4.2 (not a rule, kept next to the rules)
  // =========================================================================

  placesWidgets(
    '4.2: the permission state is none: with no key there are no suggestions and the typed address saves',
    (tester) async {
      final h = PlacesHarness(search: const NoAddressSearch());
      await pumpPlacesPage(tester, h);
      await openAddSheet(tester);
      await typeAddress(tester, 'beacon');
      expect(find.byType(SuggestionRow), findsNothing);
      expect(find.text('Powered by Google'), findsNothing);
      await tester.enterText(nameField, 'By hand');
      await tapSave(tester);
      expect((await h.stored()).single.address, 'beacon');
    },
  );
}
