// Shared setup for the Starting directions tests (R10): the rule suite, the
// destination factories and the rewritten entry-point tests.
//
// `pumpDirectionsHost` pumps a one-button host ("Go") that calls
// `showStartDirections` over fakes: no real TTS, geocoder, Maps or clock.
// `directionsTest` is the `testWidgets` wrapper for it; it sets the platform
// inside the body (a tearDown reset runs after the binding's invariant check)
// and drains the timers that outlive the tree.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/fakes/fake_destination_announcer.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/directions/directions_destination.dart';
import 'package:navigatemyday/features/directions/start_directions_flow.dart';
import 'package:navigatemyday/features/directions/widgets/directions_handoff_view.dart';
import 'package:navigatemyday/data/announce/announcement_text.dart'
    show PlaceAnnounceTarget;
import 'package:navigatemyday/features/events/event_leave_by.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/data/maps/maps_launcher_provider.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder_provider.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_toast.dart';

import '../../fixtures/announce_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/override_utils.dart';

/// "Now" of [eventDestination] (local time, so the leave-by text is stable).
final DateTime directionsNow = DateTime(2026, 11, 17, 9);

/// Start of [eventDestination]: two hours after [directionsNow].
final DateTime directionsEventStart = DateTime(2026, 11, 17, 11);

/// A [FakeMapsLauncher] whose launch throws.
class ThrowingMapsLauncher extends FakeMapsLauncher {
  @override
  Future<bool> openDirections({
    required String address,
    required TravelMode mode,
    MapsAppPreference? app,
    bool autoStart = false,
    String? googlePlaceId,
  }) async {
    await super.openDirections(
      address: address,
      mode: mode,
      app: app,
      autoStart: autoStart,
      googlePlaceId: googlePlaceId,
    );
    throw StateError('no maps');
  }
}

/// A [FakeMapsLauncher] that waits for [complete] before it answers.
class GatedMapsLauncher extends FakeMapsLauncher {
  final Completer<bool> gate = Completer<bool>();

  /// Answers the pending launch.
  void complete(bool opened) => gate.complete(opened);

  @override
  Future<bool> openDirections({
    required String address,
    required TravelMode mode,
    MapsAppPreference? app,
    bool autoStart = false,
    String? googlePlaceId,
  }) async {
    await super.openDirections(
      address: address,
      mode: mode,
      app: app,
      autoStart: autoStart,
      googlePlaceId: googlePlaceId,
    );
    return gate.future;
  }
}

/// A geocoder whose forward lookup waits for [complete] ("slow" geocoder).
/// Its budget in the announcement text is 3 s.
class GatedAddressGeocoder implements AddressGeocoder {
  final Completer<GeocodedAddress?> gate = Completer<GeocodedAddress?>();

  /// Texts passed to [forward].
  final List<String> forwardCalls = [];

  /// Answers every pending forward lookup.
  void complete([GeocodedAddress? result]) {
    if (!gate.isCompleted) gate.complete(result);
  }

  @override
  Future<GeocodedAddress?> forward(String text) {
    forwardCalls.add(text);
    return gate.future;
  }

  @override
  Future<GeocodedAddress?> reverse(double lat, double lng) async => null;

  @override
  Future<GeoPoint?> coordinates(String text) async => null;
}

/// What a host test drives and inspects.
class DirectionsHost {
  DirectionsHost({
    required this.maps,
    required this.announcer,
    required this.geocoder,
    required this.container,
  });

  final FakeMapsLauncher maps;
  final FakeDestinationAnnouncer announcer;
  final AddressGeocoder geocoder;
  final ProviderContainer container;

  ToastController get toasts => container.read(toastControllerProvider);
}

/// Containers built by [pumpDirectionsHost]; [directionsTest] disposes them.
final List<ProviderContainer> _live = [];

/// A `testWidgets` for [pumpDirectionsHost] hosts. The platform override is
/// reset in `finally`; the tree is unmounted and the announcer's de-duplication
/// and toast timers are drained before the binding checks for pending timers.
void directionsTest(
  String description,
  Future<void> Function(WidgetTester tester) body, {
  bool semantics = false,
}) {
  testWidgets(description, (tester) async {
    A11yAnnouncer.reset();
    final handle = semantics ? tester.ensureSemantics() : null;
    try {
      await body(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 12));
    } finally {
      debugDefaultTargetPlatformOverride = null;
      for (final c in _live) {
        c.dispose();
      }
      _live.clear();
      handle?.dispose();
    }
  });
}

/// Pumps the host: a "Go" button that opens the Starting directions flow for
/// [destination]. Call it inside [directionsTest].
Future<DirectionsHost> pumpDirectionsHost(
  WidgetTester t, {
  required DirectionsDestination destination,
  bool announce = false,
  bool screenReader = false,
  double textScale = 1,
  TargetPlatform platform = TargetPlatform.iOS,
  Size size = const Size(393, 852),
  FakeMapsLauncher? maps,
  FakeDestinationAnnouncer? announcer,
  AddressGeocoder? geocoder,
  void Function(SettingsNotifier)? configure,
}) async {
  debugDefaultTargetPlatformOverride = platform;
  await t.binding.setSurfaceSize(size);
  addTearDown(() => t.binding.setSurfaceSize(null));
  final launcher = maps ?? FakeMapsLauncher();
  final speaker = announcer ?? FakeDestinationAnnouncer();
  final lookup = geocoder ?? FakeAddressGeocoder();
  final container = ProviderContainer(
    overrides: dedupeOverrides([
      ...fxSettingsOverrides(settings: fxDemoSettings()),
      ...fxAnnounceOverrides(announcer: speaker, geocoder: lookup),
      mapsLauncherProvider.overrideWithValue(launcher),
      addressGeocoderProvider.overrideWithValue(lookup),
    ]),
    retry: noProviderRetry,
  );
  _live.add(container);
  final settings = container.read(settingsNotifierProvider.notifier)
    ..setAnnounceDestination(announce);
  configure?.call(settings);
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            accessibleNavigation: screenReader,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Consumer(
            builder: (context, ref, _) => ToastHost(
              controller: ref.watch(toastControllerProvider),
              child: child!,
            ),
          ),
        ),
        home: Scaffold(
          body: Center(
            child: Consumer(
              builder: (context, ref, _) => ElevatedButton(
                onPressed: () =>
                    unawaited(showStartDirections(context, ref, destination)),
                child: const Text('Go'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await t.pump();
  return DirectionsHost(
    maps: launcher,
    announcer: speaker,
    geocoder: lookup,
    container: container,
  );
}

/// Taps "Go" and lets the sheet settle.
Future<void> openSheet(WidgetTester t) async {
  await t.tap(find.text('Go'));
  await t.pumpAndSettle();
}

/// The "Open in APP" button; any app when [app] is null (the app name
/// follows the platform: Apple Maps on iOS, Google Maps on Android).
Finder openButton([String? app]) => find.byWidgetPredicate(
  (w) =>
      w is AppButton &&
      (app == null
          ? w.label.startsWith('Open in ')
          : w.label == 'Open in $app'),
);

/// The "Cancel" button of the sheet or the hand-off view.
Finder get cancelButton => find.widgetWithText(AppButton, 'Cancel');

/// The hand-off view.
Finder get handoff => find.byType(DirectionsHandoffView);

/// The sheet title.
Finder get sheetTitle => find.text('Starting directions');

Future<void> tapOpen(WidgetTester t, {String? app}) async {
  await t.tap(openButton(app));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

Future<void> tapCancel(WidgetTester t) async {
  await t.tap(cancelButton);
  await t.pumpAndSettle();
}

/// Taps the scrim above the sheet.
Future<void> tapScrim(WidgetTester t) async {
  await t.tapAt(const Offset(10, 10));
  await t.pumpAndSettle();
}

/// The Android back action.
Future<void> pressBack(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await t.pumpAndSettle();
}

/// Taps [directionsButton] (the entry point's Directions control), waits for
/// the sheet and checks its title.
Future<void> openFromEntry(WidgetTester t, Finder directionsButton) async {
  await t.tap(directionsButton);
  await t.pumpAndSettle();
  expect(sheetTitle, findsOneWidget);
}

/// The error toast "Couldn't open Maps" is shown and no SnackBar is.
void expectErrorToast(WidgetTester t) {
  final text = AppLocalizations.of(t.element(find.byType(Scaffold).first))
      .mapsOpenFailed;
  expect(find.byType(AppToast), findsOneWidget);
  expect(find.text(text), findsOneWidget);
  expect(t.widget<AppToast>(find.byType(AppToast)).kind.name, 'error');
  expect(find.byType(SnackBar), findsNothing);
}

/// An event destination: ETA [eta] (null: unknown), raw [address], [mode],
/// starting two hours after [directionsNow].
DirectionsDestination eventDestination({
  int? eta = 18,
  String address = '  1 Main St  ',
  TravelMode mode = TravelMode.driving,
  String title = 'Dentist',
  bool etaPending = false,
}) => DirectionsDestination.fromEvent(
  title: title,
  address: address,
  startsAt: directionsEventStart,
  mode: mode,
  etaMinutes: eta,
  etaPending: etaPending,
  now: directionsNow,
);

/// A place destination: "Home Base", `  9 Oak Ave  `, default mode driving.
DirectionsDestination placeDestination({
  TravelMode mode = TravelMode.driving,
}) => DirectionsDestination(
  title: 'Home Base',
  address: '9 Oak Ave',
  mode: mode,
  target: const PlaceAnnounceTarget('Home Base'),
  leaveBy: const LeaveNow(),
);
