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
  bool autoStart,
  String? googlePlaceId,
});

/// CarPlay shows at most this many stops under "Upcoming" (M10).
const int carPlayMaxStops = 3;

/// Keys of the precomputed announcement sentences passed to
/// [buildSiriSnapshot] (M12). Stops share one key between Siri's `nextStop`
/// and CarPlay's `upcomingStops`; Siri places and CarPlay places have their
/// own namespaces so an id can never pick up the wrong place's name.
abstract final class SiriAnnouncementKeys {
  static String stop(String eventId) => 'stop:$eventId';
  static String place(String placeId) => 'place:$placeId';
  static String carPlace(String placeId) => 'carPlace:$placeId';
}

/// All [entries] (private and shared) in CarPlay order: pinned (private and
/// shared, by `pinOrder`), then the unpinned private places, then each group's
/// unpinned places (`buildPlacesSections` with no query). Entries with a blank
/// address are dropped. This is the CarPlay place list
/// when Assisted Care is off.
List<PlaceEntry> selectCarPlaces(List<PlaceEntry> entries) {
  final sections = buildPlacesSections(entries, query: '');
  return [
    for (final e in [
      ...sections.pinned,
      ...sections.mine.where((e) => !e.isPinned),
      for (final section in sections.shared)
        ...section.places.where((e) => !e.isPinned),
    ])
      if (e.address.trim().isNotEmpty) e,
  ];
}

/// The stop-derived part of the snapshot, shared with the background refresh.
///
/// `stops` are the first [carPlayMaxStops] of [stops] (in order) that have a
/// directions URL; `nextStop` is `stops.first` or null. `upcomingStops` are
/// the first [carPlayMaxStops] of [stops] that have car URLs. Every entry
/// carries the stop's start and end in UTC. Sentences come from
/// [announcements] only when `settings.announceDestination` is on.
({SiriStop? nextStop, List<SiriStop> stops, List<SiriCarStop> upcomingStops})
buildSiriStops({
  required List<HomeStop> stops,
  required AppSettings settings,
  required DirectionsUriBuilder directionsUri,
  CarUrlsBuilder? carUrls,
  Map<String, String> announcements = const {},
}) {
  final announce = settings.announceDestination;
  String? sentence(String key) {
    if (!announce) return null;
    final text = announcements[key]?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  final buildCarUrls = carUrls ?? CarMapsUrls().build;
  final timeFormat = EventTimeFormat(use24HourTime: settings.use24HourTime);

  final siriStops = <SiriStop>[];
  for (final stop in stops) {
    if (siriStops.length >= carPlayMaxStops) break;
    final uri = directionsUri(
      address: stop.address,
      mode: stop.travelMode,
      app: settings.mapsApp,
      autoStart: settings.autoStartNavigation,
    );
    if (uri == null) continue;
    siriStops.add(
      SiriStop(
        title: stop.title,
        address: stop.address.trim(),
        url: uri.toString(),
        announcement: sentence(SiriAnnouncementKeys.stop(stop.eventId)),
        startsAt: stop.startsAt.toUtc(),
        endsAt: stop.endsAt.toUtc(),
      ),
    );
  }

  final upcoming = <SiriCarStop>[];
  for (final stop in stops.take(carPlayMaxStops)) {
    final urls = buildCarUrls(
      stop.address,
      settings.mapsApp,
      autoStart: settings.autoStartNavigation,
    );
    if (urls == null) continue;
    upcoming.add(
      SiriCarStop(
        title: stop.title,
        address: stop.address.trim(),
        timeLabel: timeFormat.time(stop.startsAt),
        carUrl: urls.carUrl,
        carFallbackUrl: urls.carFallbackUrl,
        announcement: sentence(SiriAnnouncementKeys.stop(stop.eventId)),
        startsAt: stop.startsAt.toUtc(),
        endsAt: stop.endsAt.toUtc(),
      ),
    );
  }

  return (
    nextStop: siriStops.isEmpty ? null : siriStops.first,
    stops: siriStops,
    upcomingStops: upcoming,
  );
}

/// Builds the snapshot the iOS App Intents and CarPlay read.
///
/// [stops] is the stop list the caller chose (Home's, or Assisted Care's):
/// Siri's `stops` are the first [carPlayMaxStops] with a URL (`nextStop` is
/// the first of them); CarPlay's `upcomingStops` are the first
/// [carPlayMaxStops] of the list (see [buildSiriStops]). [places] are all saved places for Siri; [carPlaces] are
/// the places CarPlay lists (already chosen and ordered by the caller). Siri
/// entries carry the same directions URL the app itself opens; CarPlay
/// entries carry [carUrls] (always driving; they follow the auto-start
/// setting, S-R50). Entries without a buildable URL
/// are dropped (Swift rejects the snapshot if an entry lacks `url`/`carUrl`).
/// Stop times are labelled like Home: `EventTimeFormat.time` with the
/// 24-hour setting.
///
/// With `settings.announceDestination` on, each entry gets its sentence from
/// [announcements] (keyed by [SiriAnnouncementKeys]; computed beforehand by
/// `computeSiriAnnouncements`, so this stays pure). Missing or blank sentences
/// leave `announcement` null; with the setting off none is written and the
/// snapshot's `announce` is false.
SiriSnapshot buildSiriSnapshot({
  required List<HomeStop> stops,
  required List<SavedPlace> places,
  List<PlaceEntry> carPlaces = const [],
  required AppSettings settings,
  required DirectionsUriBuilder directionsUri,
  CarUrlsBuilder? carUrls,
  Map<String, String> announcements = const {},
  required DateTime now,
}) {
  final announce = settings.announceDestination;
  String? sentence(String key) {
    if (!announce) return null;
    final text = announcements[key]?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  final buildCarUrls = carUrls ?? CarMapsUrls().build;
  final siriStops = buildSiriStops(
    stops: stops,
    settings: settings,
    directionsUri: directionsUri,
    carUrls: carUrls,
    announcements: announcements,
  );

  final siriPlaces = <SiriPlace>[];
  for (final place in places) {
    final uri = directionsUri(
      address: place.address,
      mode: settings.defaultTravelMode,
      app: settings.mapsApp,
      autoStart: settings.autoStartNavigation,
      googlePlaceId: place.googlePlaceId,
    );
    if (uri == null) continue;
    siriPlaces.add(
      SiriPlace(
        id: place.id,
        name: place.name,
        address: place.address.trim(),
        url: uri.toString(),
        announcement: sentence(SiriAnnouncementKeys.place(place.id)),
      ),
    );
  }

  final siriCarPlaces = <SiriCarPlace>[];
  for (final entry in carPlaces) {
    final urls = buildCarUrls(
      entry.address,
      settings.mapsApp,
      autoStart: settings.autoStartNavigation,
    );
    if (urls == null) continue;
    siriCarPlaces.add(
      SiriCarPlace(
        id: entry.id,
        name: entry.name,
        address: entry.address.trim(),
        carUrl: urls.carUrl,
        carFallbackUrl: urls.carFallbackUrl,
        announcement: sentence(SiriAnnouncementKeys.carPlace(entry.id)),
      ),
    );
  }

  return SiriSnapshot(
    updatedAt: now.toUtc(),
    mapsApp: settings.mapsApp.name,
    announce: announce,
    nextStop: siriStops.nextStop,
    stops: siriStops.stops,
    places: siriPlaces,
    upcomingStops: siriStops.upcomingStops,
    carPlaces: siriCarPlaces,
  );
}
