import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/announce/current_area_resolver_provider.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder_provider.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/siri/models/siri_snapshot.dart';
import 'package:navigatemyday/data/siri/siri_snapshot_publisher_provider.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart'
    show isEventVisible;
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/home/next_up_selection.dart';
import 'package:navigatemyday/features/siri/siri_announcements.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_builder.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_sync.dart';

// Hand-written, not @riverpod (see build.yaml): it reads providers that reach
// url_launcher, like siri_snapshot_sync.dart.

/// Publishes the Siri and CarPlay stops of [events] from a background run
/// (B12), picked as Home picks them (no ETA: there is no location here).
///
/// Skipped in Assisted Care mode (its stops come from the app) and when
/// [isCancelled] turns true before the publish. Never throws: a failure is
/// logged (type only) and the previous stops stay.
Future<void> publishSiriStopsInBackground(
  ProviderContainer c, {
  required List<CalendarEvent> events,
  required AppSettings settings,
  required DateTime now,
  required bool Function() isCancelled,
}) async {
  try {
    if (settings.assistedCareEnabled || isCancelled()) return;
    final choice = settings.activeChoice;
    final selected = selectNextUp<CalendarEvent>(
      events,
      now: now,
      include: (event) => !event.isAllDay && isEventVisible(event, choice),
      key: (event) => (
        id: event.id,
        title: event.title,
        address: event.location,
        startsAt: event.startsAt,
        endsAt: event.endsAt,
      ),
    );
    final stops = [
      for (final event in selected)
        HomeStop(
          eventId: event.id,
          title: event.title,
          address: event.location!.trim(),
          startsAt: event.startsAt,
          endsAt: event.endsAt,
          travelMode: event.travelModeOverride ?? settings.defaultTravelMode,
          calendarName: event.calendarName,
        ),
    ];

    Map<String, String> announcements = const {};
    if (settings.announceDestination && stops.isNotEmpty) {
      announcements = await computeSiriAnnouncements(
        stops: stops,
        places: const [],
        carPlaces: const [],
        geocoder: c.read(addressGeocoderProvider),
        areaResolver: c.read(currentAreaResolverProvider),
      );
    }
    if (isCancelled()) return;

    final built = buildSiriStops(
      stops: stops,
      settings: settings,
      directionsUri: c.read(directionsUriBuilderProvider),
      carUrls: c.read(carMapsUrlsProvider),
      announcements: announcements,
    );
    if (isCancelled()) return;

    final result = await c
        .read(siriSnapshotPublisherProvider)
        .publishStops(
          SiriStopsUpdate(
            updatedAt: now.toUtc(),
            nextStop: built.nextStop,
            stops: built.stops,
            upcomingStops: built.upcomingStops,
          ),
        );
    if (!result.isOk) debugPrint('Siri background publish failed');
  } on Object catch (e) {
    debugPrint('Siri background publish failed: ${e.runtimeType}');
  }
}
