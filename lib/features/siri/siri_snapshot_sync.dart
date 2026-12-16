import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/announce/current_area_resolver_provider.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder_provider.dart';
import 'package:navigatemyday/data/maps/car_maps_urls.dart';
import 'package:navigatemyday/data/maps/url_maps_launcher.dart';
import 'package:navigatemyday/data/siri/models/siri_snapshot.dart';
import 'package:navigatemyday/data/siri/siri_snapshot_publisher_provider.dart';
import 'package:navigatemyday/features/assisted_care/providers/assisted_care_places_provider.dart';
import 'package:navigatemyday/features/assisted_care/providers/assisted_care_stops_provider.dart';
import 'package:navigatemyday/features/home/providers/home_stops_provider.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/siri/siri_announcements.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_builder.dart';

// Hand-written, not @riverpod: url_launcher breaks riverpod_generator (see
// build.yaml).
final directionsUriBuilderProvider = Provider<DirectionsUriBuilder>(
  (ref) => UrlMapsLauncher().directionsUri,
);

// Hand-written for the same reason. Test seam for the CarPlay URLs.
final carMapsUrlsProvider = Provider<CarUrlsBuilder>(
  (ref) => CarMapsUrls().build,
);

/// Keeps the Siri and CarPlay snapshot current: publishes it when the stops
/// (Home's, or Assisted Care's when that mode is on), the saved places, the
/// CarPlay places, or the maps app / default travel mode / announce setting
/// change. With Announce destination on it also computes the spoken sentences
/// (M12) before publishing: test seam `addressGeocoderProvider`.
class SiriSnapshotSync {
  SiriSnapshotSync(this._container, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final ProviderContainer _container;
  final DateTime Function() _clock;
  final List<ProviderSubscription<Object?>> _subs = [];

  static final _epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  SiriSnapshot? _lastPublished;

  /// The last snapshot tried (also when the publish failed), so a failing
  /// publisher is not hammered by the follow-up notifications one change
  /// causes. Cleared by a primary-source change (retry).
  SiriSnapshot? _attempted;
  bool _publishing = false;
  bool _dirty = false;
  bool _scheduled = false;
  bool _disposed = false;
  Timer? _timer;

  /// Bumped by every source change. A publish that awaited announcement
  /// geocoding drops its snapshot when this moved: the newer state wins.
  int _changeSeq = 0;

  void start() {
    if (_subs.isNotEmpty || _disposed) return;
    // Primary sources: a change here also retries a failed publish.
    _subs
      ..add(
        _container.listen(
          homeStopsProvider,
          (_, _) => _maybePublish(retry: true),
          fireImmediately: true,
        ),
      )
      ..add(
        _container.listen(
          savedPlacesProvider,
          (_, _) => _maybePublish(retry: true),
          fireImmediately: true,
        ),
      )
      ..add(
        _container.listen(
          settingsNotifierProvider,
          (_, _) => _maybePublish(retry: true),
          fireImmediately: true,
        ),
      )
      // Derived sources (CarPlay stops and places, M10). Held here so the
      // autoDispose providers stay alive; their updates echo the primary ones
      // a turn later, so they never retry a failed publish.
      ..add(
        _container.listen(
          assistedCareStopsProvider,
          (_, _) => _maybePublish(),
          fireImmediately: true,
        ),
      )
      ..add(
        _container.listen(
          assistedCarePlacesProvider,
          (_, _) => _maybePublish(),
          fireImmediately: true,
        ),
      )
      ..add(
        _container.listen(
          placeEntriesProvider,
          (_, _) => _maybePublish(),
          fireImmediately: true,
        ),
      );
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    for (final sub in _subs) {
      sub.close();
    }
    _subs.clear();
  }

  /// One source change notifies several listeners (saved places, place
  /// entries, Assisted Care places), and a dependent provider may not have
  /// recomputed yet when the first one fires. Defer to a later event-loop turn
  /// (after the provider updates settle) so one change publishes one
  /// consistent snapshot. A [retry] notification (primary source) also clears
  /// the failed-attempt memory.
  void _maybePublish({bool retry = false}) {
    if (_disposed) return;
    // Derived-source echoes (CarPlay stops/places) also bump this, so a geocoding
    // publish can be dropped once and re-run via the dirty flag: bounded and
    // cheap thanks to the geocoder cache, not a livelock.
    _changeSeq++;
    if (retry) _attempted = null;
    if (_scheduled) return;
    _scheduled = true;
    _timer = Timer(Duration.zero, () {
      _timer = null;
      _scheduled = false;
      if (_disposed) return;
      if (_publishing) {
        _dirty = true;
        return;
      }
      unawaited(_run());
    });
  }

  Future<void> _run() async {
    _publishing = true;
    try {
      do {
        _dirty = false;
        try {
          await _publishIfChanged();
        } catch (e) {
          debugPrint('Siri snapshot sync failed: ${e.runtimeType}');
        }
      } while (_dirty && !_disposed);
    } finally {
      _publishing = false;
    }
  }

  Future<void> _publishIfChanged() async {
    final seq = _changeSeq;
    final placesAsync = _container.read(savedPlacesProvider);
    if (placesAsync.isLoading &&
        !placesAsync.hasValue &&
        !placesAsync.hasError) {
      return; // wait for the places to load
    }
    // `.value` never throws: on loading or error it returns the last data, or
    // null, so fall back to [] in that case.
    final places = placesAsync.value ?? const [];
    final settings = _container.read(settingsNotifierProvider);
    // CarPlay and Siri follow the phone's mode (M10): Assisted Care's stops
    // and places when it is on, else Home's stops and all places.
    final assisted = settings.assistedCareEnabled;
    final stops = assisted
        ? _container.read(assistedCareStopsProvider)
        : _container.read(homeStopsProvider).stops;
    final carPlaces = assisted
        ? _container.read(assistedCarePlacesProvider).entries
        : selectCarPlaces(
            _container.read(placeEntriesProvider).value ?? const [],
          );
    // Only with the setting on: no geocoding (and no await) otherwise.
    Map<String, String> announcements = const {};
    if (settings.announceDestination) {
      announcements = await computeSiriAnnouncements(
        stops: stops,
        places: places,
        carPlaces: carPlaces,
        geocoder: _container.read(addressGeocoderProvider),
        areaResolver: _container.read(currentAreaResolverProvider),
      );
      // A change arrived while geocoding: this state is stale. Its own
      // notification (timer or dirty flag) re-runs with the latest state.
      if (_disposed || seq != _changeSeq) return;
    }
    final snapshot = buildSiriSnapshot(
      announcements: announcements,
      stops: stops,
      places: places,
      carPlaces: carPlaces,
      settings: settings,
      directionsUri: _container.read(directionsUriBuilderProvider),
      carUrls: _container.read(carMapsUrlsProvider),
      now: _clock(),
    );
    final comparable = snapshot.copyWith(updatedAt: _epoch);
    final last = _lastPublished;
    if (last != null && last.copyWith(updatedAt: _epoch) == comparable) {
      return;
    }
    if (_attempted == comparable) return;
    _attempted = comparable;
    final result = await _container
        .read(siriSnapshotPublisherProvider)
        .publish(snapshot);
    if (result.isOk) {
      _lastPublished = snapshot;
    } else {
      debugPrint('Siri snapshot publish failed: ${result.errorOrNull}');
    }
  }
}
