// Widget tests for PlaceEditorSheet: kept P-R rules (docs/design/places/spec.md
// P-R21..P-R40) re-pointed to v2 (docs/design/v2/spec.md V-PL-10..V-PL-19).
// The V-PL and A11Y-PL rule-by-rule tests are in places_v2_rules_test.dart.
//
// The sheet is opened the way users do: from the Places page ("+" or a row),
// so the modal route, the page behind it and the providers are real. Every
// dependency is a fake; no network, no database.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_address_search.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/models/address_models.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/places/places_page.dart';
import 'package:navigatemyday/features/places/widgets/place_editor_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_toast.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_switch.dart';
import 'package:navigatemyday/ui/icon_picker_cell.dart';
import 'package:navigatemyday/ui/pin_button.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/ui/suggestion_row.dart';

import '../../fixtures/places_fixtures.dart';
import '../../ui/support/semantics_probe.dart';
import 'support/places_test_support.dart';

const String _suggestionsFailed =
    "Couldn't load address suggestions. You can still type an address.";

Finder get _suggestionTiles => find.byType(SuggestionRow);

Future<void> _openAdd(WidgetTester tester, PlacesHarness h) async {
  await pumpPlacesPage(tester, h);
  await openAddSheet(tester);
}

AddressSuggestion _s(int i, [String? full]) =>
    fxSuggestion('g-$i', full ?? '$i Pick St, Boston, MA');

AddressDetails _details(
  String id, {
  String formatted = '1 Formatted Way, Boston, MA 02108, USA',
  double lat = 42.36,
  double lng = -71.06,
}) => AddressDetails(
  placeId: id,
  formattedAddress: formatted,
  lat: lat,
  lng: lng,
);

void main() {
  group('required fields (V-PL-14)', () {
    bool saveEnabled(WidgetTester tester) =>
        tester.widget<AppButton>(appButton('Save')).onPressed != null;

    placesWidgets('an empty name keeps Save disabled and saves nothing', (
      tester,
    ) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await tester.enterText(addressField, '1 Main St');
      await tester.pump();

      expect(saveEnabled(tester), isFalse);
      await tester.tap(appButton('Save'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(PlaceEditorSheet), findsOneWidget);
      expect(await h.stored(), isEmpty);
    });

    placesWidgets('a whitespace-only name counts as empty', (tester) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await tester.enterText(nameField, '    ');
      await tester.enterText(addressField, '1 Main St');
      await tester.pump();
      expect(saveEnabled(tester), isFalse);
      expect(await h.stored(), isEmpty);
    });

    placesWidgets('an empty or whitespace-only address keeps Save disabled', (
      tester,
    ) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await tester.enterText(nameField, 'Office');
      await tester.pump();
      expect(saveEnabled(tester), isFalse);
      await tester.enterText(addressField, '   ');
      await tester.pump();
      expect(saveEnabled(tester), isFalse);
      expect(find.text('Custom address'), findsNothing);
    });

    placesWidgets('no inline required error text ever shows', (tester) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      expect(find.text('Place name is required'), findsNothing);
      expect(find.text('Address is required'), findsNothing);
      await tester.enterText(nameField, '  ');
      await tester.enterText(addressField, '  ');
      await tester.pump();
      expect(find.text('Place name is required'), findsNothing);
      expect(find.text('Address is required'), findsNothing);
      expect(find.byIcon(AppIcons.error.fill), findsNothing);
    });

    placesWidgets(
      'Save enables once both fields have text and disables again when blanked',
      (tester) async {
        final h = PlacesHarness(places: [fxGym]);
        await pumpPlacesPage(tester, h);
        await openRow(tester, 'Gym');
        expect(saveEnabled(tester), isTrue);
        await tester.enterText(addressField, '   ');
        await tester.pump();
        expect(saveEnabled(tester), isFalse);
        await tester.enterText(addressField, '2 New St');
        await tester.pump();
        expect(saveEnabled(tester), isTrue);
        expect((await h.stored()).single.address, fxGym.address);
      },
    );

    placesWidgets('a valid name and address save, trim and close the sheet', (
      tester,
    ) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await tester.enterText(nameField, '  Office ');
      await tester.enterText(addressField, ' 1 Main St ');
      await tapSave(tester);

      expect(find.byType(PlaceEditorSheet), findsNothing);
      final saved = (await h.stored()).single;
      expect((saved.name, saved.address), ('Office', '1 Main St'));
      expect(find.text('Office'), findsOneWidget);
    });
  });

  group('maximum lengths', () {
    placesWidgets('P-R19: the name field stops at 120 characters', (
      tester,
    ) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await tester.enterText(nameField, 'x' * 150);
      expect(fieldText(tester, nameField).length, 120);
    });

    placesWidgets('P-R20: the address field stops at 400 characters', (
      tester,
    ) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await tester.enterText(addressField, 'a' * 450);
      expect(fieldText(tester, addressField).length, 400);
    });

    placesWidgets('a name and an address at the limit are saved whole', (
      tester,
    ) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await tester.enterText(nameField, 'n' * 120);
      await tester.enterText(addressField, 'a' * 400);
      await tapSave(tester);

      final saved = (await h.stored()).single;
      expect(saved.name.length, 120);
      expect(saved.address.length, 400);
    });
  });

  group('address autocomplete', () {
    placesWidgets('P-R27: one character shows nothing and sends no request', (
      tester,
    ) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await typeAddress(tester, 'b');
      expect(_suggestionTiles, findsNothing);
      expect(h.fakeSearch.suggestCalls, isEmpty);
    });

    placesWidgets('P-R27: two characters (trimmed) are enough', (tester) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await typeAddress(tester, ' b ');
      expect(
        h.fakeSearch.suggestCalls,
        isEmpty,
        reason: 'one trimmed character',
      );
      await typeAddress(tester, 'bo');
      expect(h.fakeSearch.suggestCalls.map((c) => c.query), ['bo']);
      expect(_suggestionTiles, findsWidgets);
    });

    placesWidgets(
      'P-R31: nothing is requested before 300 ms; typing again restarts the debounce and only the last text is sent',
      (tester) async {
        final h = PlacesHarness();
        await _openAdd(tester, h);
        await tester.tap(addressField);
        await tester.enterText(addressField, 'be');
        await tester.pump(const Duration(milliseconds: 200));
        await tester.enterText(addressField, 'bea');
        await tester.pump(const Duration(milliseconds: 299));
        expect(h.fakeSearch.suggestCalls, isEmpty);

        await tester.pump(const Duration(milliseconds: 1));
        await tester.pump();
        expect(h.fakeSearch.suggestCalls.map((c) => c.query), ['bea']);
        expect(_suggestionTiles, findsOneWidget);
      },
    );

    placesWidgets(
      'P-R27: at most 4 suggestions are shown with "Powered by Google" under them',
      (tester) async {
        final search = ScriptedAddressSearch()
          ..onSuggest = (_) async => Ok([for (var i = 1; i <= 6; i++) _s(i)]);
        final h = PlacesHarness(search: search);
        await _openAdd(tester, h);
        await typeAddress(tester, 'pick');

        expect(_suggestionTiles, findsNWidgets(4));
        expect(find.text('Powered by Google'), findsOneWidget);
        expect(find.text('1 Pick St'), findsOneWidget);
        expect(find.text('5 Pick St'), findsNothing);
      },
    );

    placesWidgets('P-R27: no attribution without suggestions', (tester) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await typeAddress(tester, 'zzzz');
      expect(_suggestionTiles, findsNothing);
      expect(find.text('Powered by Google'), findsNothing);
    });

    placesWidgets(
      'P-R29/P-R32: picking a suggestion sets its text, hides the list, then details fill the formatted address',
      (tester) async {
        final search = ScriptedAddressSearch();
        final details = Completer<Result<AddressDetails, AppFailure>>();
        search
          ..onSuggest = ((_) async => Ok([_s(1, '1 Pick St, Boston')]))
          ..onDetails = (_) => details.future;
        final h = PlacesHarness(search: search);
        await _openAdd(tester, h);
        await typeAddress(tester, 'pick');

        await tester.tap(find.text('1 Pick St'));
        await tester.pump();
        // Text first, from the suggestion.
        expect(fieldText(tester, addressField), '1 Pick St, Boston');
        expect(_suggestionTiles, findsNothing);
        // Focus returns to the field after a pick (A11Y-PL-7).
        expect(
          tester.widget<TextField>(addressField).focusNode!.hasFocus,
          isTrue,
        );

        details.complete(Ok(_details('g-1')));
        await tester.pump();
        expect(
          fieldText(tester, addressField),
          '1 Formatted Way, Boston, MA 02108, USA',
        );

        await tester.enterText(nameField, 'Picked');
        await tapSave(tester);
        final saved = (await h.stored()).single;
        expect(saved.address, '1 Formatted Way, Boston, MA 02108, USA');
        expect((saved.lat, saved.lng), (42.36, -71.06));
        expect(saved.googlePlaceId, 'g-1');
      },
    );

    placesWidgets(
      'P-R32: editing the address after a pick drops the coordinates and the place id',
      (tester) async {
        final search = ScriptedAddressSearch()
          ..onSuggest = ((_) async => Ok([_s(1)]))
          ..onDetails = (_) async => Ok(_details('g-1'));
        final h = PlacesHarness(search: search);
        await _openAdd(tester, h);
        await typeAddress(tester, 'pick');
        await tester.tap(find.text('1 Pick St'));
        await tester.pumpAndSettle();

        await tester.enterText(
          addressField,
          '${fieldText(tester, addressField)} Apt 2',
        );
        await tester.pump();
        await tester.enterText(nameField, 'Edited');
        await tapSave(tester);

        final saved = (await h.stored()).single;
        expect(saved.address, endsWith('Apt 2'));
        expect(saved.lat, isNull);
        expect(saved.lng, isNull);
        expect(saved.googlePlaceId, isNull);
      },
    );

    placesWidgets(
      'P-R32: editing while details are pending keeps the typed text and ignores the late answer',
      (tester) async {
        final details = Completer<Result<AddressDetails, AppFailure>>();
        final search = ScriptedAddressSearch()
          ..onSuggest = ((_) async => Ok([_s(1, '1 Pick St, Boston')]))
          ..onDetails = (_) => details.future;
        final h = PlacesHarness(search: search);
        await _openAdd(tester, h);
        await typeAddress(tester, 'pick');
        await tester.tap(find.text('1 Pick St'));
        await tester.pump();

        await tester.enterText(addressField, 'My own words');
        await tester.pump();
        details.complete(Ok(_details('g-1')));
        await tester.pump();

        expect(fieldText(tester, addressField), 'My own words');
        await tester.enterText(nameField, 'Typed');
        await tapSave(tester);
        final saved = (await h.stored()).single;
        expect(saved.address, 'My own words');
        expect(saved.lat, isNull);
        expect(saved.googlePlaceId, isNull);
      },
    );

    placesWidgets(
      'P-R32: a details failure keeps the chosen text with no coordinates and shows nothing',
      (tester) async {
        final search = ScriptedAddressSearch()
          ..onSuggest = ((_) async => Ok([_s(1, '1 Pick St, Boston')]))
          ..onDetails = (_) async => const Err(AppFailure.offline());
        final h = PlacesHarness(search: search);
        await _openAdd(tester, h);
        await typeAddress(tester, 'pick');
        await tester.tap(find.text('1 Pick St'));
        await tester.pumpAndSettle();

        expect(fieldText(tester, addressField), '1 Pick St, Boston');
        expect(find.text(_suggestionsFailed), findsNothing);
        expect(find.byType(SnackBar), findsNothing);

        await tester.enterText(nameField, 'Offline');
        await tapSave(tester);
        final saved = (await h.stored()).single;
        expect(saved.address, '1 Pick St, Boston');
        expect(saved.lat, isNull);
        expect(saved.googlePlaceId, isNull);
      },
    );

    placesWidgets(
      'P-R32: typed text that was never picked saves without coordinates',
      (tester) async {
        final h = PlacesHarness();
        await _openAdd(tester, h);
        await tester.enterText(nameField, 'Typed');
        await tester.enterText(addressField, '12 Anywhere Rd');
        await tapSave(tester);
        final saved = (await h.stored()).single;
        expect((saved.lat, saved.lng, saved.googlePlaceId), (null, null, null));
      },
    );

    placesWidgets(
      'P-R34: editing only the name of a place with coordinates keeps them',
      (tester) async {
        final located = fxSaved(
          'loc',
          name: 'Located',
          address: '1 Fixed St',
          lat: 42.1,
          lng: -71.1,
          googlePlaceId: 'g-loc',
        );
        final h = PlacesHarness(places: [located]);
        await pumpPlacesPage(tester, h);
        await openRow(tester, 'Located');
        await tester.enterText(nameField, 'Renamed');
        await tapSave(tester);

        final saved = (await h.stored()).single;
        expect(saved.name, 'Renamed');
        expect(
          (saved.lat, saved.lng, saved.googlePlaceId),
          (42.1, -71.1, 'g-loc'),
        );
      },
    );

    placesWidgets(
      'P-R34: editing the address of a place with coordinates drops them',
      (tester) async {
        final located = fxSaved(
          'loc',
          name: 'Located',
          address: '1 Fixed St',
          lat: 42.1,
          lng: -71.1,
          googlePlaceId: 'g-loc',
        );
        final h = PlacesHarness(places: [located]);
        await pumpPlacesPage(tester, h);
        await openRow(tester, 'Located');
        await tester.enterText(addressField, '2 Moved St');
        await tapSave(tester);

        final saved = (await h.stored()).single;
        expect(saved.address, '2 Moved St');
        expect((saved.lat, saved.lng, saved.googlePlaceId), (null, null, null));
      },
    );

    placesWidgets(
      'P-R31: suggestions share one session token, details ends it, the next suggestions start a new one',
      (tester) async {
        final search = ScriptedAddressSearch()
          ..onSuggest = ((_) async => Ok([_s(1, '1 Pick St, Boston')]))
          ..onDetails = (_) async => Ok(_details('g-1'));
        final h = PlacesHarness(search: search);
        await _openAdd(tester, h);
        await typeAddress(tester, 'pi');
        await typeAddress(tester, 'pick');
        expect(search.suggestCalls.map((c) => c.token), ['tok-1', 'tok-1']);

        await tester.tap(find.text('1 Pick St'));
        await tester.pumpAndSettle();
        expect(search.detailsCalls.single.token, 'tok-1');

        await typeAddress(tester, 'second');
        expect(search.suggestCalls.last.token, 'tok-2');
      },
    );

    placesWidgets(
      'P-R31: an answer for older text is dropped when the user typed again',
      (tester) async {
        final first = Completer<Result<List<AddressSuggestion>, AppFailure>>();
        final search = ScriptedAddressSearch();
        search.onSuggest = (query) {
          if (query == 'old') return first.future;
          return Future.value(Ok([_s(2, '2 New St, Boston')]));
        };
        final h = PlacesHarness(search: search);
        await _openAdd(tester, h);
        await typeAddress(tester, 'old');
        await typeAddress(tester, 'new');
        expect(find.text('2 New St'), findsOneWidget);

        first.complete(Ok([_s(1, '1 Old St, Boston')]));
        await tester.pump();
        expect(find.text('1 Old St'), findsNothing);
        expect(find.text('2 New St'), findsOneWidget);
        expect(search.suggestCalls.first.cancel!.isCancelled, isTrue);
      },
    );

    placesWidgets(
      'P-R31: closing the sheet cancels an in-flight request and a late answer changes nothing',
      (tester) async {
        final pending =
            Completer<Result<List<AddressSuggestion>, AppFailure>>();
        final search = ScriptedAddressSearch()
          ..onSuggest = (_) => pending.future;
        final h = PlacesHarness(search: search);
        await _openAdd(tester, h);
        await typeAddress(tester, 'pick');
        final cancel = search.suggestCalls.single.cancel!;
        expect(cancel.isCancelled, isFalse);

        // The typed address makes the editor dirty: Cancel asks first.
        await tester.tap(appButton('Cancel'));
        await tester.pumpAndSettle();
        await tester.tap(sheetButton('Discard'));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceEditorSheet), findsNothing);
        expect(cancel.isCancelled, isTrue);

        pending.complete(Ok([_s(1)]));
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    placesWidgets('P-R28: the list hides 150 ms after the field loses focus', (
      tester,
    ) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await typeAddress(tester, 'beacon');
      expect(_suggestionTiles, findsOneWidget);

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_suggestionTiles, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_suggestionTiles, findsNothing);
    });

    placesWidgets('P-R28: refocusing the field shows the suggestions again', (
      tester,
    ) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await typeAddress(tester, 'beacon');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(milliseconds: 200));
      expect(_suggestionTiles, findsNothing);

      await tester.tap(addressField);
      await tester.pump();
      expect(_suggestionTiles, findsOneWidget);
    });

    group('P-R33 suggestion failures', () {
      const failures = <String, AppFailure>{
        'offline': AppFailure.offline(),
        'timeout': AppFailure.timeout(),
        'forbidden key': AppFailure.forbidden(statusCode: 403),
        'quota': AppFailure.server(statusCode: 429),
        'server error': AppFailure.server(statusCode: 503),
        'bad response': AppFailure.invalidResponse(),
      };
      for (final entry in failures.entries) {
        placesWidgets(
          'a ${entry.key} failure shows the inline line, no raw error, and Save still works',
          (tester) async {
            final search = FakeAddressSearch(suggestFailure: entry.value);
            final h = PlacesHarness(search: search);
            await _openAdd(tester, h);
            await typeAddress(tester, 'pick');

            expect(find.text(_suggestionsFailed), findsOneWidget);
            expect(_suggestionTiles, findsNothing);
            expect(find.textContaining('403'), findsNothing);
            expect(find.textContaining('Failure'), findsNothing);

            await tester.enterText(nameField, 'Still saves');
            await tapSave(tester);
            expect(find.byType(PlaceEditorSheet), findsNothing);
            expect((await h.stored()).single.name, 'Still saves');
          },
        );
      }

      placesWidgets(
        'the line goes away on the next edit and a good answer replaces it',
        (tester) async {
          final search = FakeAddressSearch(
            suggestFailure: const AppFailure.offline(),
          );
          final h = PlacesHarness(search: search);
          await _openAdd(tester, h);
          await typeAddress(tester, 'beacon');
          expect(find.text(_suggestionsFailed), findsOneWidget);

          search.suggestFailure = null;
          await tester.enterText(addressField, 'beacon s');
          await tester.pump();
          expect(find.text(_suggestionsFailed), findsNothing);
          await tester.pump(const Duration(milliseconds: 300));
          await tester.pump();
          expect(_suggestionTiles, findsOneWidget);
        },
      );

      placesWidgets('an empty result shows nothing at all', (tester) async {
        final h = PlacesHarness();
        await _openAdd(tester, h);
        await typeAddress(tester, 'qqqqqq');
        expect(h.fakeSearch.suggestCalls, hasLength(1));
        expect(_suggestionTiles, findsNothing);
        expect(find.text(_suggestionsFailed), findsNothing);
        expect(find.text('Powered by Google'), findsNothing);
      });
    });

    placesWidgets(
      'P-R30: with NoAddressSearch nothing is suggested, no error shows, and the typed address saves',
      (tester) async {
        final h = PlacesHarness(search: const NoAddressSearch());
        await _openAdd(tester, h);
        await typeAddress(tester, 'beacon');

        expect(_suggestionTiles, findsNothing);
        expect(find.text(_suggestionsFailed), findsNothing);
        expect(find.text('Powered by Google'), findsNothing);

        await tester.enterText(nameField, 'By hand');
        await tapSave(tester);
        expect((await h.stored()).single.address, 'beacon');
      },
    );

    placesWidgets('the app locale is sent as the language code', (
      tester,
    ) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await typeAddress(tester, 'beacon');
      expect(h.fakeSearch.suggestCalls.single.languageCode, 'en');
    });
  });

  group('voice phrase and pin', () {
    placesWidgets(
      'P-R21: the phrase is optional, trimmed, and empty saves as null',
      (tester) async {
        final h = PlacesHarness();
        await _openAdd(tester, h);
        await tester.enterText(nameField, 'Office');
        await tester.enterText(addressField, '1 Main St');
        await tester.enterText(phraseField, '  Take me to Office  ');
        await tapSave(tester);
        expect((await h.stored()).single.siriPhrase, 'Take me to Office');

        await openRow(tester, 'Office');
        expect(fieldText(tester, phraseField), 'Take me to Office');
        await tester.enterText(phraseField, '   ');
        await tapSave(tester);
        expect((await h.stored()).single.siriPhrase, isNull);
      },
    );

    placesWidgets(
      'V-PL-13: Pin to Home is off for a new place and pins it at the end when on',
      (tester) async {
        final h = PlacesHarness(places: [fxHome]);
        await pumpPlacesPage(tester, h);
        await openAddSheet(tester);
        expect(find.text('Pin to Home'), findsOneWidget);
        expect(tester.widget<AppSwitch>(find.byType(AppSwitch)).value, isFalse);
        await tester.enterText(nameField, 'Pinned');
        await tester.enterText(addressField, '1 Main St');
        await tester.tap(find.text('Pin to Home'));
        await tester.pump();
        expect(tester.widget<AppSwitch>(find.byType(AppSwitch)).value, isTrue);
        await tapSave(tester);

        final stored = await h.stored();
        final pinned = stored.firstWhere((p) => p.name == 'Pinned');
        expect(pinned.pinOrder, 2, reason: 'appended after Home (1)');
        expect(find.text('Pinned to Home'), findsNothing);
      },
    );
  });

  group('save, delete and failures', () {
    placesWidgets(
      'P-R47: a failed save keeps the sheet open with a friendly line, no raw error, and Save works again',
      (tester) async {
        final repo = FakePlacesRepository()
          ..writeFailure = const AppFailure.storage(debugMessage: 'disk full');
        final h = PlacesHarness(repo: repo);
        await _openAdd(tester, h);
        await tester.enterText(nameField, 'Office');
        await tester.enterText(addressField, '1 Main St');
        await tapSave(tester);

        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect(
          find.text("Couldn't save this place. Try again."),
          findsOneWidget,
        );
        expect(find.textContaining('disk full'), findsNothing);
        expect(await h.stored(), isEmpty);

        repo.writeFailure = null;
        await tapSave(tester);
        expect(find.byType(PlaceEditorSheet), findsNothing);
        expect((await h.stored()).single.name, 'Office');
      },
    );

    placesWidgets(
      'V-PL-17: Delete place asks first; Cancel keeps the place, Delete removes it and closes the sheet',
      (tester) async {
        final h = PlacesHarness(places: [fxGym, fxHome]);
        await pumpPlacesPage(tester, h);
        await openRow(tester, 'Gym');

        await tester.tap(find.text('Delete place'));
        await tester.pumpAndSettle();
        expect(find.text('Delete this place?'), findsOneWidget);
        expect(
          find.text(
            "This place will be removed from your saved places. This can't be undone.",
          ),
          findsOneWidget,
        );
        await tester.tap(sheetButton('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect(await h.stored(), hasLength(2));

        await tester.tap(find.text('Delete place'));
        await tester.pumpAndSettle();
        await tester.tap(sheetButton('Delete'));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceEditorSheet), findsNothing);
        expect(find.text('Gym'), findsNothing);
        expect((await h.stored()).map((p) => p.id), ['place-home']);
      },
    );

    placesWidgets(
      'P-R47: a failed delete keeps the sheet and the place and says so',
      (tester) async {
        final repo = FakePlacesRepository(seed: [fxGym]);
        final h = PlacesHarness(repo: repo);
        await pumpPlacesPage(tester, h);
        await openRow(tester, 'Gym');
        repo.writeFailure = const AppFailure.storage(debugMessage: 'locked');
        await tester.tap(find.text('Delete place'));
        await tester.pumpAndSettle();
        await tester.tap(sheetButton('Delete'));
        await tester.pumpAndSettle();

        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect(
          find.text("Couldn't delete this place. Try again."),
          findsOneWidget,
        );
        expect(find.textContaining('locked'), findsNothing);
        expect(await h.stored(), hasLength(1));
      },
    );

    placesWidgets(
      'Add mode shows neither Delete place nor Move to shared group',
      (tester) async {
        final h = PlacesHarness();
        await fxAddGroup(h.groups, 'Family');
        await _openAdd(tester, h);
        expect(find.text('Delete place'), findsNothing);
        expect(find.text('Move to shared group'), findsNothing);
      },
    );

    placesWidgets(
      'V-PL-16: Cancel with no edits closes at once, with no sheet',
      (tester) async {
        final h = PlacesHarness(places: [fxGym]);
        await pumpPlacesPage(tester, h);
        await openRow(tester, 'Gym');
        expect(fieldText(tester, nameField), 'Gym');
        expect(fieldText(tester, addressField), '200 Fitness Way, Boston');
        expect(fieldText(tester, phraseField), 'Take me to Gym');

        await tester.tap(appButton('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceEditorSheet), findsNothing);
        expect(find.byType(SheetWithActions), findsNothing);
      },
    );

    placesWidgets(
      'V-PL-16: Cancel with edits asks to discard; Keep editing stays, Discard closes and saves nothing',
      (tester) async {
        final h = PlacesHarness(places: [fxGym]);
        await pumpPlacesPage(tester, h);
        await openRow(tester, 'Gym');
        await tester.enterText(nameField, 'Changed');
        await tester.tap(appButton('Cancel'));
        await tester.pumpAndSettle();

        expect(find.text('Discard changes?'), findsOneWidget);
        await tester.tap(sheetButton('Keep editing'));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect(fieldText(tester, nameField), 'Changed');

        await tester.tap(appButton('Cancel'));
        await tester.pumpAndSettle();
        await tester.tap(sheetButton('Discard'));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceEditorSheet), findsNothing);
        expect((await h.stored()).single.name, 'Gym');
      },
    );
  });

  group('shared places and the viewer role', () {
    Future<PlacesHarness> sharedHarness(
      WidgetTester tester, {
      GroupRole role = GroupRole.owner,
      FakeGroupsRepository? groups,
    }) async {
      final h = PlacesHarness(groups: groups);
      await fxAddGroup(
        h.groups,
        'Family',
        role: role,
        places: [(id: 'sp', name: 'Oak Clinic', address: '450 Oak Ave')],
      );
      await pumpPlacesPage(tester, h);
      return h;
    }

    placesWidgets(
      'P-R36/V-PL-19: a viewer sees "Place details" read-only: fields locked, Close only, no Save, Delete or Move',
      (tester) async {
        await sharedHarness(tester, role: GroupRole.viewer);
        await openRow(tester, 'Oak Clinic');

        expect(find.text('Place details'), findsOneWidget);
        expect(tester.widget<TextField>(nameField).readOnly, isTrue);
        expect(tester.widget<TextField>(addressField).readOnly, isTrue);
        expect(fieldText(tester, nameField), 'Oak Clinic');
        expect(appButton('Close'), findsOneWidget);
        expect(appButton('Save'), findsNothing);
        expect(appButton('Cancel'), findsNothing);
        expect(find.text('Delete place'), findsNothing);
        expect(find.text('Move to shared group'), findsNothing);

        await tester.tap(appButton('Close'));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceEditorSheet), findsNothing);
      },
    );

    placesWidgets(
      'P-R36: a viewer cannot change the text and gets no suggestions',
      (tester) async {
        final h = await sharedHarness(tester, role: GroupRole.viewer);
        await openRow(tester, 'Oak Clinic');
        await tester.tap(addressField);
        await tester.pump(const Duration(milliseconds: 400));
        expect(_suggestionTiles, findsNothing);
        expect(h.fakeSearch.suggestCalls, isEmpty);
      },
    );

    placesWidgets('P-R36: an editor and an owner get the editable sheet', (
      tester,
    ) async {
      for (final role in [GroupRole.owner, GroupRole.editor]) {
        await sharedHarness(tester, role: role);
        await openRow(tester, 'Oak Clinic');
        expect(find.text('Edit place'), findsOneWidget, reason: '$role');
        expect(tester.widget<TextField>(nameField).readOnly, isFalse);
        expect(appButton('Save'), findsOneWidget);
        expect(find.text('Delete place'), findsOneWidget);
        await tester.tap(appButton('Cancel'));
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox());
      }
    });

    placesWidgets(
      'V-PL-10/P-R37: a shared place shows name, address and the Pin to Home row only: no voice phrase, no icon picker, no Move',
      (tester) async {
        await sharedHarness(tester);
        await openRow(tester, 'Oak Clinic');
        expect(find.text('Pin to Home'), findsOneWidget);
        expect(find.byType(AppSwitch), findsOneWidget);
        expect(find.text('Siri phrase'), findsNothing);
        expect(find.byType(IconPickerGrid), findsNothing);
        expect(
          find.descendant(
            of: find.byType(PlaceEditorSheet),
            matching: find.byType(TextField),
          ),
          findsNWidgets(2),
        );
        expect(find.text('Move to shared group'), findsNothing);
      },
    );

    placesWidgets(
      'P-R37/V-PL-15: saving patches name and address, shows the busy Save while it runs, then closes',
      (tester) async {
        final groups = GatedGroupsRepository();
        final h = await sharedHarness(tester, groups: groups);
        await openRow(tester, 'Oak Clinic');
        await tester.enterText(nameField, 'Oak Clinic East');
        await tester.enterText(addressField, '451 Oak Ave');

        groups.gate = Completer<void>();
        await tester.tap(appButton('Save'));
        await tester.pump();
        expect(tester.widget<AppButton>(appButton('Save')).loading, isTrue);
        expect(find.byType(PlaceEditorSheet), findsOneWidget);

        groups.gate!.complete();
        await tester.pumpAndSettle();
        expect(find.byType(PlaceEditorSheet), findsNothing);
        final place = h.sharedPlaces.single;
        expect(
          (place.id, place.name, place.address),
          ('sp', 'Oak Clinic East', '451 Oak Ave'),
        );
        expect(find.text('Oak Clinic East'), findsOneWidget);
      },
    );

    placesWidgets(
      'P-R36/P-R37: a 403 from the server keeps the sheet open with the permission message',
      (tester) async {
        final h = await sharedHarness(tester, role: GroupRole.editor);
        await openRow(tester, 'Oak Clinic');
        await tester.enterText(nameField, 'Renamed');
        h.groups.failNextWith(const AppFailure.forbidden(statusCode: 403));
        await tapSave(tester);

        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect(
          find.text("You don't have permission to change this place."),
          findsOneWidget,
        );
        expect(appButton('Save'), findsOneWidget);
      },
    );

    placesWidgets(
      'P-R37: a server error keeps the sheet open with the save failure line',
      (tester) async {
        final h = await sharedHarness(tester);
        await openRow(tester, 'Oak Clinic');
        await tester.enterText(nameField, 'Renamed');
        h.groups.failNextWith(const AppFailure.server(statusCode: 500));
        await tapSave(tester);

        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect(
          find.text("Couldn't save this place. Try again."),
          findsOneWidget,
        );
        expect(find.textContaining('500'), findsNothing);
      },
    );

    placesWidgets(
      'V-PL-17: deleting a shared place asks with the stronger copy naming the group, then removes it for everyone',
      (tester) async {
        final h = await sharedHarness(tester);
        await openRow(tester, 'Oak Clinic');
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
        expect(find.text('Oak Clinic'), findsNothing);
        expect(h.sharedPlaces, isEmpty);
      },
    );
  });

  group('move to a shared group', () {
    Future<PlacesHarness> moveHarness(
      WidgetTester tester, {
      List<(String, GroupRole)> groups = const [('Family', GroupRole.owner)],
      FakeGroupsRepository? repo,
      FakePlacesRepository? places,
    }) async {
      final h = PlacesHarness(
        repo: places ?? FakePlacesRepository(seed: [fxGym, fxHome]),
        groups: repo,
      );
      for (final (name, role) in groups) {
        await fxAddGroup(h.groups, name, role: role);
      }
      await pumpPlacesPage(tester, h);
      return h;
    }

    Future<void> chooseGroup(WidgetTester tester, String name) async {
      await tester.tap(find.text('Move to shared group'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
    }

    placesWidgets('P-R11/P-R38: with no group the Move action is not offered', (
      tester,
    ) async {
      final h = PlacesHarness(places: [fxGym]);
      await pumpPlacesPage(tester, h);
      await openRow(tester, 'Gym');
      expect(find.text('Move to shared group'), findsNothing);
      expect(find.text('Delete place'), findsOneWidget);
    });

    placesWidgets(
      'P-R38: with only viewer groups the Move action is not offered',
      (tester) async {
        await moveHarness(tester, groups: [('Read only', GroupRole.viewer)]);
        await openRow(tester, 'Gym');
        expect(find.text('Move to shared group'), findsNothing);
      },
    );

    placesWidgets(
      'P-R38: the chooser lists only groups you can edit, and Cancel returns to the editor',
      (tester) async {
        await moveHarness(
          tester,
          groups: [
            ('Family', GroupRole.owner),
            ('Care Team', GroupRole.editor),
            ('Read only', GroupRole.viewer),
          ],
        );
        await openRow(tester, 'Gym');
        await tester.tap(find.text('Move to shared group'));
        await tester.pumpAndSettle();

        // The editor row and the chooser title share the label.
        expect(find.text('Move to shared group'), findsNWidgets(2));
        expect(find.text('Family'), findsOneWidget);
        expect(find.text('Care Team'), findsOneWidget);
        expect(find.text('Read only'), findsNothing);

        await tester.tap(find.text('Cancel').last);
        await tester.pumpAndSettle();
        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect(find.text('Family'), findsNothing);
      },
    );

    placesWidgets(
      'P-R38: choosing a group asks for confirmation naming the group and what is not shared; Cancel changes nothing',
      (tester) async {
        final h = await moveHarness(tester);
        await openRow(tester, 'Gym');
        await chooseGroup(tester, 'Family');

        expect(
          find.text(
            "Move to Family? Everyone in Family will see this place. Voice phrase and category aren't shared.",
          ),
          findsOneWidget,
        );
        expect(sheetButton('Move'), findsOneWidget);

        await tester.tap(sheetButton('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect(await h.stored(), hasLength(2));
        expect(h.sharedPlaces, isEmpty);
      },
    );

    placesWidgets(
      'P-R38/P-R39: confirming uploads with the place id, deletes the private copy, closes both sheets and lists it under the group without phrase',
      (tester) async {
        final h = await moveHarness(tester);
        await openRow(tester, 'Gym');
        await chooseGroup(tester, 'Family');
        await tester.tap(sheetButton('Move'));
        await tester.pumpAndSettle();

        expect(find.byType(PlaceEditorSheet), findsNothing);
        expect((await h.stored()).map((p) => p.id), ['place-home']);
        final uploaded = h.sharedPlaces.single;
        expect(uploaded.id, 'place-gym');

        // Home stays private, so both headers show (V-PL-6).
        expect(find.text('MY PLACES'), findsOneWidget);
        expect(find.text('SHARED · FAMILY'), findsOneWidget);
        expect(find.text('Gym'), findsOneWidget);
        expect(find.textContaining('Take me to Gym'), findsNothing);

        // No way back to private: the shared editor has no Move action.
        await openRow(tester, 'Gym');
        expect(find.text('Move to shared group'), findsNothing);
        expect(find.text('Siri phrase'), findsNothing);
      },
    );

    placesWidgets('V-PL-18: the pin carries over because the id is reused', (
      tester,
    ) async {
      final h = await moveHarness(tester);
      expect(h.repo.pins.orderOf('place-home'), 1);
      await openRow(tester, 'Home');
      await chooseGroup(tester, 'Family');
      await tester.tap(sheetButton('Move'));
      await tester.pumpAndSettle();

      expect(h.sharedPlaces.single.id, 'place-home');
      expect(await h.stored(), hasLength(1));
      expect(h.repo.pins.orderOf('place-home'), 1);
      expect(tester.widget<PinButton>(pinButton('Home')).pinned, isTrue);
    });

    placesWidgets(
      'P-R40: the move uses the name and address the user sees, not the stored ones',
      (tester) async {
        final h = await moveHarness(tester);
        await openRow(tester, 'Gym');
        await tester.enterText(nameField, 'Gym renamed');
        await tester.enterText(addressField, '9 New Rd');
        await chooseGroup(tester, 'Family');
        await tester.tap(sheetButton('Move'));
        await tester.pumpAndSettle();

        final uploaded = h.sharedPlaces.single;
        expect((uploaded.name, uploaded.address), ('Gym renamed', '9 New Rd'));
        expect(find.text('Gym renamed'), findsOneWidget);
      },
    );

    placesWidgets(
      'P-R40/V-PL-14: a blank name disables Move, so no chooser opens',
      (tester) async {
        final h = await moveHarness(tester);
        await openRow(tester, 'Gym');
        await tester.enterText(nameField, '  ');
        await tester.pump();
        await tester.tap(find.text('Move to shared group'));
        await tester.pumpAndSettle();

        expect(find.text('Family'), findsNothing);
        expect(find.text('Move to shared group'), findsOneWidget);
        expect(await h.stored(), hasLength(2));
      },
    );

    placesWidgets(
      'P-R38: an upload failure keeps the sheet and the private copy and shows the move failure inline',
      (tester) async {
        final h = await moveHarness(tester);
        await openRow(tester, 'Gym');
        await chooseGroup(tester, 'Family');
        h.groups.failNextWith(const AppFailure.server(statusCode: 500));
        await tester.tap(sheetButton('Move'));
        await tester.pumpAndSettle();

        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect(
          find.text("Couldn't move this place. Try again."),
          findsOneWidget,
        );
        expect(await h.stored(), hasLength(2));
        expect(h.sharedPlaces, isEmpty);
        expect(find.text('Move to shared group'), findsOneWidget);
      },
    );

    placesWidgets(
      'P-R38/P-R49: when the private delete fails after the upload both sheets close, the place shows once under the group and the page says the private copy remains',
      (tester) async {
        final repo = FlakyDeletePlacesRepository(
          seed: [fxGym, fxHome],
          failures: 99,
        );
        final h = await moveHarness(tester, places: repo);
        await openRow(tester, 'Gym');
        await chooseGroup(tester, 'Family');
        await tester.tap(sheetButton('Move'));
        await tester.pumpAndSettle();

        expect(find.byType(PlaceEditorSheet), findsNothing);
        expect(
          find.text(
            'Moved to the group, but the private copy is still on this device.',
          ),
          findsOneWidget,
        );
        expect(await h.stored(), hasLength(2));
        // Shown once, as the shared one.
        expect(find.text('Gym'), findsOneWidget);
        expect(find.text('SHARED · FAMILY'), findsOneWidget);
        expect(repo.deleteCalls, 3);
      },
    );
  });

  group('R5 review fixes (V-PL-13, 15, 16, 18, 19)', () {
    const pinFailed = "Couldn't update the pin. Try again.";
    const pinWriteFailure = AppFailure.storage(debugMessage: 'locked');

    /// Pumps the Places page with an observer that records every
    /// [PlaceEditorResult] a sheet pops with.
    Future<List<PlaceEditorResult>> pumpWithResults(
      WidgetTester tester,
      PlacesHarness h, {
      Size size = const Size(800, 2400),
    }) async {
      final results = <PlaceEditorResult>[];
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: h.container,
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            navigatorObservers: [_ResultObserver(results)],
            builder: (context, child) =>
                ToastHost(controller: h.toasts, child: child!),
            home: const Scaffold(body: PlacesPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return results;
    }

    Future<PlacesHarness> sharedHarness(
      GroupRole role, {
      FakePlacesRepository? repo,
    }) async {
      final h = PlacesHarness(repo: repo);
      await fxAddGroup(
        h.groups,
        'Family',
        role: role,
        places: [(id: 'sp', name: 'Oak Clinic', address: '450 Oak Ave')],
      );
      return h;
    }

    bool pinSwitchOn(WidgetTester tester) =>
        tester.widget<AppSwitch>(find.byType(AppSwitch)).value;

    placesWidgets(
      'V-PL-19: a failed pin in the read-only editor reverts the toggle, shows the inline message and announces it assertively',
      (tester) async {
        final log = AnnouncementLog(tester);
        final repo = FakePlacesRepository();
        final h = await sharedHarness(GroupRole.viewer, repo: repo);
        await pumpPlacesPage(tester, h);
        await openRow(tester, 'Oak Clinic');
        expect(find.text('Place details'), findsOneWidget);

        repo.pins.writeFailure = pinWriteFailure;
        await tester.tap(find.text('Pin to Home'));
        await tester.pumpAndSettle();

        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect(pinSwitchOn(tester), isFalse);
        expect(find.text(pinFailed), findsOneWidget);
        expect(find.textContaining('locked'), findsNothing);
        expect(
          log.entries.where((e) => e.assertive).map((e) => e.message),
          contains(pinFailed),
        );
        expect(repo.pins.orderOf('sp'), isNull);
      },
    );

    placesWidgets(
      'V-PL-13/15: a private place saved with a failed pin pops savedPinFailed, keeps the name and shows the pin error toast, not "Place saved"',
      (tester) async {
        final repo = FakePlacesRepository(seed: [fxGym]);
        final h = PlacesHarness(repo: repo);
        final results = await pumpWithResults(tester, h);
        await openRow(tester, 'Gym');
        await tester.enterText(nameField, 'Gym East');
        await tester.tap(find.text('Pin to Home'));
        await tester.pump();
        repo.pins.writeFailure = pinWriteFailure;
        await tapSave(tester);

        expect(find.byType(PlaceEditorSheet), findsNothing);
        expect(results, [PlaceEditorResult.savedPinFailed]);
        expect((await h.stored()).single.name, 'Gym East');
        expect(find.text(pinFailed), findsOneWidget);
        expect(find.text('Place saved'), findsNothing);
      },
    );

    placesWidgets(
      'V-PL-13/15: a shared place saved with a failed pin pops savedPinFailed, keeps the name and shows the pin error toast',
      (tester) async {
        final repo = FakePlacesRepository();
        final h = await sharedHarness(GroupRole.editor, repo: repo);
        final results = await pumpWithResults(tester, h);
        await openRow(tester, 'Oak Clinic');
        await tester.enterText(nameField, 'Oak Clinic East');
        await tester.tap(find.text('Pin to Home'));
        await tester.pump();
        repo.pins.writeFailure = pinWriteFailure;
        await tapSave(tester);

        expect(find.byType(PlaceEditorSheet), findsNothing);
        expect(results, [PlaceEditorResult.savedPinFailed]);
        expect(h.sharedPlaces.single.name, 'Oak Clinic East');
        expect(find.text(pinFailed), findsOneWidget);
        expect(find.text('Place saved'), findsNothing);
      },
    );

    placesWidgets(
      'V-PL-13: a save with a working pin still pops saved and shows "Place saved"',
      (tester) async {
        final repo = FakePlacesRepository(seed: [fxGym]);
        final h = PlacesHarness(repo: repo);
        final results = await pumpWithResults(tester, h);
        await openRow(tester, 'Gym');
        await tester.tap(find.text('Pin to Home'));
        await tester.pump();
        await tapSave(tester);

        expect(results, [PlaceEditorResult.saved]);
        expect(repo.pins.orderOf('place-gym'), isNotNull);
        expect(find.text('Place saved'), findsOneWidget);
        expect(find.text(pinFailed), findsNothing);
      },
    );

    Future<PlacesHarness> moveHarness(WidgetTester tester) async {
      final h = PlacesHarness(repo: FakePlacesRepository(seed: [fxGym]));
      await fxAddGroup(h.groups, 'Family');
      return h;
    }

    Future<void> togglePinThenMove(WidgetTester tester, PlacesHarness h) async {
      await openRow(tester, 'Gym');
      await tester.tap(find.text('Pin to Home'));
      await tester.pump();
      await tester.tap(find.text('Move to shared group'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Family'));
      await tester.pumpAndSettle();
    }

    placesWidgets(
      'V-PL-18: a pending Pin to Home toggle is applied to the shared copy under the same id on Move',
      (tester) async {
        final h = await moveHarness(tester);
        final results = await pumpWithResults(tester, h);
        expect(h.repo.pins.orderOf('place-gym'), isNull);
        await togglePinThenMove(tester, h);
        await tester.tap(sheetButton('Move'));
        await tester.pumpAndSettle();

        expect(results, [PlaceEditorResult.moved]);
        expect(h.sharedPlaces.single.id, 'place-gym');
        expect(h.repo.pins.orderOf('place-gym'), isNotNull);
      },
    );

    placesWidgets(
      'V-PL-18: Move without a toggle leaves an unpinned place unpinned',
      (tester) async {
        final h = await moveHarness(tester);
        await pumpWithResults(tester, h);
        await openRow(tester, 'Gym');
        await tester.tap(find.text('Move to shared group'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Family'));
        await tester.pumpAndSettle();
        await tester.tap(sheetButton('Move'));
        await tester.pumpAndSettle();

        expect(h.sharedPlaces.single.id, 'place-gym');
        expect(h.repo.pins.orderOf('place-gym'), isNull);
      },
    );

    placesWidgets(
      'V-PL-18: when the pin call fails after a move the result is still moved',
      (tester) async {
        final h = await moveHarness(tester);
        final results = await pumpWithResults(tester, h);
        await togglePinThenMove(tester, h);
        h.repo.pins.writeFailure = pinWriteFailure;
        await tester.tap(sheetButton('Move'));
        await tester.pumpAndSettle();

        expect(find.byType(PlaceEditorSheet), findsNothing);
        expect(results, [PlaceEditorResult.moved]);
        expect(h.sharedPlaces.single.id, 'place-gym');
        expect(h.repo.pins.orderOf('place-gym'), isNull);
      },
    );

    group('V-PL-16 swipe fling on a scrolling editor', () {
      // Short surface so the editor content scrolls.
      const small = Size(800, 420);

      Future<ScrollableState> openScrolling(
        WidgetTester tester,
        PlacesHarness h,
      ) async {
        await pumpPlacesPage(tester, h, size: small);
        await openRow(tester, 'Gym');
        final scrollable = tester.state<ScrollableState>(
          find
              .descendant(
                of: find.byType(PlaceEditorSheet),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(
          scrollable.position.maxScrollExtent,
          greaterThan(0),
          reason: 'the editor must scroll on this surface',
        );
        return scrollable;
      }

      placesWidgets(
        'a fast flick back toward the top, lifted mid-scroll, keeps a clean editor open with no discard sheet',
        (tester) async {
          final h = PlacesHarness(places: [fxGym]);
          final scrollable = await openScrolling(tester, h);

          final gesture = await tester.startGesture(
            tester.getCenter(find.text('Edit place')),
          );
          for (var i = 0; i < 10; i++) {
            await gesture.moveBy(const Offset(0, -20));
            await tester.pump(const Duration(milliseconds: 16));
          }
          expect(scrollable.position.pixels, greaterThan(100));
          for (var i = 0; i < 4; i++) {
            await gesture.moveBy(const Offset(0, 30));
            await tester.pump(const Duration(milliseconds: 8));
          }
          expect(
            scrollable.position.pixels,
            greaterThan(0),
            reason: 'lifted before reaching the top',
          );
          await gesture.up();
          await tester.pumpAndSettle();

          expect(find.byType(PlaceEditorSheet), findsOneWidget);
          expect(find.byType(SheetWithActions), findsNothing);
          expect(find.text('Discard changes?'), findsNothing);
        },
      );

      placesWidgets(
        'a pull past the top from the top still closes a clean editor',
        (tester) async {
          final h = PlacesHarness(places: [fxGym]);
          await openScrolling(tester, h);

          final gesture = await tester.startGesture(
            tester.getCenter(find.text('Edit place')),
          );
          for (var i = 0; i < 10; i++) {
            await gesture.moveBy(const Offset(0, 20));
            await tester.pump(const Duration(milliseconds: 16));
          }
          await gesture.up();
          await tester.pumpAndSettle();

          expect(find.byType(PlaceEditorSheet), findsNothing);
          expect(find.text('Discard changes?'), findsNothing);
        },
      );
    });
  });
}

class _ResultObserver extends NavigatorObserver {
  _ResultObserver(this.results);

  final List<PlaceEditorResult> results;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    route.popped.then((result) {
      if (result is PlaceEditorResult) results.add(result);
    });
  }
}
