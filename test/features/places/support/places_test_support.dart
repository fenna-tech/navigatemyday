import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/fakes/fake_address_search.dart';
import 'package:navigatemyday/data/fakes/fake_destination_announcer.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/geocoding/geo_point.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/groups_repository.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/maps/maps_launcher_provider.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/models/address_models.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/places_providers.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/groups/providers/groups_state.dart';
import 'package:navigatemyday/features/places/places_page.dart';
import 'package:navigatemyday/features/places/widgets/place_editor_sheet.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_toast.dart';
import 'package:navigatemyday/ui/large_title_bar.dart';
import 'package:navigatemyday/ui/pin_button.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';

import '../../../fixtures/announce_fixtures.dart';
import '../../../fixtures/places_fixtures.dart';
import '../../../fixtures/settings_fixtures.dart';
import '../../../support/override_utils.dart';

final List<PlacesHarness> _liveHarnesses = <PlacesHarness>[];

/// `testWidgets` for tests that use a [PlacesHarness] with the page: after the
/// body it clears every harness toast queue and the announcer's dedupe timers,
/// so no timer is pending when the framework checks invariants (before
/// `addTearDown` callbacks run).
void placesWidgets(
  String description,
  Future<void> Function(WidgetTester tester) body, {
  String? skip,
}) {
  if (skip != null) {
    // A widget test cannot take a reason, a plain test can: the body is kept
    // so the skipped expectation still compiles and documents the rule.
    test(description, () {}, skip: skip);
    return;
  }
  testWidgets(description, (tester) async {
    try {
      await body(tester);
    } finally {
      for (final h in _liveHarnesses) {
        h.toasts.clear();
      }
      _liveHarnesses.clear();
      // The announcer's dedupe timers (1 s) would still be pending.
      A11yAnnouncer.reset();
    }
  });
}

/// Every Places dependency as a fake, behind one [ProviderContainer].
///
/// [places] defaults to an empty store; [groups] to an empty Groups
/// repository. The page itself runs the first Groups sync (Q14), so groups
/// seeded in [groups] show up after the first settled pump.
class PlacesHarness {
  PlacesHarness({
    List<SavedPlace> places = const [],
    FakePlacesRepository? repo,
    AddressSearch? search,
    FakeMapsLauncher? maps,
    FakeGroupsRepository? groups,
    GroupsRepository? groupsOverride,
    DateTime? now,
    FakeDestinationAnnouncer? announcer,
    FakeAddressGeocoder? geocoder,
  }) : repo =
           repo ??
           FakePlacesRepository(
             seed: places,
             clock: FixedClock(now ?? fxPlacesNow),
           ),
       search = search ?? FakeAddressSearch(),
       maps = maps ?? FakeMapsLauncher(),
       groups = groups ?? FakeGroupsRepository.empty(),
       announcer = announcer ?? FakeDestinationAnnouncer(),
       geocoder = geocoder ?? FakeAddressGeocoder() {
    container = ProviderContainer(
      overrides: dedupeOverrides([
        ...fxAnnounceOverrides(
          announcer: this.announcer,
          geocoder: this.geocoder,
        ),
        placesRepositoryProvider.overrideWithValue(this.repo),
        addressSearchProvider.overrideWithValue(this.search),
        mapsLauncherProvider.overrideWithValue(this.maps),
        ...fxSettingsOverrides(settings: fxDemoSettings()),
        clockProvider.overrideWithValue(FixedClock(now ?? fxPlacesNow)),
        groupsRepositoryProvider.overrideWithValue(
          groupsOverride ?? this.groups,
        ),
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
    addTearDown(toasts.dispose);
    _liveHarnesses.add(this);
  }

  final FakePlacesRepository repo;
  final AddressSearch search;
  final FakeMapsLauncher maps;
  final FakeGroupsRepository groups;

  /// Records what Announce destination speaks (never real speech).
  final FakeDestinationAnnouncer announcer;
  final FakeAddressGeocoder geocoder;
  late final ProviderContainer container;

  /// The toast queue the page shows through the [ToastHost] of [placesApp]
  /// (V-SYS-6). Cleared at teardown so no toast timer outlives the test.
  final ToastController toasts = ToastController();

  SettingsNotifier get settings =>
      container.read(settingsNotifierProvider.notifier);

  GroupsNotifier get groupsNotifier =>
      container.read(groupsNotifierProvider.notifier);

  GroupsState get groupsState => container.read(groupsNotifierProvider);

  /// The deterministic fake search (when [search] is one).
  FakeAddressSearch get fakeSearch => search as FakeAddressSearch;

  /// Every shared place currently held by the Groups state.
  List<GroupPlace> get sharedPlaces => [
    for (final list in groupsState.places.values) ...list,
  ];

  /// Private places currently stored, in creation order.
  Future<List<SavedPlace>> stored() async => (await repo.getAll()).valueOrNull!;
}

/// A localized, themed app around [child]. With [toasts] the app hosts the
/// toast layer (the page shows "Pinned to Home" and "Place saved" there).
Widget placesApp(
  Widget child, {
  double textScale = 1.0,
  ThemeData? theme,
  ToastController? toasts,
  EdgeInsets viewInsets = EdgeInsets.zero,
}) {
  return MaterialApp(
    theme: theme ?? AppTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        viewInsets: viewInsets,
      ),
      child: toasts == null
          ? child!
          : ToastHost(controller: toasts, child: child!),
    ),
    home: Scaffold(body: child),
  );
}

/// Pumps [PlacesPage] on a tall phone-width surface and settles it.
Future<void> pumpPlacesPage(
  WidgetTester tester,
  PlacesHarness h, {
  double textScale = 1.0,
  ThemeData? theme,
  Size size = const Size(800, 2400),
  EdgeInsets viewInsets = EdgeInsets.zero,
  Widget Function(Widget page)? wrap,
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: h.container,
      child: placesApp(
        wrap == null ? const PlacesPage() : wrap(const PlacesPage()),
        textScale: textScale,
        theme: theme,
        toasts: h.toasts,
        viewInsets: viewInsets,
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}

/// Pumps [PlaceEditorSheet] inline (not in a route), for tests that do not
/// need the page behind it.
Future<void> pumpEditor(
  WidgetTester tester,
  PlacesHarness h, {
  PlaceEntry? entry,
  double textScale = 1.0,
  Size size = const Size(800, 2400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: h.container,
      child: placesApp(PlaceEditorSheet(entry: entry), textScale: textScale),
    ),
  );
  await tester.pumpAndSettle();
}

/// The editor's text fields in order: name, address, phrase (private only).
Finder editorField(int index) => find
    .descendant(
      of: find.byType(PlaceEditorSheet),
      matching: find.byType(TextField),
    )
    .at(index);

Finder get nameField => editorField(0);
Finder get addressField => editorField(1);
Finder get phraseField => editorField(2);

String fieldText(WidgetTester tester, Finder field) =>
    tester.widget<TextField>(field).controller!.text;

/// The search field of the page (the only TextField outside the editor).
Finder get searchField => find.descendant(
  of: find.byType(PlacesPage),
  matching: find.byType(TextField),
);

/// Opens the editor of the row named [name] by tapping its name.
Future<void> openRow(WidgetTester tester, String name) async {
  await tester.tap(find.text(name), warnIfMissed: false);
  await tester.pumpAndSettle();
}

/// The [AppButton] labelled [label]. A primary button builds its label twice
/// (a hidden loading twin), so `find.text` would match two widgets.
Finder appButton(String label) => find.byWidgetPredicate(
  (w) => w is AppButton && w.label == label,
  description: 'AppButton "$label"',
);

/// The [label] button of the confirmation sheet on top (unpin, delete, discard,
/// move), not a same-named button of the editor behind it.
Finder sheetButton(String label) => find.descendant(
  of: find.byType(SheetWithActions),
  matching: appButton(label),
);

/// The v2 pin button of the row named [name].
Finder pinButton(String name) => find.byWidgetPredicate(
  (w) => w is PinButton && w.placeName == name,
  description: 'PinButton for "$name"',
);

/// Taps "+" and waits for the sheet.
Future<void> openAddSheet(WidgetTester tester) async {
  await tester.tap(find.byType(LargeTitleBarAction));
  await tester.pumpAndSettle();
}

/// Taps the Save button of the open editor and settles.
Future<void> tapSave(WidgetTester tester) async {
  // Save enables on a rebuild after the last edit (V-PL-14).
  await tester.pump();
  await tester.tap(appButton('Save'));
  await tester.pumpAndSettle();
}

/// Taps the pin button of the row named [name] and settles.
Future<void> tapPin(WidgetTester tester, String name) async {
  await tester.tap(pinButton(name));
  await tester.pumpAndSettle();
}

/// Types into the address field (focusing it first) and waits past the
/// 300 ms debounce so the suggestions arrive.
Future<void> typeAddress(WidgetTester tester, String text) async {
  await tester.tap(addressField);
  await tester.enterText(addressField, text);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump();
}

/// The y of the top-left corner of the first widget matching [finder].
double topOf(WidgetTester tester, Finder finder) =>
    tester.getTopLeft(finder.first).dy;

// ---------------------------------------------------------------------------
// Scripted fakes: the test decides when and what each call answers.
// ---------------------------------------------------------------------------

/// An [AddressSearch] whose answers the test controls.
///
/// By default `suggest` returns no suggestions and `details` is not found.
/// Set [onSuggest] / [onDetails] to answer (return a Completer's future to
/// answer later). Session tokens are `tok-1`, `tok-2`, ...
class ScriptedAddressSearch implements AddressSearch {
  Future<Result<List<AddressSuggestion>, AppFailure>> Function(String query)?
  onSuggest;
  Future<Result<AddressDetails, AppFailure>> Function(String placeId)?
  onDetails;

  int _tokens = 0;
  final List<({String query, String token, CancelToken? cancel})> suggestCalls =
      [];
  final List<({String placeId, String token, CancelToken? cancel})>
  detailsCalls = [];

  @override
  String newSessionToken() => 'tok-${++_tokens}';

  @override
  Future<Result<List<AddressSuggestion>, AppFailure>> suggest(
    String query, {
    required String sessionToken,
    String? languageCode,
    GeoPoint? near,
    CancelToken? cancelToken,
  }) {
    suggestCalls.add((query: query, token: sessionToken, cancel: cancelToken));
    final handler = onSuggest;
    return handler != null
        ? handler(query)
        : Future.value(const Ok(<AddressSuggestion>[]));
  }

  @override
  Future<Result<AddressDetails, AppFailure>> details(
    String placeId, {
    required String sessionToken,
    String? languageCode,
    CancelToken? cancelToken,
  }) {
    detailsCalls.add((
      placeId: placeId,
      token: sessionToken,
      cancel: cancelToken,
    ));
    final handler = onDetails;
    return handler != null
        ? handler(placeId)
        : Future.value(
            const Err(AppFailure.notFound(debugMessage: 'no details')),
          );
  }
}

/// A suggestion whose full text is [full].
AddressSuggestion fxSuggestion(String id, String full) {
  final comma = full.indexOf(',');
  return AddressSuggestion(
    placeId: id,
    primaryText: comma < 0 ? full : full.substring(0, comma),
    secondaryText: comma < 0 ? null : full.substring(comma + 1).trim(),
    fullText: full,
  );
}

/// A [FakeGroupsRepository] whose place writes wait for [gate] when it is set.
class GatedGroupsRepository extends FakeGroupsRepository {
  GatedGroupsRepository({super.seeded = false});

  /// When set, `createPlace`, `updatePlace` and `deletePlace` wait for it.
  Completer<void>? gate;

  @override
  Future<Result<GroupPlace, AppFailure>> createPlace(
    String groupId, {
    String? id,
    required String name,
    required String address,
  }) async {
    await gate?.future;
    return super.createPlace(groupId, id: id, name: name, address: address);
  }

  @override
  Future<Result<GroupPlace, AppFailure>> updatePlace(
    String groupId,
    String placeId, {
    String? name,
    String? address,
  }) async {
    await gate?.future;
    return super.updatePlace(groupId, placeId, name: name, address: address);
  }

  @override
  Future<Result<void, AppFailure>> deletePlace(
    String groupId,
    String placeId,
  ) async {
    await gate?.future;
    return super.deletePlace(groupId, placeId);
  }
}

/// A [FakePlacesRepository] whose `create` and `update` wait for [gate] when
/// it is set, so a test can look at the saving state.
class GatedPlacesRepository extends FakePlacesRepository {
  GatedPlacesRepository({super.seed, super.clock});

  Completer<void>? gate;
  int createCalls = 0;
  int updateCalls = 0;

  @override
  Future<Result<SavedPlace, AppFailure>> create({
    String? id,
    required String name,
    required String address,
    double? lat,
    double? lng,
    String? googlePlaceId,
    PlaceCategory category = PlaceCategory.other,
    String? icon,
    bool pin = false,
    String? siriPhrase,
  }) async {
    createCalls++;
    await gate?.future;
    return super.create(
      id: id,
      name: name,
      address: address,
      lat: lat,
      lng: lng,
      googlePlaceId: googlePlaceId,
      category: category,
      icon: icon,
      pin: pin,
      siriPhrase: siriPhrase,
    );
  }

  @override
  Future<Result<SavedPlace, AppFailure>> update(SavedPlace place) async {
    updateCalls++;
    await gate?.future;
    return super.update(place);
  }
}

/// A [FakePlacesRepository] whose `watchAll` emits only what the test pushes
/// with [emit] (nothing at first: the loading state).
class ControlledPlacesRepository extends FakePlacesRepository {
  ControlledPlacesRepository({super.seed});

  final StreamController<Result<List<SavedPlace>, AppFailure>> _controller =
      StreamController<Result<List<SavedPlace>, AppFailure>>.broadcast();

  void emit(Result<List<SavedPlace>, AppFailure> result) =>
      _controller.add(result);

  @override
  Stream<Result<List<SavedPlace>, AppFailure>> watchAll() => _controller.stream;
}

/// Counts deletes and fails the first [failures] of them.
class FlakyDeletePlacesRepository extends FakePlacesRepository {
  FlakyDeletePlacesRepository({super.seed, this.failures = 0});

  int failures;
  int deleteCalls = 0;

  @override
  Future<Result<void, AppFailure>> delete(
    String id, {
    bool keepPin = false,
  }) async {
    deleteCalls++;
    if (failures > 0) {
      failures--;
      return const Err(AppFailure.storage(debugMessage: 'disk'));
    }
    return super.delete(id, keepPin: keepPin);
  }
}
