// Rule tests for the Starting directions sheet and its hand-off (R10:
// V-DIR-1..11, A11Y-DIR-1..6) plus the V-SYS-8 source check
// (docs/design/v2/spec.md, docs/design/v2/a11y.md, a11y-audit.md section 3).
//
// Entry-point cases (S1..S3) pump the real Home page; the rest use the host of
// `directions_test_harness.dart`. Time is the test clock: `tester.pump` drives
// the 3 s sentence budget. No real TTS, geocoder, Maps or network.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_destination_announcer.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/directions/widgets/start_directions_sheet.dart';
import 'package:navigatemyday/features/home/home_page.dart';
import 'package:navigatemyday/features/home/widgets/home_mode_icon.dart';
import 'package:navigatemyday/features/home/widgets/home_pinned_row_slot.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/place_pill.dart';
import 'package:navigatemyday/ui/sheet_container.dart';

import '../../fixtures/home_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../ui/support/semantics_probe.dart';
import 'directions_test_harness.dart';

final AppLocalizations _l10n = lookupAppLocalizations(const Locale('en'));

/// The sentence the plain text rules give for [eventDestination] (the fake
/// geocoder finds nothing).
const String _dentistSentence = 'Heading to Dentist';

Finder _sheet() => find.byType(StartDirectionsSheet);

Finder _inSheet(Finder f) => find.descendant(of: _sheet(), matching: f);

Finder _pressable(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(AppPressable));

SavedPlace _place(String id, String name, {int? pin, String? address}) =>
    SavedPlace(
      id: id,
      name: name,
      address: address ?? '1 $name St',
      pinOrder: pin,
      createdAt: fxPlacesNow,
      updatedAt: fxPlacesNow,
    );

/// The spinner of the announce line (the Open button keeps a muted one for
/// its loading layout).
Finder _lineSpinner() => find.descendant(
  of: find
      .ancestor(
        of: find.text(_l10n.directionsPreparingAnnouncement),
        matching: find.byType(Row),
      )
      .first,
  matching: find.byType(CircularProgressIndicator),
);

/// Taps "Go" and lets the sheet enter without settling (the sentence spinner
/// animates for ever).
Future<void> _goWithoutSettling(WidgetTester t) async {
  await t.tap(find.text('Go'));
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
}

bool _openEnabled(WidgetTester t) =>
    t.widget<AppButton>(openButton()).onPressed != null;

List<SemanticsNode> _nodesLabelled(WidgetTester t, String label) =>
    semanticsNodesWhere(t, (_, data) => data.label == label);

void main() {
  group('Entry points open the sheet (V-DIR-1)', () {
    testWidgets('S1: the Home hero Directions opens the sheet for the first '
        'stop and launches nothing yet', (tester) async {
      final h = HomeHarness(events: threeStopsToday().take(2).toList());
      await pumpHome(tester, h);

      await tester.tap(_pressable(_l10n.homeDirections));
      await tester.pumpAndSettle();

      expect(find.text(_l10n.directionsSheetTitle), findsOneWidget);
      expect(_inSheet(find.text('Dentist Appointment')), findsOneWidget);
      expect(_inSheet(find.text('123 Main St, Suite 400')), findsOneWidget);
      expect(h.maps.calls, isEmpty);
    });

    testWidgets('S2: a pinned pill opens the sheet for that place with leave '
        'by Now', (tester) async {
      final repo = FakePlacesRepository(
        seed: [
          _place('a', 'Alpha', pin: 1, address: '5 Alpha Rd'),
          _place('b', 'Bravo', pin: 2, address: '6 Bravo Rd'),
        ],
        clock: FixedClock(fxPlacesNow),
      );
      final h = HomeHarness(places: repo);
      await pumpHome(tester, h);

      await tester.tap(
        find.descendant(
          of: find.byType(HomePinnedRowSlot),
          matching: find.widgetWithText(PlacePill, 'Bravo'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(_l10n.directionsSheetTitle), findsOneWidget);
      expect(_inSheet(find.text('Bravo')), findsOneWidget);
      expect(_inSheet(find.text('6 Bravo Rd')), findsOneWidget);
      expect(_inSheet(find.text(_l10n.directionsLeaveByLabel)), findsOneWidget);
      expect(_inSheet(find.text(_l10n.directionsLeaveByNow)), findsOneWidget);
      expect(_inSheet(find.text('Alpha')), findsNothing);
      expect(h.maps.calls, isEmpty);
    });

    testWidgets('S3: Directions in a later row detail closes the detail '
        'first; Cancel then leaves only Home', (tester) async {
      final h = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, h);
      await tester.tap(_pressable('Pharmacy Pickup'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.widgetWithText(AppButton, _l10n.homeStartDirections),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(_l10n.homeStartDirections), findsNothing);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text(_l10n.directionsSheetTitle), findsOneWidget);
      expect(_inSheet(find.text('Pharmacy Pickup')), findsOneWidget);
      expect(_inSheet(find.text('450 Oak Ave')), findsOneWidget);

      await tester.tap(cancelButton);
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(HomePage), findsOneWidget);
      expect(h.maps.calls, isEmpty);
    });
  });

  group('Sheet content (V-DIR-2, V-DIR-3)', () {
    directionsTest('S5: an event shows title, address, mode, ETA, leave by, '
        'the announce line and the Apple Maps button', (tester) async {
      await pumpDirectionsHost(
        tester,
        destination: eventDestination(),
        announce: true,
      );
      await openSheet(tester);

      expect(_inSheet(find.text('Dentist')), findsOneWidget);
      expect(_inSheet(find.text('1 Main St')), findsOneWidget);
      expect(_inSheet(find.text('Driving')), findsOneWidget);
      expect(_inSheet(find.text('18 min')), findsOneWidget);
      expect(_inSheet(find.text(_l10n.directionsLeaveByLabel)), findsOneWidget);
      expect(_inSheet(find.text('10:42 AM')), findsOneWidget);
      expect(
        _inSheet(find.textContaining('Announcing: $_dentistSentence')),
        findsOneWidget,
      );
      expect(openButton('Apple Maps'), findsOneWidget);
      expect(cancelButton, findsOneWidget);
    });

    directionsTest('S6: a place with Announce off has no announce line, '
        'shows Now and Open launches at once without the hand-off', (
      tester,
    ) async {
      final host = await pumpDirectionsHost(
        tester,
        destination: placeDestination(),
        platform: TargetPlatform.android,
      );
      await openSheet(tester);

      expect(find.textContaining('Announcing'), findsNothing);
      expect(find.text(_l10n.directionsPreparingAnnouncement), findsNothing);
      expect(_inSheet(find.text(_l10n.directionsLeaveByNow)), findsOneWidget);
      expect(openButton('Google Maps'), findsOneWidget);

      await tapOpen(tester, app: 'Google Maps');

      expect(handoff, findsNothing);
      await tester.pumpAndSettle();
      expect(sheetTitle, findsNothing);
      expect(handoff, findsNothing);
      expect(host.maps.calls, hasLength(1));
      expect(host.maps.calls.single.address, '9 Oak Ave');
      expect(host.maps.calls.single.mode, TravelMode.driving);
      expect(
        host.maps.apps.single,
        host.container.read(settingsNotifierProvider).mapsApp,
      );
    });

    testWidgets('S7: a leave-by time wins over Now when both are set', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: StartDirectionsSheet(
                title: 'Dentist',
                address: '1 Main St',
                modeLabel: 'Driving',
                modeIcon: homeModeIcon(TravelMode.driving),
                leaveByTime: '9:27 AM',
                leaveByNow: true,
                mapsAppName: 'Apple Maps',
                onOpen: () {},
                onCancel: () {},
              ),
            ),
          ),
        );

        expect(find.text('9:27 AM'), findsOneWidget);
        expect(find.text(_l10n.directionsLeaveByNow), findsNothing);
        expect(
          find.bySemanticsLabel('Mode Driving, Leave by 9:27 AM'),
          findsOneWidget,
        );
      } finally {
        handle.dispose();
      }
    });
  });

  group('Sentence timing (V-DIR-4)', () {
    directionsTest('S8: the line shows a spinner until 3 s, then the base '
        'sentence; Open is enabled throughout and a late geocode changes '
        'nothing', (tester) async {
      final geocoder = GatedAddressGeocoder();
      await pumpDirectionsHost(
        tester,
        destination: eventDestination(),
        announce: true,
        geocoder: geocoder,
      );
      await _goWithoutSettling(tester);

      expect(_lineSpinner(), findsOneWidget);
      expect(find.text(_l10n.directionsPreparingAnnouncement), findsOneWidget);
      expect(find.textContaining('Announcing'), findsNothing);
      expect(_openEnabled(tester), isTrue);

      await tester.pump(const Duration(milliseconds: 2400));
      expect(_lineSpinner(), findsOneWidget);
      expect(find.textContaining('Announcing'), findsNothing);
      expect(_openEnabled(tester), isTrue);

      await tester.pump(const Duration(milliseconds: 200));
      final line = find.textContaining('Announcing: $_dentistSentence');
      expect(line, findsOneWidget);
      expect(find.text(_l10n.directionsPreparingAnnouncement), findsNothing);
      expect(_openEnabled(tester), isTrue);
      final shown = tester.widget<Text>(line).data;

      geocoder.complete(
        const GeocodedAddress(
          streetNumber: '1',
          street: 'Main Street',
          city: 'Elsewhere',
          province: 'ZZ',
          country: 'Nowhere',
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.widget<Text>(line).data, shown);
      expect(find.textContaining('Elsewhere'), findsNothing);
    });

    directionsTest('S9: Open before the sentence is ready shows the '
        'hand-off, then speaks the built sentence once and opens Maps', (
      tester,
    ) async {
      final geocoder = GatedAddressGeocoder();
      final host = await pumpDirectionsHost(
        tester,
        destination: eventDestination(),
        announce: true,
        geocoder: geocoder,
      );
      await _goWithoutSettling(tester);
      await tester.pump(const Duration(milliseconds: 500));

      await tapOpen(tester);

      expect(handoff, findsOneWidget);
      expect(find.text('Opening Apple Maps…'), findsOneWidget);
      expect(cancelButton, findsOneWidget);
      expect(host.announcer.spoken, isEmpty);
      expect(host.maps.calls, isEmpty);

      geocoder.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(host.announcer.spoken, hasLength(1));
      expect(host.announcer.spoken.single, startsWith(_dentistSentence));
      expect(host.maps.calls, hasLength(1));
      await tester.pumpAndSettle();
      expect(handoff, findsNothing);
    });
  });

  group('Hand-off (V-DIR-5, V-DIR-6, V-DIR-8)', () {
    directionsTest('S10: the hand-off names the app, announces it once, '
        'Cancel is the first control and the end of the speech launches '
        'Maps', (tester) async {
      final log = AnnouncementLog(tester);
      final host = await pumpDirectionsHost(
        tester,
        destination: eventDestination(),
        announce: true,
        announcer: FakeDestinationAnnouncer(gated: true),
      );
      await openSheet(tester);
      await tapOpen(tester);

      expect(handoff, findsOneWidget);
      expect(find.text('Opening Apple Maps…'), findsOneWidget);
      expect(semanticsNodesLabelled(tester, 'Opening Apple Maps'), isNotEmpty);
      final announced = log.entries
          .where((e) => e.message == 'Opening Apple Maps')
          .toList();
      expect(announced, hasLength(1));
      expect(announced.single.assertive, isFalse);

      final route = semanticsNodesWhere(
        tester,
        (_, d) =>
            d.flagsCollection.scopesRoute &&
            d.flagsCollection.namesRoute &&
            d.label == 'Opening Apple Maps',
      );
      expect(route, hasLength(1));
      final first = tester.semantics
          .simulatedAccessibilityTraversal()
          .firstWhere((n) => n.getSemanticsData().flagsCollection.isButton);
      expect(first.getSemanticsData().label, 'Cancel');
      expect(first.rect.height, greaterThanOrEqualTo(48));
      expect(host.maps.calls, isEmpty);

      host.announcer.release();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(host.maps.calls, hasLength(1));
      await tester.pumpAndSettle();
      expect(handoff, findsNothing);
      expect(
        log.entries.where((e) => e.message == 'Opening Apple Maps'),
        hasLength(1),
      );
    });

    directionsTest('S11: Cancel on the hand-off stops speech, never '
        'launches and shows no toast; a later Open works', (tester) async {
      final host = await pumpDirectionsHost(
        tester,
        destination: eventDestination(),
        announce: true,
        announcer: FakeDestinationAnnouncer(gated: true),
      );
      await openSheet(tester);
      await tapOpen(tester);
      expect(handoff, findsOneWidget);

      await tapCancel(tester);

      expect(host.announcer.stopCount, 1);
      expect(host.maps.calls, isEmpty);
      expect(handoff, findsNothing);
      expect(find.text('Go'), findsOneWidget);
      expect(host.toasts.current, isNull);

      // The semantic dismiss action is Cancel too.
      await openSheet(tester);
      await tapOpen(tester);
      tester.semantics.performAction(
        find.semantics.byPredicate((node) {
          final data = node.getSemanticsData();
          return data.flagsCollection.namesRoute &&
              data.label == 'Opening Apple Maps';
        }),
        SemanticsAction.dismiss,
      );
      await tester.pumpAndSettle();
      expect(host.announcer.stopCount, 2);
      expect(host.maps.calls, isEmpty);
      expect(handoff, findsNothing);
      expect(host.toasts.current, isNull);

      host.announcer.gated = false;
      await openSheet(tester);
      await tapOpen(tester);
      await tester.pump(const Duration(milliseconds: 100));
      expect(host.maps.calls, hasLength(1));
      await tester.pumpAndSettle();
      expect(handoff, findsNothing);
    }, semantics: true);

    for (final failing in ['returns false', 'throws']) {
      directionsTest('S12: a launcher that $failing shows the error toast '
          'on the origin screen and no SnackBar', (tester) async {
        final host = await pumpDirectionsHost(
          tester,
          destination: eventDestination(),
          maps: failing == 'throws'
              ? ThrowingMapsLauncher()
              : FakeMapsLauncher(result: false),
        );
        await openSheet(tester);

        await tapOpen(tester);
        await tester.pumpAndSettle();

        expectErrorToast(tester);
        expect(host.toasts.current?.text, _l10n.mapsOpenFailed);
        expect(host.maps.calls, hasLength(1));
        expect(sheetTitle, findsNothing);
        expect(handoff, findsNothing);
        expect(find.text('Go'), findsOneWidget);
      });
    }
  });

  group('Dismissing the sheet (V-DIR-9)', () {
    final dismissals = <String, Future<void> Function(WidgetTester)>{
      'scrim': tapScrim,
      'Android back': pressBack,
      'Escape': (t) async {
        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await t.pumpAndSettle();
      },
    };
    for (final entry in dismissals.entries) {
      directionsTest('S13: ${entry.key} closes the sheet without speech, '
          'launch or hand-off', (tester) async {
        final host = await pumpDirectionsHost(
          tester,
          destination: eventDestination(),
          announce: true,
          announcer: FakeDestinationAnnouncer(gated: true),
        );
        await openSheet(tester);
        expect(sheetTitle, findsOneWidget);

        await entry.value(tester);

        expect(sheetTitle, findsNothing);
        expect(host.announcer.spoken, isEmpty);
        expect(host.announcer.stopCount, 0);
        expect(host.maps.calls, isEmpty);
        expect(handoff, findsNothing);
        expect(host.toasts.current, isNull);
      });
    }
  });

  group('Screen reader (V-DIR-10, V-DIR-11)', () {
    directionsTest('S14: with a screen reader the sentence goes through the '
        'semantics announcement once, without the TTS or the hand-off', (
      tester,
    ) async {
      final log = AnnouncementLog(tester);
      final host = await pumpDirectionsHost(
        tester,
        destination: eventDestination(),
        announce: true,
        screenReader: true,
      );
      await openSheet(tester);

      await tapOpen(tester);

      expect(handoff, findsNothing);
      expect(host.announcer.spoken, isEmpty);
      final told = log.entries
          .where((e) => e.message.startsWith(_dentistSentence))
          .toList();
      expect(told, hasLength(1));
      expect(told.single.assertive, isFalse);
      await tester.pump(const Duration(milliseconds: 100));
      expect(host.maps.calls, hasLength(1));
    }, semantics: true);

    directionsTest('S15: the sheet names its route, starts focus on the '
        'title, and Tab reaches Open in one step', (tester) async {
      final host = await pumpDirectionsHost(
        tester,
        destination: eventDestination(),
        announce: true,
      );
      await openSheet(tester);

      final route = semanticsNodesWhere(
        tester,
        (_, d) =>
            d.flagsCollection.namesRoute &&
            d.flagsCollection.scopesRoute &&
            d.label == 'Starting directions',
      );
      expect(route, hasLength(1));
      final first = tester.semantics.simulatedAccessibilityTraversal().first;
      final data = first.getSemanticsData();
      expect(data.flagsCollection.isHeader, isTrue);
      expect(data.label, 'Starting directions');

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final focused = FocusManager.instance.primaryFocus!.context!
          .findAncestorWidgetOfExactType<AppButton>();
      expect(focused?.label, 'Open in Apple Maps');

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(sheetTitle, findsNothing);
      expect(host.maps.calls, isEmpty);
    }, semantics: true);
  });

  group('Semantics of the cells (A11Y-DIR-2, A11Y-DIR-3)', () {
    directionsTest('S16: destination and strip are one node each, the line '
        'keeps one node when its label changes', (tester) async {
      final geocoder = GatedAddressGeocoder();
      await pumpDirectionsHost(
        tester,
        destination: eventDestination(),
        announce: true,
        geocoder: geocoder,
      );
      await _goWithoutSettling(tester);

      final destination = _nodesLabelled(tester, 'Dentist, 1 Main St');
      expect(destination, hasLength(1));
      var childCount = 0;
      destination.single.visitChildren((_) {
        childCount++;
        return true;
      });
      expect(childCount, 0);
      expect(
        _nodesLabelled(
          tester,
          'Mode Driving, ETA 18 minutes, Leave by 10:42 AM',
        ),
        hasLength(1),
      );
      final loading = _nodesLabelled(tester, 'Preparing announcement');
      expect(loading, hasLength(1));
      final id = loading.single.id;

      await tester.pump(const Duration(milliseconds: 2600));

      final ready = semanticsNodesWhere(
        tester,
        (_, d) => d.label.startsWith('Announcing: $_dentistSentence'),
      );
      expect(ready, hasLength(1));
      expect(ready.single.id, id);
      expect(_nodesLabelled(tester, 'Preparing announcement'), isEmpty);
    }, semantics: true);

    directionsTest('S16: a pending ETA reads ETA updating', (tester) async {
      await pumpDirectionsHost(
        tester,
        destination: eventDestination(eta: null, etaPending: true),
      );
      await openSheet(tester);

      expect(
        _nodesLabelled(tester, 'Mode Driving, ETA updating'),
        hasLength(1),
      );
    }, semantics: true);

    directionsTest('S16: a place reads Leave by Now', (tester) async {
      await pumpDirectionsHost(tester, destination: placeDestination());
      await openSheet(tester);

      expect(_nodesLabelled(tester, 'Home Base, 9 Oak Ave'), hasLength(1));
      expect(
        _nodesLabelled(tester, 'Mode Driving, Leave by Now'),
        hasLength(1),
      );
    }, semantics: true);
  });

  group('Large text (A11Y-DIR-6)', () {
    for (final scale in [1.3, 2.0]) {
      directionsTest('S17: at text scale $scale on a 320 x 640 screen the '
          'sheet scrolls, Open sits above Cancel and the strip stacks', (
        tester,
      ) async {
        await pumpDirectionsHost(
          tester,
          destination: eventDestination(),
          announce: true,
          textScale: scale,
          size: const Size(320, 640),
        );
        await openSheet(tester);

        expect(tester.takeException(), isNull);
        expect(
          find.descendant(
            of: find.byType(SheetContainer),
            matching: find.byType(Scrollable),
          ),
          findsWidgets,
        );
        final open = tester.getRect(openButton());
        final cancel = tester.getRect(cancelButton);
        expect(open.top, lessThan(cancel.top));
        expect(open.left, cancel.left);
        expect(open.height, greaterThanOrEqualTo(48));
        expect(cancel.height, greaterThanOrEqualTo(48));
        final mode = tester.getTopLeft(find.text(_l10n.directionsModeLabel));
        final eta = tester.getTopLeft(find.text(_l10n.directionsEtaLabel));
        final leaveBy = tester.getTopLeft(
          find.text(_l10n.directionsLeaveByLabel),
        );
        expect(eta.dy, greaterThan(mode.dy));
        expect(leaveBy.dy, greaterThan(eta.dy));
        expect(eta.dx, mode.dx);
        expect(leaveBy.dx, mode.dx);
      });
    }
  });

  group('V-SYS-8 no SnackBar or dialog', () {
    test('Y1: lib/features and lib/app use no SnackBar, ScaffoldMessenger, '
        'AlertDialog or showDialog', () {
      final banned = RegExp(
        r'\b(SnackBar|ScaffoldMessenger|AlertDialog|showDialog)\b',
      );
      final hits = <String>[];
      for (final dir in ['lib/features', 'lib/app']) {
        final files = Directory(dir)
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'));
        for (final file in files) {
          final lines = file.readAsLinesSync();
          for (var i = 0; i < lines.length; i++) {
            final line = lines[i].trimLeft();
            if (line.startsWith('//')) continue;
            if (banned.hasMatch(line)) {
              hits.add('${file.path}:${i + 1}: $line');
            }
          }
        }
      }
      expect(hits, isEmpty, reason: hits.join('\n'));
    });
  });
}
