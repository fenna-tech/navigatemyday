import 'package:navigatemyday/data/maps/car_maps_urls.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/siri/models/siri_snapshot.dart';
import 'package:navigatemyday/features/events/event_time_format.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/places/places_selection.dart';

/// Builds the directions URL for an address; matches
/// `UrlMapsLauncher.directionsUri`.
typedef DirectionsUriBuilder = Uri? Function({
  required String address,
  required TravelMode mode,
  MapsAppPreference? app,
});

/// CarPlay shows at most this many stops under "Upcoming" (M10).
const int carPlayMaxStops = 3;

/// All [entries] (private and shared) in Places order: pinned, mine, then each
/// group's section (`buildPlacesSections` with no query and the All filter).
/// Entries with a blank address are dropped. This is the CarPlay place list
/// when Assisted Care is off.
List<PlaceEntry> selectCarPlaces(List<PlaceEntry> entries) {
  final sections = buildPlacesSections(
    entries,
    query: '',
    filter: PlacesFilter.all,
  );
  return [
    for (final e in [
      ...sections.pinned,
      ...sections.mine,
      for (final section in sections.shared) ...section.places,
    ])
      if (e.address.trim().isNotEmpty) e,
  ];
}

/// Builds the snapshot the iOS App Intents and CarPlay read.
///
/// [stops] is the stop list the caller chose (Home's, or Assisted Care's):
/// the first is Siri's `nextStop`, the first [carPlayMaxStops] are CarPlay's
/// `upcomingStops`. [places] are all saved places for Siri; [carPlaces] are
/// the places CarPlay lists (already chosen and ordered by the caller). Siri
/// entries carry the same directions URL the app itself opens; CarPlay
/// entries carry [carUrls] (always driving). Entries without a buildable URL
/// are dropped (Swift rejects the snapshot if an entry lacks `url`/`carUrl`).
/// Stop times are labelled like Home: `EventTimeFormat.time` with the
/// 24-hour setting.
SiriSnapshot buildSiriSnapshot({
  required List<HomeStop> stops,
  required List<SavedPlace> places,
  List<PlaceEntry> carPlaces = const [],
  required AppSettings settings,
  required DirectionsUriBuilder directionsUri,
  CarUrlsBuilder? carUrls,
  required DateTime now,
}) {
  final buildCarUrls = carUrls ?? CarMapsUrls().build;
  final timeFormat = EventTimeFormat(use24HourTime: settings.use24HourTime);

  SiriStop? nextStop;
  if (stops.isNotEmpty) {
    final stop = stops.first;
    final uri = directionsUri(
      address: stop.address,
      mode: stop.travelMode,
      app: settings.mapsApp,
    );
    if (uri != null) {
      nextStop = SiriStop(
        title: stop.title,
        address: stop.address.trim(),
        url: uri.toString(),
      );
    }
  }

  final siriPlaces = <SiriPlace>[];
  for (final place in places) {
    final uri = directionsUri(
      address: place.address,
      mode: settings.defaultTravelMode,
      app: settings.mapsApp,
    );
    if (uri == null) continue;
    siriPlaces.add(
      SiriPlace(
        id: place.id,
        name: place.name,
        address: place.address.trim(),
        url: uri.toString(),
      ),
    );
  }

  final upcoming = <SiriCarStop>[];
  for (final stop in stops.take(carPlayMaxStops)) {
    final urls = buildCarUrls(stop.address, settings.mapsApp);
    if (urls == null) continue;
    upcoming.add(
      SiriCarStop(
        title: stop.title,
        address: stop.address.trim(),
        timeLabel: timeFormat.time(stop.startsAt),
        carUrl: urls.carUrl,
        carFallbackUrl: urls.carFallbackUrl,
      ),
    );
  }

  final siriCarPlaces = <SiriCarPlace>[];
  for (final entry in carPlaces) {
    final urls = buildCarUrls(entry.address, settings.mapsApp);
    if (urls == null) continue;
    siriCarPlaces.add(
      SiriCarPlace(
        id: entry.id,
        name: entry.name,
        address: entry.address.trim(),
        carUrl: urls.carUrl,
        carFallbackUrl: urls.carFallbackUrl,
      ),
    );
  }

  return SiriSnapshot(
    updatedAt: now.toUtc(),
    mapsApp: settings.mapsApp.name,
    nextStop: nextStop,
    places: siriPlaces,
    upcomingStops: upcoming,
    carPlaces: siriCarPlaces,
  );
}
