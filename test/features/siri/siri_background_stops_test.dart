// publishSiriStopsInBackground (B12-R3, B12-R4): a background run publishes the
// Siri and CarPlay stops of the cached events, as Home would pick them.
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/announce/current_area_resolver.dart';
import 'package:navigatemyday/data/announce/current_area_resolver_provider.dart';
import 'package:navigatemyday/data/calendars/models/calendar_choice.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/fakes/fake_location_service.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/fakes/fake_siri_snapshot_publisher.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder_provider.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/maps/maps_app_preference.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/siri/siri_snapshot_publisher_provider.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/siri/siri_announcements.dart';
import 'package:navigatemyday/features/siri/siri_background_stops.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_builder.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_sync.dart';

import '../../fixtures/siri_fixtures.dart';

/// Fixed "now" of every case: 12:00 UTC.
final _now = DateTime.utc(2026, 11, 18, 12);

/// Stands in for a directions builder that breaks.
Uri? _throwingDirections({
  required String address,
  required TravelMode mode,
  MapsAppPreference? app,
  bool autoStart = false,
}) => throw StateError('directions');

CalendarEvent _event(
  String id, {
  required String title,
  required DateTime start,
  required DateTime end,
  String? location = '1 Main St',
  String calendarId = 'google_primary',
  TravelMode? mode,
}) => CalendarEvent(
  id: id,
  title: title,
  location: location,
  startsAt: start,
  endsAt: end,
  calendarId: calendarId,
  calendarName: 'Primary',
  colorValue: 0xFF2563EB,
  travelModeOverride: mode,
);

/// Cached events around [_now]: A has ended, B is driving, C walks (its own
/// mode), D is all-day, E is on a calendar that is not chosen, F has no place.
final _events = <CalendarEvent>[
  _event(
    'a',
    title: 'Ended',
    location: '1 A St',
    start: DateTime.utc(2026, 11, 18, 11),
    end: DateTime.utc(2026, 11, 18, 12), // ends exactly at now
  ),
  _event(
    'b',
    title: 'Driving B',
    location: '2 B St',
    start: DateTime.utc(2026, 11, 18, 12, 30),
    end: DateTime.utc(2026, 11, 18, 13),
  ),
  _event(
    'c',
    title: 'Walking C',
    location: '3 C St',
    start: DateTime.utc(2026, 11, 18, 14),
    end: DateTime.utc(2026, 11, 18, 15),
    mode: TravelMode.walking,
  ),
  CalendarEvent(
    id: 'd',
    title: 'All day',
    location: '4 D St',
    startsAt: DateTime(2026, 11, 18),
    endsAt: DateTime(2026, 11, 19),
    isAllDay: true,
    calendarId: 'google_primary',
    calendarName: 'Primary',
    colorValue: 0xFF2563EB,
  ),
  _event(
    'e',
    title: 'Other calendar',
    location: '5 E St',
    start: DateTime.utc(2026, 11, 18, 12, 45),
    end: DateTime.utc(2026, 11, 18, 13, 15),
    calendarId: 'other_cal',
  ),
  _event(
    'f',
    title: 'No place',
    location: null,
    start: DateTime.utc(2026, 11, 18, 13, 30),
    end: DateTime.utc(2026, 11, 18, 14, 30),
  ),
];

AppSettings _settings({bool assisted = false, bool announce = false}) =>
    AppSettings.initial(
      platform: TargetPlatform.iOS,
      use24HourTime: false,
    ).copyWith(
      activeSource: CalendarSource.google,
      choicesBySource: {
        CalendarSource.google: const CalendarChoice(
          primaryId: 'google_primary',
        ),
      },
      assistedCareEnabled: assisted,
      announceDestination: announce,
    );

ProviderContainer _container(
  FakeSiriSnapshotPublisher publisher, {
  DirectionsUriBuilder? directionsUri,
}) {
  final c = ProviderContainer(
    overrides: [
      siriSnapshotPublisherProvider.overrideWithValue(publisher),
      directionsUriBuilderProvider.overrideWithValue(directionsUri ?? fakeUri),
      carMapsUrlsProvider.overrideWithValue(fakeCarUrls),
      addressGeocoderProvider.overrideWithValue(FakeAddressGeocoder()),
      currentAreaResolverProvider.overrideWithValue(
        CurrentAreaResolver(
          FakeLocationService(position: null),
          FakeAddressGeocoder(),
        ),
      ),
      clockProvider.overrideWithValue(FixedClock(_now)),
    ],
    retry: noProviderRetry,
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  test(
    'B12-R3a: a background run publishes the stops of the cached events '
    'in Home order, with ended, hidden and placeless ones left out',
    () async {
      final publisher = FakeSiriSnapshotPublisher();

      await publishSiriStopsInBackground(
        _container(publisher),
        events: _events,
        settings: _settings(),
        now: _now,
        isCancelled: () => false,
      );

      expect(publisher.updates, hasLength(1));
      final update = publisher.updates.single;
      expect(update.version, 1);
      expect(update.updatedAt, _now);
      expect(update.updatedAt.isUtc, isTrue);

      expect(update.nextStop?.title, 'Driving B');
      expect(update.stops.map((s) => s.title), ['Driving B', 'Walking C']);
      expect(update.stops[0].url, contains('m=driving'));
      expect(update.stops[1].url, contains('m=walking'));

      final b = update.stops[0];
      expect(b.startsAt, DateTime.utc(2026, 11, 18, 12, 30));
      expect(b.startsAt!.isUtc, isTrue);
      expect(b.endsAt, DateTime.utc(2026, 11, 18, 13));
      expect(b.endsAt!.isUtc, isTrue);

      expect(update.upcomingStops.first.carUrl, contains('2%20B%20St'));
      expect(update.nextStop?.announcement, isNull);
      expect(update.stops.every((s) => s.announcement == null), isTrue);

      // Announce destination on: the next stop carries the sentence
      // computeSiriAnnouncements gives for it (no places).
      final announcing = FakeSiriSnapshotPublisher();
      await publishSiriStopsInBackground(
        _container(announcing),
        events: _events,
        settings: _settings(announce: true),
        now: _now,
        isCancelled: () => false,
      );
      final expected = (await computeSiriAnnouncements(
        stops: [
          HomeStop(
            eventId: 'b',
            title: 'Driving B',
            address: '2 B St',
            startsAt: DateTime.utc(2026, 11, 18, 12, 30),
            endsAt: DateTime.utc(2026, 11, 18, 13),
            travelMode: TravelMode.driving,
          ),
        ],
        places: const [],
        carPlaces: const [],
        geocoder: FakeAddressGeocoder(),
        areaResolver: CurrentAreaResolver(
          FakeLocationService(position: null),
          FakeAddressGeocoder(),
        ),
      ))[SiriAnnouncementKeys.stop('b')];
      expect(expected, isNotNull);
      expect(announcing.updates.single.nextStop?.announcement, expected);
    },
  );

  group('B12-R4a: no publish', () {
    // Each row: a run that must publish nothing, or one attempt when the
    // publisher fails. None of them may throw.
    final rows =
        <
          ({
            String label,
            AppSettings settings,
            bool Function() isCancelled,
            FakeSiriSnapshotPublisher publisher,
            DirectionsUriBuilder? directionsUri,
            int attempts,
          })
        >[
          (
            label: 'Assisted Care: nothing published',
            settings: _settings(assisted: true),
            isCancelled: () => false,
            publisher: FakeSiriSnapshotPublisher(),
            directionsUri: null,
            attempts: 0,
          ),
          (
            label: 'cancelled: nothing published',
            settings: _settings(),
            isCancelled: () => true,
            publisher: FakeSiriSnapshotPublisher(),
            directionsUri: null,
            attempts: 0,
          ),
          (
            label: 'publisher fails: one attempt, no throw',
            settings: _settings(),
            isCancelled: () => false,
            publisher: FakeSiriSnapshotPublisher(
              failure: const AppFailure.offline(),
            ),
            directionsUri: null,
            attempts: 1,
          ),
          (
            label: 'directions builder throws: nothing published',
            settings: _settings(),
            isCancelled: () => false,
            publisher: FakeSiriSnapshotPublisher(),
            directionsUri: _throwingDirections,
            attempts: 0,
          ),
        ];

    for (final row in rows) {
      test('B12-R4a: ${row.label}', () async {
        await publishSiriStopsInBackground(
          _container(row.publisher, directionsUri: row.directionsUri),
          events: _events,
          settings: row.settings,
          now: _now,
          isCancelled: row.isCancelled,
        );

        expect(row.publisher.updates, hasLength(row.attempts));
      });
    }
  });
}
