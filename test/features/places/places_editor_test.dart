// Widget tests for PlaceEditorSheet (docs/design/places/spec.md P-R18..P-R40).
//
// The sheet is opened the way users do: from the Places page ("+" or a row),
// so the modal route, the page behind it and the providers are real. Every
// dependency is a fake; no network, no database.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_address_search.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/models/address_models.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/places/widgets/place_editor_sheet.dart';
import 'package:navigatemyday/theme/app_icons.dart';

import '../../fixtures/places_fixtures.dart';
import 'support/places_test_support.dart';

const String _suggestionsFailed =
    "Couldn't load address suggestions. You can still type an address.";

/// A button of the confirmation dialog on top of the editor.
Finder _dialogButton(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(TextButton, label),
);

Finder get _suggestionTiles => find.byIcon(AppIcons.navigation.regular);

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
  group('required fields', () {
    testWidgets(
      'P-R19: an empty name keeps the sheet open with the name error and saves nothing',
      (tester) async {
        final h = PlacesHarness();
        await _openAdd(tester, h);
        await tester.enterText(addressField, '1 Main St');
        await tapSave(tester);

        expect(find.text('Place name is required'), findsOneWidget);
        expect(find.byIcon(AppIcons.error.fill), findsOneWidget);
        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect(await h.stored(), isEmpty);
      },
    );

    testWidgets('P-R19: a whitespace-only name counts as empty', (
      tester,
    ) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await tester.enterText(nameField, '    ');
      await tester.enterText(addressField, '1 Main St');
      await tapSave(tester);
      expect(find.text('Place name is required'), findsOneWidget);
      expect(await h.stored(), isEmpty);
    });

    testWidgets(
      'P-R20: an empty address shows "Address is required" and saves nothing (never the Custom address literal)',
      (tester) async {
        final h = PlacesHarness();
        await _openAdd(tester, h);
        await tester.enterText(nameField, 'Office');
        await tapSave(tester);

        expect(find.text('Address is required'), findsOneWidget);
        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect(await h.stored(), isEmpty);
        expect(find.text('Custom address'), findsNothing);
      },
    );

    testWidgets(
      'P-R19/P-R20: both errors show together and clear as the user types',
      (tester) async {
        final h = PlacesHarness();
        await _openAdd(tester, h);
        await tapSave(tester);
        expect(find.text('Place name is required'), findsOneWidget);
        expect(find.text('Address is required'), findsOneWidget);

        // Whitespace does not clear the errors.
        await tester.enterText(nameField, '  ');
        await tester.enterText(addressField, '  ');
        await tester.pump();
        expect(find.text('Place name is required'), findsOneWidget);
        expect(find.text('Address is required'), findsOneWidget);

        await tester.enterText(nameField, 'Office');
        await tester.pump();
        expect(find.text('Place name is required'), findsNothing);
        expect(find.text('Address is required'), findsOneWidget);

        await tester.enterText(addressField, '1 Main St');
        await tester.pump();
        expect(find.text('Address is required'), findsNothing);
      },
    );

    testWidgets(
      'P-R20: blanking the address of an existing place is an error, the old address is kept',
      (tester) async {
        final h = PlacesHarness(places: [fxGym]);
        await pumpPlacesPage(tester, h);
        await openRow(tester, 'Gym');
        await tester.enterText(addressField, '   ');
        await tapSave(tester);

        expect(find.text('Address is required'), findsOneWidget);
        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect((await h.stored()).single.address, fxGym.address);
      },
    );

    testWidgets('a valid name and address save, trim and close the sheet', (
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
    testWidgets('P-R19: the name field stops at 120 characters', (
      tester,
    ) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await tester.enterText(nameField, 'x' * 150);
      expect(fieldText(tester, nameField).length, 120);
    });

    testWidgets('P-R20: the address field stops at 400 characters', (
      tester,
    ) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await tester.enterText(addressField, 'a' * 450);
      expect(fieldText(tester, addressField).length, 400);
    });

    testWidgets('a name and an address at the limit are saved whole', (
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
    testWidgets('P-R27: one character shows nothing and sends no request', (
      tester,
    ) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await typeAddress(tester, 'b');
      expect(_suggestionTiles, findsNothing);
      expect(h.fakeSearch.suggestCalls, isEmpty);
    });

    testWidgets('P-R27: two characters (trimmed) are enough', (tester) async {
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

    testWidgets(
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

    testWidgets(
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

    testWidgets('P-R27: no attribution without suggestions', (tester) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await typeAddress(tester, 'zzzz');
      expect(_suggestionTiles, findsNothing);
      expect(find.text('Powered by Google'), findsNothing);
    });

    testWidgets(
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
        expect(
          tester.widget<TextField>(addressField).focusNode!.hasFocus,
          isFalse,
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

    testWidgets(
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

    testWidgets(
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

    testWidgets(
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

    testWidgets(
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

    testWidgets(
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

    testWidgets(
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

    testWidgets(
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

    testWidgets(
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

    testWidgets(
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

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceEditorSheet), findsNothing);
        expect(cancel.isCancelled, isTrue);

        pending.complete(Ok([_s(1)]));
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('P-R28: the list hides 150 ms after the field loses focus', (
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

    testWidgets('P-R28: refocusing the field shows the suggestions again', (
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
        testWidgets(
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

      testWidgets(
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

      testWidgets('an empty result shows nothing at all', (tester) async {
        final h = PlacesHarness();
        await _openAdd(tester, h);
        await typeAddress(tester, 'qqqqqq');
        expect(h.fakeSearch.suggestCalls, hasLength(1));
        expect(_suggestionTiles, findsNothing);
        expect(find.text(_suggestionsFailed), findsNothing);
        expect(find.text('Powered by Google'), findsNothing);
      });
    });

    testWidgets(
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

    testWidgets('the app locale is sent as the language code', (tester) async {
      final h = PlacesHarness();
      await _openAdd(tester, h);
      await typeAddress(tester, 'beacon');
      expect(h.fakeSearch.suggestCalls.single.languageCode, 'en');
    });
  });

  group('voice phrase and pin', () {
    testWidgets(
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

    testWidgets(
      'P-R23: Pin to top is off for a new place and pins it when on',
      (tester) async {
        final h = PlacesHarness();
        await _openAdd(tester, h);
        expect(find.text('Pin to top'), findsOneWidget);
        expect(
          tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).value,
          isFalse,
        );
        await tester.enterText(nameField, 'Pinned');
        await tester.enterText(addressField, '1 Main St');
        await tester.tap(find.byType(CupertinoSwitch));
        await tester.pump();
        await tapSave(tester);

        expect((await h.stored()).single.isPinned, isTrue);
        expect(find.text('PINNED'), findsOneWidget);
      },
    );
  });

  group('save, delete and failures', () {
    testWidgets(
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

    testWidgets(
      'P-R25: Delete place asks first; Cancel keeps the place, Delete removes it and closes the sheet',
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
        await tester.tap(_dialogButton('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect(await h.stored(), hasLength(2));

        await tester.tap(find.text('Delete place'));
        await tester.pumpAndSettle();
        await tester.tap(_dialogButton('Delete'));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceEditorSheet), findsNothing);
        expect(find.text('Gym'), findsNothing);
        expect((await h.stored()).map((p) => p.id), ['place-home']);
      },
    );

    testWidgets(
      'P-R47: a failed delete keeps the sheet and the place and says so',
      (tester) async {
        final repo = FakePlacesRepository(seed: [fxGym]);
        final h = PlacesHarness(repo: repo);
        await pumpPlacesPage(tester, h);
        await openRow(tester, 'Gym');
        repo.writeFailure = const AppFailure.storage(debugMessage: 'locked');
        await tester.tap(find.text('Delete place'));
        await tester.pumpAndSettle();
        await tester.tap(_dialogButton('Delete'));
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

    testWidgets(
      'Add mode shows neither Delete place nor Move to shared group',
      (tester) async {
        final h = PlacesHarness();
        await fxAddGroup(h.groups, 'Family');
        await _openAdd(tester, h);
        expect(find.text('Delete place'), findsNothing);
        expect(find.text('Move to shared group'), findsNothing);
      },
    );

    testWidgets('P-R18: Cancel discards every edit with no confirmation', (
      tester,
    ) async {
      final h = PlacesHarness(places: [fxGym]);
      await pumpPlacesPage(tester, h);
      await openRow(tester, 'Gym');
      expect(fieldText(tester, nameField), 'Gym');
      expect(fieldText(tester, addressField), '200 Fitness Way, Boston');
      expect(fieldText(tester, phraseField), 'Take me to Gym');

      await tester.enterText(nameField, 'Changed');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(PlaceEditorSheet), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect((await h.stored()).single.name, 'Gym');
    });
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

    testWidgets(
      'P-R36: a viewer sees "Place details" read-only: fields locked, Close only, no Save, Delete or Move',
      (tester) async {
        await sharedHarness(tester, role: GroupRole.viewer);
        await openRow(tester, 'Oak Clinic');

        expect(find.text('Place details'), findsOneWidget);
        expect(tester.widget<TextField>(nameField).readOnly, isTrue);
        expect(tester.widget<TextField>(addressField).readOnly, isTrue);
        expect(fieldText(tester, nameField), 'Oak Clinic');
        expect(find.text('Close'), findsOneWidget);
        expect(find.text('Save'), findsNothing);
        expect(find.text('Cancel'), findsNothing);
        expect(find.text('Delete place'), findsNothing);
        expect(find.text('Move to shared group'), findsNothing);

        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceEditorSheet), findsNothing);
      },
    );

    testWidgets(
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

    testWidgets('P-R36: an editor and an owner get the editable sheet', (
      tester,
    ) async {
      for (final role in [GroupRole.owner, GroupRole.editor]) {
        await sharedHarness(tester, role: role);
        await openRow(tester, 'Oak Clinic');
        expect(find.text('Edit place'), findsOneWidget, reason: '$role');
        expect(tester.widget<TextField>(nameField).readOnly, isFalse);
        expect(find.text('Save'), findsOneWidget);
        expect(find.text('Delete place'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets(
      'P-R37: a shared place shows name and address only: no pin switch, no voice phrase, no Move',
      (tester) async {
        await sharedHarness(tester);
        await openRow(tester, 'Oak Clinic');
        expect(find.text('Pin to top'), findsNothing);
        expect(find.byType(CupertinoSwitch), findsNothing);
        expect(find.byIcon(AppIcons.microphone.regular), findsNothing);
        expect(
          find.descendant(
            of: find.byType(PlaceEditorSheet),
            matching: find.byType(TextField),
          ),
          findsNWidgets(2),
        );
        expect(find.text('Move to shared group'), findsNothing);
        expect(find.text('Shared group places cannot be pinned'), findsNothing);
      },
    );

    testWidgets(
      'P-R37: saving patches name and address, shows a spinner while it runs, then closes',
      (tester) async {
        final groups = GatedGroupsRepository();
        final h = await sharedHarness(tester, groups: groups);
        await openRow(tester, 'Oak Clinic');
        await tester.enterText(nameField, 'Oak Clinic East');
        await tester.enterText(addressField, '451 Oak Ave');

        groups.gate = Completer<void>();
        await tester.tap(find.text('Save'));
        await tester.pump();
        expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
        expect(find.text('Save'), findsNothing);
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

    testWidgets(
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
        expect(find.text('Save'), findsOneWidget);
      },
    );

    testWidgets(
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

    testWidgets(
      'P-R25: deleting a shared place asks with the stronger copy naming the group, then removes it for everyone',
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
        await tester.tap(_dialogButton('Delete'));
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

    testWidgets('P-R11/P-R38: with no group the Move action is not offered', (
      tester,
    ) async {
      final h = PlacesHarness(places: [fxGym]);
      await pumpPlacesPage(tester, h);
      await openRow(tester, 'Gym');
      expect(find.text('Move to shared group'), findsNothing);
      expect(find.text('Delete place'), findsOneWidget);
    });

    testWidgets(
      'P-R38: with only viewer groups the Move action is not offered',
      (tester) async {
        await moveHarness(tester, groups: [('Read only', GroupRole.viewer)]);
        await openRow(tester, 'Gym');
        expect(find.text('Move to shared group'), findsNothing);
      },
    );

    testWidgets(
      'P-R38: the chooser lists only groups you can edit, with a person icon and a chevron each, and Cancel returns to the editor',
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

        // Sheet title and the button share the label; the chooser adds one.
        expect(find.text('Move to shared group'), findsNWidgets(2));
        expect(find.text('Family'), findsOneWidget);
        expect(find.text('Care Team'), findsOneWidget);
        expect(find.text('Read only'), findsNothing);
        expect(find.byIcon(AppIcons.users.regular), findsNWidgets(2));
        expect(find.byIcon(AppIcons.chevronForward.regular), findsNWidgets(2));

        await tester.tap(find.text('Cancel').last);
        await tester.pumpAndSettle();
        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect(find.text('Family'), findsNothing);
      },
    );

    testWidgets(
      'P-R38: choosing a group asks for confirmation naming the group and what is not shared; Cancel changes nothing',
      (tester) async {
        final h = await moveHarness(tester);
        await openRow(tester, 'Gym');
        await chooseGroup(tester, 'Family');

        expect(
          find.text(
            "Move to Family? Everyone in Family will see this place. Pin and voice phrase aren't shared.",
          ),
          findsOneWidget,
        );
        expect(_dialogButton('Move'), findsOneWidget);

        await tester.tap(_dialogButton('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceEditorSheet), findsOneWidget);
        expect(await h.stored(), hasLength(2));
        expect(h.sharedPlaces, isEmpty);
      },
    );

    testWidgets(
      'P-R38/P-R39: confirming uploads with the place id, deletes the private copy, closes both sheets and lists it under the group without phrase, pin or category',
      (tester) async {
        final h = await moveHarness(tester);
        await openRow(tester, 'Gym');
        await chooseGroup(tester, 'Family');
        await tester.tap(_dialogButton('Move'));
        await tester.pumpAndSettle();

        expect(find.byType(PlaceEditorSheet), findsNothing);
        expect((await h.stored()).map((p) => p.id), ['place-home']);
        final uploaded = h.sharedPlaces.single;
        expect(uploaded.id, 'place-gym');

        expect(find.text('SHARED · FAMILY'), findsOneWidget);
        expect(find.text('Gym'), findsOneWidget);
        expect(find.text('"Take me to Gym"'), findsNothing);
        expect(find.byIcon(AppIcons.microphone.regular), findsNothing);
        expect(find.byIcon(AppIcons.flame.regular), findsNothing);
        expect(find.text('MY PLACES'), findsNothing);

        // No way back to private: the shared editor has no Move action.
        await openRow(tester, 'Gym');
        expect(find.text('Move to shared group'), findsNothing);
      },
    );

    testWidgets(
      'P-R40: the move uses the name and address the user sees, not the stored ones',
      (tester) async {
        final h = await moveHarness(tester);
        await openRow(tester, 'Gym');
        await tester.enterText(nameField, 'Gym renamed');
        await tester.enterText(addressField, '9 New Rd');
        await chooseGroup(tester, 'Family');
        await tester.tap(_dialogButton('Move'));
        await tester.pumpAndSettle();

        final uploaded = h.sharedPlaces.single;
        expect((uploaded.name, uploaded.address), ('Gym renamed', '9 New Rd'));
        expect(find.text('Gym renamed'), findsOneWidget);
      },
    );

    testWidgets('P-R40: a blank name blocks the move with the field error', (
      tester,
    ) async {
      final h = await moveHarness(tester);
      await openRow(tester, 'Gym');
      await tester.enterText(nameField, '  ');
      await tester.tap(find.text('Move to shared group'));
      await tester.pumpAndSettle();

      expect(find.text('Place name is required'), findsOneWidget);
      expect(find.text('Family'), findsNothing);
      expect(await h.stored(), hasLength(2));
    });

    testWidgets(
      'P-R38: an upload failure keeps the sheet and the private copy and shows the move failure inline',
      (tester) async {
        final h = await moveHarness(tester);
        await openRow(tester, 'Gym');
        await chooseGroup(tester, 'Family');
        h.groups.failNextWith(const AppFailure.server(statusCode: 500));
        await tester.tap(_dialogButton('Move'));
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

    testWidgets(
      'P-R38/P-R49: when the private delete fails after the upload both sheets close, the place shows once under the group and the page says the private copy remains',
      (tester) async {
        final repo = FlakyDeletePlacesRepository(
          seed: [fxGym, fxHome],
          failures: 99,
        );
        final h = await moveHarness(tester, places: repo);
        await openRow(tester, 'Gym');
        await chooseGroup(tester, 'Family');
        await tester.tap(_dialogButton('Move'));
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
        expect(find.text('MY PLACES'), findsNothing);
        expect(repo.deleteCalls, 3);
      },
    );
  });
}
