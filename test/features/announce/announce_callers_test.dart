// Every in-app maps hand-off goes through `AnnouncedDirections` with the right
// target kind: events and stops pass `EventAnnounceTarget` (title plus a short
// address, geocoded), saved places pass `PlaceAnnounceTarget` (name only).
// The failure toast shows only when maps could not open, never when the
// call was ignored as `busy`.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/maps/maps_app_preference.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/widgets/now_refresher.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/app_button.dart';

import '../../fixtures/announce_fixtures.dart';
import '../../fixtures/home_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../support/app_harness.dart';

const _mapsFailed =
    "Couldn't open Maps. Try again or check that a maps app is installed.";

Finder _hero() => find.widgetWithText(AppPressable, 'Directions');

/// "Open in <app>" on the Starting directions sheet, for the app the test
/// platform resolves to.
Finder _openButton() => find.byWidgetPredicate(
  (w) =>
      w is AppButton &&
      w.label ==
          lookupAppLocalizations(const Locale('en')).directionsOpenIn(
            lookupAppLocalizations(const Locale('en')).mapsAppLabel(
              MapsAppPreference.platformDefault(defaultTargetPlatform),
            ),
          ),
);

/// Taps "Open in <app>" and settles.
Future<void> _tapOpen(WidgetTester tester) async {
  await tester.tap(_openButton());
  await tester.pumpAndSettle();
}

/// Taps the event detail's Directions button; the sheet scrolls when it is
/// taller than 90 % of the screen, so scroll it into view first.
Future<void> _tapDirections(WidgetTester tester) async {
  final button = find.byWidgetPredicate(
    (w) => w is AppButton && w.label == 'Directions',
  );
  await tester.ensureVisible(button);
  await tester.tap(button);
}

void _announceOn(dynamic settings) => settings.setAnnounceDestination(true);

Future<void> _pumpEvents(WidgetTester tester, HomeHarness h) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: h.container,
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const NowRefresher(child: EventsPage()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpAssisted(WidgetTester tester, HomeHarness h) async {
  await pumpAppAt(tester, h.container);
}

void main() {
  group('Home passes an EventAnnounceTarget', () {
    testWidgets('the hero button speaks title and short address, then opens '
        'maps with the raw address', (tester) async {
      final h = HomeHarness(events: threeStopsToday(), configure: _announceOn);
      await pumpHome(tester, h);

      await tester.tap(_hero());
      await tester.pumpAndSettle();
      await _tapOpen(tester);

      expect(h.announcer.spoken, [
        'Heading to Dentist Appointment, at 1 23 Main Street, Suite 400.',
      ]);
      expect(h.geocoder.forwardCalls, ['123 Main St, Suite 400']);
      expect(h.maps.calls.single.address, '123 Main St, Suite 400');
      expect(find.text(_mapsFailed), findsNothing);
      A11yAnnouncer.reset();
    });

    testWidgets('a coordinate location speaks the reverse-geocoded area', (
      tester,
    ) async {
      final h = HomeHarness(
        events: [
          todayStop(
            'hike',
            9,
            45,
            title: 'Trailhead',
            location: '45.5, -122.6',
          ),
        ],
        geocoder: FakeAddressGeocoder(
          reverseResults: {
            FakeAddressGeocoder.coordinateKey(45.5, -122.6): fxReverseArea,
          },
        ),
        configure: _announceOn,
      );
      await pumpHome(tester, h);

      await tester.tap(_hero());
      await tester.pumpAndSettle();
      await _tapOpen(tester);

      expect(h.announcer.spoken, [
        'Heading to Trailhead. In the area of: Oak Avenue, Portland.',
      ]);
      expect(h.maps.calls.single.address, '45.5, -122.6');
      A11yAnnouncer.reset();
    });
  });

  group('Event detail passes an EventAnnounceTarget', () {
    testWidgets('Directions speaks title and short address with the '
        'chosen mode', (tester) async {
      final h = HomeHarness(
        events: [
          todayStop(
            'dentist',
            9,
            45,
            title: 'Dentist Appointment',
            location: '123 Main St, Suite 400',
            travelModeOverride: TravelMode.walking,
          ),
        ],
        configure: _announceOn,
      );
      await _pumpEvents(tester, h);

      await tester.tap(find.text('Dentist Appointment').first);
      await tester.pumpAndSettle();
      await _tapDirections(tester);
      await tester.pumpAndSettle();
      await _tapOpen(tester);

      expect(h.announcer.spoken, [
        'Heading to Dentist Appointment, at 1 23 Main Street, Suite 400.',
      ]);
      expect(h.geocoder.forwardCalls, ['123 Main St, Suite 400']);
      expect(h.maps.calls, [
        (address: '123 Main St, Suite 400', mode: TravelMode.walking),
      ]);
      A11yAnnouncer.reset();
    });
  });

  group('Assisted Care', () {
    void assistedOn(dynamic s) {
      s.setAssistedCareEnabled(true);
      s.setShowPageBar(false);
      s.setAnnounceDestination(true);
    }

    testWidgets('Take me there speaks the stop as an event', (tester) async {
      final h = HomeHarness(events: threeStopsToday(), configure: assistedOn);
      await _pumpAssisted(tester, h);

      await tester.tap(find.text('Take me there'));
      await tester.pumpAndSettle();

      expect(h.announcer.spoken, [
        'Heading to Dentist Appointment, at 1 23 Main Street, Suite 400.',
      ]);
      expect(h.maps.calls.single.address, '123 Main St, Suite 400');
    });

    testWidgets('a Later Today row speaks that stop', (tester) async {
      final h = HomeHarness(events: threeStopsToday(), configure: assistedOn);
      await _pumpAssisted(tester, h);

      await tester.tap(find.text('11:00 AM · Pharmacy Pickup'));
      await tester.pumpAndSettle();

      expect(h.announcer.spoken, [
        'Heading to Pharmacy Pickup, at 4 50 Oak Avenue.',
      ]);
    });

    testWidgets('a place card speaks the name only and does not geocode', (
      tester,
    ) async {
      final h = HomeHarness(
        events: const [],
        places: FakePlacesRepository(
          seed: [
            fxSaved(
              'p1',
              name: 'Oak Clinic',
              address: '450 Oak Ave, Springfield, IL 62704',
              isPinned: true,
            ),
          ],
        ),
        configure: assistedOn,
      );
      await _pumpAssisted(tester, h);

      await tester.tap(find.text('Oak Clinic'));
      await tester.pumpAndSettle();

      expect(h.announcer.spoken, ['Heading to Oak Clinic.']);
      expect(h.geocoder.forwardCalls, isEmpty);
      expect(h.maps.calls.single.address, '450 Oak Ave, Springfield, IL 62704');
    });

    testWidgets('a failed stop launch shows the error toast, not a SnackBar', (
      tester,
    ) async {
      final h = HomeHarness(
        events: threeStopsToday(),
        maps: FakeMapsLauncher(result: false),
        configure: assistedOn,
      );
      await _pumpAssisted(tester, h);

      await tester.tap(find.text('Take me there'));
      await tester.pumpAndSettle();
      // The toast follows the hand-off route's pop by announceAfterPop.
      await tester.pump(AppMotion.announceAfterPop);

      expect(find.byType(SnackBar), findsNothing);
      final toasts = containerOf(tester).read(toastControllerProvider);
      expect(toasts.current?.text, _mapsFailed);
      toasts.clear();
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('a busy tap on a place shows no SnackBar', (tester) async {
      final h = HomeHarness(
        events: threeStopsToday(),
        places: FakePlacesRepository(
          seed: [fxSaved('p1', name: 'Oak Clinic', isPinned: true)],
        ),
        configure: assistedOn,
      );
      h.announcer.gated = true;
      await _pumpAssisted(tester, h);

      await tester.tap(find.text('Take me there'));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('Oak Clinic'));
      await tester.pump();
      await tester.pump();

      expect(h.announcer.spoken, hasLength(1));
      expect(find.text(_mapsFailed), findsNothing);
      h.announcer.release();
      await tester.pumpAndSettle();
      expect(h.maps.calls, hasLength(1));
    });
  });
}
