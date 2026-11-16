import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/siri/models/siri_snapshot.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';

/// Builds the directions URL for an address; matches
/// `UrlMapsLauncher.directionsUri`.
typedef DirectionsUriBuilder = Uri? Function({
  required String address,
  required TravelMode mode,
  MapsAppPreference? app,
});

/// Builds the snapshot the iOS App Intents read: Home's next stop and the
/// saved places, each with the same directions URL the app itself opens.
/// Entries without a buildable URL are dropped (Swift rejects the snapshot
/// if an entry lacks `url`).
SiriSnapshot buildSiriSnapshot({
  required List<HomeStop> stops,
  required List<SavedPlace> places,
  required AppSettings settings,
  required DirectionsUriBuilder directionsUri,
  required DateTime now,
}) {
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

  return SiriSnapshot(
    updatedAt: now.toUtc(),
    mapsApp: settings.mapsApp.name,
    nextStop: nextStop,
    places: siriPlaces,
  );
}
