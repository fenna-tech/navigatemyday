// Home pinned places row and pick-a-place sheet: V-HOME-3, V-HOME-4,
// V-HOME-5, V-HOME-16 and V-HOME-18 (pill semantics), with A11Y-HOME-3 and
// A11Y-HOME-4 (docs/design/v2/spec.md, docs/design/v2/a11y.md).
//
// Pins come from the fake places repository (`FakePlacesRepository.pins`),
// the same source `placePinsRepositoryForFlavor` hands the app in tests.
// Toasts and routing need the whole app, so the flow tests use `pumpAppAt`;
// the layout tests pump Home alone.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/maps/maps_app_preference.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/home/widgets/home_pinned_row_slot.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/places/widgets/place_editor_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/app_toast.dart';
import 'package:navigatemyday/ui/place_pill.dart';
import 'package:navigatemyday/ui/place_row.dart';

import '../../fixtures/home_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../support/app_harness.dart';
import '../../ui/support/semantics_probe.dart';

final _l10n = lookupAppLocalizations(const Locale('en'));

/// A places repository whose first emission never arrives (still loading).
class _NeverLoadedPlaces extends FakePlacesRepository {
  _NeverLoadedPlaces() : super(clock: FixedClock(fxPlacesNow));

  @override
  Stream<Result<List<SavedPlace>, AppFailure>> watchAll() =>
      StreamController<Result<List<SavedPlace>, AppFailure>>().stream;
}

SavedPlace _place(
  String id,
  String name, {
  int? pin,
  String? address,
  String? icon,
}) => SavedPlace(
  id: id,
  name: name,
  address: address ?? '1 $name St',
  pinOrder: pin,
  icon: icon,
  createdAt: fxPlacesNow,
  updatedAt: fxPlacesNow,
);

FakePlacesRepository _repo(List<SavedPlace> places) =>
    FakePlacesRepository(seed: places, clock: FixedClock(fxPlacesNow));

HomeHarness _harness(
  List<SavedPlace> places, {
  FakeGroupsRepository? groups,
  FakePlacesRepository? repo,
}) => HomeHarness(
  places: repo ?? _repo(places),
  groups: groups ?? FakeGroupsRepository.empty(),
);

Finder _slot() => find.byType(HomePinnedRowSlot);

Finder _pills() =>
    find.descendant(of: _slot(), matching: find.byType(PlacePill));

Finder _addPin() =>
    find.descendant(of: _slot(), matching: find.byType(AddPinPill));

Finder _pill(String name) => find.descendant(
  of: _slot(),
  matching: find.widgetWithText(PlacePill, name),
);

List<String> _pillNames(WidgetTester tester) => [
  for (final pill in tester.widgetList<PlacePill>(_pills())) pill.label,
];

/// Loads the shared places into the Groups state (Home alone does not run the
/// Groups sync; the shell does).
Future<void> _syncGroups(WidgetTester tester, HomeHarness h) async {
  await h.container.read(groupsNotifierProvider.notifier).syncAll();
  await tester.pumpAndSettle();
}

/// Taps "+ Pin" and waits for the sheet.
Future<void> _openPickSheet(WidgetTester tester) async {
  await tester.tap(_addPin());
  await tester.pumpAndSettle();
}

/// A button inside the open sheet (the Places tab behind it can have the same
/// label).
Finder _sheetButton(String label) => find.descendant(
  of: find.byType(BottomSheet),
  matching: find.widgetWithText(AppButton, label),
);

/// "Open in <app>" on the Starting directions sheet, for the app the test
/// platform resolves to.
Finder _openButton() => find.byWidgetPredicate(
  (w) =>
      w is AppButton &&
      w.label ==
          _l10n.directionsOpenIn(
            _l10n.mapsAppLabel(
              MapsAppPreference.platformDefault(defaultTargetPlatform),
            ),
          ),
);

Finder _sheetRows() => find.byType(PlaceRow);

void main() {
  group('V-HOME-3: pinned row content', () {
    testWidgets('V-HOME-3: pins show in pinOrder ascending, private and '
        'shared together, then "+ Pin" last', (tester) async {
      final groups = FakeGroupsRepository.empty();
      final group = await fxAddGroup(
        groups,
        'Family',
        places: [(id: 'sp', name: 'Shared Park', address: '9 Park Ave')],
      );
      final repo = _repo([
        _place('c', 'Charlie', pin: 4),
        _place('a', 'Alpha', pin: 1),
        _place('b', 'Bravo', pin: 3),
        _place('free', 'Unpinned'),
      ]);
      repo.pins.seedPin('sp', 2, groupId: group.id);
      final h = _harness(const [], groups: groups, repo: repo);
      await pumpHome(tester, h);
      await _syncGroups(tester, h);

      expect(_pillNames(tester), ['Alpha', 'Shared Park', 'Bravo', 'Charlie']);
      expect(_pill('Unpinned'), findsNothing);
      final lastPill = tester.getTopLeft(_pill('Charlie')).dx;
      expect(tester.getTopLeft(_addPin()).dx, greaterThan(lastPill));
    });

    testWidgets('V-HOME-3: with the same pinOrder the pills tie-break by id', (
      tester,
    ) async {
      final repo = _repo([_place('b', 'Zed', pin: 1), _place('a', 'Yan')]);
      repo.pins.seedPin('a', 1);
      final h = _harness(const [], repo: repo);
      await pumpHome(tester, h);

      expect(_pillNames(tester), ['Yan', 'Zed']);
    });

    testWidgets('V-HOME-3: a pill shows the place name and a place without '
        'an address is hidden (V-HOME-4)', (tester) async {
      final repo = _repo([
        _place('a', 'Alpha', pin: 1),
        _place('blank', 'Blank', pin: 2, address: '   '),
      ]);
      final h = _harness(const [], repo: repo);
      await pumpHome(tester, h);

      expect(_pillNames(tester), ['Alpha']);
      expect(find.text('Blank'), findsNothing);
    });

    testWidgets('V-HOME-3 / V-HOME-5: with zero pins the row is only '
        '"+ Pin"', (tester) async {
      final h = _harness([_place('a', 'Alpha'), _place('b', 'Bravo')]);
      await pumpHome(tester, h);

      expect(_pills(), findsNothing);
      expect(_addPin(), findsOneWidget);
      expect(
        find.descendant(of: _slot(), matching: find.text(_l10n.uiAddPin)),
        findsOneWidget,
      );
    });

    testWidgets('V-HOME-3: tapping a pill opens directions to that place', (
      tester,
    ) async {
      final h = _harness([
        _place('a', 'Alpha', pin: 1, address: '5 Alpha Rd'),
        _place('b', 'Bravo', pin: 2, address: '6 Bravo Rd'),
      ]);
      await pumpHome(tester, h);

      await tester.tap(_pill('Bravo'));
      await tester.pumpAndSettle();
      await tester.tap(_openButton());
      await tester.pumpAndSettle();

      expect(h.maps.calls.map((c) => c.address), ['6 Bravo Rd']);
    });
  });

  group('V-HOME-4: derived from pinnedPlacesProvider', () {
    testWidgets('V-HOME-4: a pill goes at once when its group is deleted', (
      tester,
    ) async {
      final groups = FakeGroupsRepository.empty();
      final group = await fxAddGroup(
        groups,
        'Family',
        places: [(id: 'sp', name: 'Shared Park', address: '9 Park Ave')],
      );
      final repo = _repo([_place('a', 'Alpha', pin: 1)]);
      repo.pins.seedPin('sp', 2, groupId: group.id);
      final h = _harness(const [], groups: groups, repo: repo);
      await pumpHome(tester, h);
      await _syncGroups(tester, h);
      expect(_pillNames(tester), ['Alpha', 'Shared Park']);

      await h.container
          .read(groupsNotifierProvider.notifier)
          .deleteGroup(group.id);
      await tester.pumpAndSettle();

      expect(_pillNames(tester), ['Alpha']);
      expect(repo.pins.orderOf('sp'), isNull);
    });

    testWidgets('V-HOME-4: a pill goes when its place is deleted and one '
        'appears when a place is pinned elsewhere', (tester) async {
      final repo = _repo([_place('a', 'Alpha', pin: 1), _place('b', 'Bravo')]);
      final h = _harness(const [], repo: repo);
      await pumpHome(tester, h);
      expect(_pillNames(tester), ['Alpha']);

      await repo.pins.pin('b');
      await tester.pumpAndSettle();
      expect(_pillNames(tester), ['Alpha', 'Bravo']);

      await repo.delete('a');
      await tester.pumpAndSettle();
      expect(_pillNames(tester), ['Bravo']);
    });
  });

  group('V-HOME-3 / V-HOME-16: layout', () {
    List<SavedPlace> many() => [
      for (var i = 1; i <= 6; i++) _place('p$i', 'Place number $i', pin: i),
    ];

    testWidgets('V-HOME-3: the row scrolls horizontally and the next pill '
        'peeks at the screen edge', (tester) async {
      final h = _harness(many());
      await pumpHome(tester, h, size: const Size(320, 800));

      final scroll = find.descendant(
        of: _slot(),
        matching: find.byWidgetPredicate(
          (w) =>
              w is SingleChildScrollView &&
              w.scrollDirection == Axis.horizontal,
        ),
      );
      expect(scroll, findsOneWidget);
      expect(
        find.descendant(of: _slot(), matching: find.byType(Wrap)),
        findsNothing,
      );

      final peeking = [
        for (final pill
            in tester.widgetList(_pills()).map((w) => find.byWidget(w)))
          if (tester.getRect(pill).left < 320 &&
              tester.getRect(pill).right > 320)
            pill,
      ];
      expect(peeking, hasLength(1), reason: 'one pill is cut by the edge');
      final visibleEdge = 320 - tester.getRect(peeking.single).left;
      expect(visibleEdge, greaterThan(8), reason: 'enough of it to see');

      final position = tester
          .state<ScrollableState>(
            find.descendant(of: scroll, matching: find.byType(Scrollable)),
          )
          .position;
      expect(position.maxScrollExtent, greaterThan(0));
    });

    testWidgets('V-HOME-3 / A11Y-HOME-3: a pill is 44 visual and 48 hit '
        'high', (tester) async {
      final h = _harness([_place('a', 'Alpha', pin: 1)]);
      await pumpHome(tester, h);

      final hit = find
          .ancestor(of: _pill('Alpha'), matching: find.byType(ConstrainedBox))
          .first;
      expect(tester.getSize(hit).height, greaterThanOrEqualTo(48));
      final visual = find.descendant(
        of: _pill('Alpha'),
        matching: find.byType(DecoratedBox),
      );
      expect(tester.getSize(visual.first).height, greaterThanOrEqualTo(44));
      expect(tester.getSize(_addPin()).height, greaterThanOrEqualTo(48));
    });

    testWidgets('A11Y-HOME-3: the row meets the tap target, label and '
        'contrast guidelines at 320 dp and at a large text scale', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final h = _harness(many());
      await pumpHome(tester, h, size: const Size(320, 800));

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await pumpHome(tester, h, size: const Size(320, 1400), textScale: 2.0);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('V-HOME-16: below 2.0 the row stays one scrolling row; at '
        '2.0 it wraps and every pill and "+ Pin" is visible on 320 dp', (
      tester,
    ) async {
      final h = _harness(many());

      await pumpHome(tester, h, size: const Size(320, 1600), textScale: 1.99);
      expect(
        find.descendant(of: _slot(), matching: find.byType(Wrap)),
        findsNothing,
      );

      await pumpHome(tester, h, size: const Size(320, 1600), textScale: 2.0);
      final wrap = find.descendant(of: _slot(), matching: find.byType(Wrap));
      expect(wrap, findsOneWidget);
      expect(
        find.descendant(
          of: _slot(),
          matching: find.byWidgetPredicate(
            (w) =>
                w is SingleChildScrollView &&
                w.scrollDirection == Axis.horizontal,
          ),
        ),
        findsNothing,
      );
      expect(_pills(), findsNWidgets(6));
      for (final finder in [
        ..._pills().evaluate().map((e) => find.byWidget(e.widget)),
        _addPin(),
      ]) {
        final rect = tester.getRect(finder);
        expect(rect.left, greaterThanOrEqualTo(0), reason: '$finder');
        expect(rect.right, lessThanOrEqualTo(320), reason: '$finder');
        expect(rect.top, greaterThanOrEqualTo(0));
      }
      expect(
        tester.getRect(wrap).height,
        greaterThan(tester.getSize(_addPin()).height * 2),
        reason: 'several lines',
      );
    });

    testWidgets('V-HOME-16: a pill label wraps to two lines at 1.3 and '
        'nothing overflows', (tester) async {
      final h = _harness([
        _place('a', 'A very long place name that needs two lines', pin: 1),
      ]);
      await pumpHome(tester, h, size: const Size(320, 800), textScale: 1.3);

      expect(tester.takeException(), isNull);
      final text = find.descendant(
        of: _pill('A very long place name that needs two lines'),
        matching: find.byType(Text),
      );
      expect(text, findsOneWidget);
      expect(tester.getSize(text).height, greaterThan(20 * 1.3));
    });
  });

  group('V-HOME-18 / A11Y-HOME-4: pill semantics', () {
    testWidgets('V-HOME-18: each pill is a button "<name>, directions" and '
        '"+ Pin" reads "Pin a place to Home"', (tester) async {
      final handle = tester.ensureSemantics();
      final h = _harness([
        _place('a', 'Alpha', pin: 1),
        _place('b', 'Bravo', pin: 2),
      ]);
      await pumpHome(tester, h);

      for (final label in [
        'Alpha, directions',
        'Bravo, directions',
        _l10n.homePinAddSemantics,
      ]) {
        final nodes = semanticsNodesWhere(
          tester,
          (_, data) => data.label == label,
        );
        expect(nodes, hasLength(1), reason: label);
        final data = nodes.single.getSemanticsData();
        expect(data.flagsCollection.isButton, isTrue, reason: label);
        expect(data.hasAction(SemanticsAction.tap), isTrue, reason: label);
      }
      expect(_l10n.homePinAddSemantics, 'Pin a place to Home');
      // The visible text is not read a second time.
      expect(
        semanticsNodesWhere(tester, (_, data) => data.label == 'Alpha'),
        isEmpty,
      );
      handle.dispose();
    });

    testWidgets('A11Y-HOME-4: a scrolling row exposes scroll actions to '
        'assistive tech', (tester) async {
      final handle = tester.ensureSemantics();
      final h = _harness([
        for (var i = 1; i <= 6; i++) _place('p$i', 'Place number $i', pin: i),
      ]);
      await pumpHome(tester, h, size: const Size(320, 800));

      final scrollable = semanticsNodesWhere(
        tester,
        (_, data) =>
            data.hasAction(SemanticsAction.scrollLeft) ||
            data.hasAction(SemanticsAction.scrollRight),
      );
      expect(scrollable, isNotEmpty);
      handle.dispose();
    });
  });

  group('V-HOME-5: pick-a-place sheet', () {
    testWidgets('V-HOME-5: the sheet lists unpinned places A to Z with name '
        'and address, not the pinned ones', (tester) async {
      final h = _harness([
        _place('p', 'Pharmacy', pin: 1),
        _place('z', 'Zoo'),
        _place('a', 'airport', address: '3 Air Rd'),
        _place('m', 'Museum'),
      ]);
      await pumpHome(tester, h);
      await _openPickSheet(tester);

      expect(find.text(_l10n.homePinSheetTitle), findsOneWidget);
      final rows = tester.widgetList<PlaceRow>(_sheetRows()).toList();
      expect([for (final r in rows) r.name], ['airport', 'Museum', 'Zoo']);
      expect(find.text('3 Air Rd'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Pharmacy'),
        ),
        findsNothing,
      );
    });

    testWidgets('V-HOME-5: picking pins at the end, closes the sheet, shows '
        '"Pinned to Home" and puts focus back on "+ Pin"', (tester) async {
      final repo = _repo([
        _place('a', 'Alpha', pin: 1),
        _place('b', 'Bravo', pin: 5),
        _place('g', 'Gym'),
      ]);
      final h = _harness(const [], repo: repo);
      await pumpAppAt(tester, h.container);
      expect(_pillNames(tester), ['Alpha', 'Bravo']);

      await _openPickSheet(tester);
      await tester.tap(find.widgetWithText(PlaceRow, 'Gym'));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing, reason: 'sheet closed');
      expect(_pillNames(tester), ['Alpha', 'Bravo', 'Gym']);
      expect(repo.pins.orderOf('g'), 6, reason: 'max + 1');
      expect(find.text(_l10n.placesPinnedToast), findsOneWidget);
      expect(find.byType(AppToast), findsOneWidget);
      final focus = tester.widget<AddPinPill>(_addPin()).focusNode!;
      expect(focus.hasPrimaryFocus, isTrue, reason: 'focus is on "+ Pin"');
      await tester.pump(const Duration(seconds: 10));
    });

    testWidgets('V-HOME-5: cancelling closes the sheet without pinning and '
        'returns focus to "+ Pin"', (tester) async {
      final repo = _repo([_place('g', 'Gym')]);
      final h = _harness(const [], repo: repo);
      await pumpAppAt(tester, h.container);

      await _openPickSheet(tester);
      await tester.tap(
        find.ancestor(
          of: find.text(_l10n.commonCancel),
          matching: find.byType(AppPressable),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
      expect(repo.pins.current, isEmpty);
      expect(find.byType(AppToast), findsNothing);
      final focus = tester.widget<AddPinPill>(_addPin()).focusNode!;
      expect(focus.hasPrimaryFocus, isTrue);
    });

    testWidgets('V-HOME-5: when pinning fails the sheet stays open and the '
        'error toast shows', (tester) async {
      final repo = _repo([_place('g', 'Gym')]);
      final h = _harness(const [], repo: repo);
      await pumpAppAt(tester, h.container);

      await _openPickSheet(tester);
      repo.pins.writeFailure = const AppFailure.unknown();
      await tester.tap(find.widgetWithText(PlaceRow, 'Gym'));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget, reason: 'still open');
      expect(find.widgetWithText(PlaceRow, 'Gym'), findsOneWidget);
      expect(find.text(_l10n.placesPinFailed), findsOneWidget);
      expect(find.text(_l10n.placesPinnedToast), findsNothing);
      expect(_pills(), findsNothing);
      await tester.pump(const Duration(seconds: 10));
    });

    testWidgets('V-HOME-5: a failing maps launch from a pill shows the '
        'error toast', (tester) async {
      final h = _harness([_place('a', 'Alpha', pin: 1)]);
      h.maps.result = false;
      await pumpAppAt(tester, h.container);

      await tester.tap(_pill('Alpha'));
      await tester.pumpAndSettle();
      await tester.tap(_openButton());
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsNothing);
      expect(
        h.container.read(toastControllerProvider).current?.text,
        _l10n.mapsOpenFailed,
      );
      h.container.read(toastControllerProvider).clear();
      await tester.pump(const Duration(seconds: 10));
    });

    Future<void> addPlaceFromEmptySheet(
      WidgetTester tester, {
      required bool placesVisitedBefore,
    }) async {
      final h = _harness([_place('a', 'Alpha', pin: 1)]);
      await pumpAppAt(tester, h.container);
      if (placesVisitedBefore) {
        await tapPill(tester, 'Places');
        await tapPill(tester, 'Home');
      }
      expect(currentLocation(h.container), '/home');

      await _openPickSheet(tester);
      expect(find.text(_l10n.homePinEmptyTitle), findsOneWidget);
      expect(find.text(_l10n.homePinEmptyBody), findsOneWidget);
      expect(_sheetRows(), findsNothing);

      await tester.tap(_sheetButton(_l10n.placesAddAPlace));
      await tester.pumpAndSettle();

      expect(currentLocation(h.container), '/places');
      expect(find.byType(PlaceEditorSheet), findsOneWidget);
    }

    testWidgets('V-HOME-5: with nothing left to pin the sheet says so and '
        '"Add a place" goes to Places with the add editor open (Places '
        'already visited)', (tester) async {
      await addPlaceFromEmptySheet(tester, placesVisitedBefore: true);
    });

    testWidgets(
      'V-HOME-5: "Add a place" opens the add editor even when Places was '
      'never visited',
      (tester) async {
        await addPlaceFromEmptySheet(tester, placesVisitedBefore: false);
      },
    );

    testWidgets('V-HOME-5: with no places at all the empty sheet shows too', (
      tester,
    ) async {
      final h = _harness(const []);
      await pumpHome(tester, h);
      await _openPickSheet(tester);

      expect(find.text(_l10n.homePinEmptyTitle), findsOneWidget);
      expect(_sheetButton(_l10n.placesAddAPlace), findsOneWidget);
    });
  });

  group('V-HOME-5: pick sheet loading, error and ties', () {
    Future<void> openWithoutSettling(WidgetTester tester) async {
      await tester.tap(_addPin());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    testWidgets('V-HOME-5: while places load the sheet shows a labelled '
        'spinner, no rows and no empty message', (tester) async {
      final handle = tester.ensureSemantics();
      final h = _harness(const [], repo: _NeverLoadedPlaces());
      await pumpHome(tester, h, settle: false);
      await openWithoutSettling(tester);

      final sheet = find.byType(BottomSheet);
      expect(
        find.descendant(
          of: sheet,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(
        semanticsNodesWhere(tester, (_, d) => d.label == _l10n.uiLoading),
        isNotEmpty,
      );
      expect(_sheetRows(), findsNothing);
      expect(find.text(_l10n.homePinEmptyTitle), findsNothing);
      expect(find.text(_l10n.homePinSheetTitle), findsOneWidget);
      handle.dispose();
    });

    testWidgets('V-HOME-5: when places fail to load the sheet shows the one '
        'line failure message, not the empty state', (tester) async {
      final repo = _repo([_place('a', 'Alpha')]);
      repo.readFailure = const AppFailure.unknown();
      final h = _harness(const [], repo: repo);
      await pumpHome(tester, h);
      await _openPickSheet(tester);

      expect(find.text(_l10n.placesLoadFailed), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(_sheetRows(), findsNothing);
      expect(find.text(_l10n.homePinEmptyTitle), findsNothing);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.widgetWithText(AppButton, _l10n.commonCancel),
        ),
        findsOneWidget,
      );
    });

    testWidgets('V-HOME-5: places with the same name list by id', (
      tester,
    ) async {
      final h = _harness([
        _place('b', 'Cafe', address: '2 Second St'),
        _place('a', 'Cafe', address: '1 First St'),
        _place('c', 'Bar'),
      ]);
      await pumpHome(tester, h);
      await _openPickSheet(tester);

      expect(
        [for (final r in tester.widgetList<PlaceRow>(_sheetRows())) r.address],
        ['1 Bar St', '1 First St', '2 Second St'],
      );
    });
  });

  group('V-HOME-5: groups', () {
    testWidgets('V-HOME-5: an unpinned shared place is offered and pinning '
        'it adds its pill', (tester) async {
      final groups = FakeGroupsRepository.empty();
      await fxAddGroup(
        groups,
        'Family',
        places: [(id: 'sp', name: 'Shared Park', address: '9 Park Ave')],
      );
      final repo = _repo([_place('a', 'Alpha', pin: 1)]);
      final h = _harness(const [], groups: groups, repo: repo);
      await pumpAppAt(tester, h.container);
      await h.container.read(groupsNotifierProvider.notifier).syncAll();
      await tester.pumpAndSettle();

      await _openPickSheet(tester);
      await tester.tap(find.widgetWithText(PlaceRow, 'Shared Park'));
      await tester.pumpAndSettle();

      expect(_pillNames(tester), ['Alpha', 'Shared Park']);
      await tester.pump(const Duration(seconds: 10));
    });
  });
}
