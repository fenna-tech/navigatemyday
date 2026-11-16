import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/maps/url_maps_launcher.dart';
import 'package:navigatemyday/data/siri/models/siri_snapshot.dart';
import 'package:navigatemyday/data/siri/siri_snapshot_publisher_provider.dart';
import 'package:navigatemyday/features/home/providers/home_stops_provider.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_builder.dart';

// Hand-written, not @riverpod: url_launcher breaks riverpod_generator (see
// build.yaml).
final directionsUriBuilderProvider = Provider<DirectionsUriBuilder>(
  (ref) => UrlMapsLauncher().directionsUri,
);

/// Keeps the Siri snapshot current: publishes it when Home's next stop, the
/// saved places, or the maps app / default travel mode change.
class SiriSnapshotSync {
  SiriSnapshotSync(this._container, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final ProviderContainer _container;
  final DateTime Function() _clock;
  final List<ProviderSubscription<Object?>> _subs = [];

  static final _epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  SiriSnapshot? _lastPublished;
  bool _publishing = false;
  bool _dirty = false;
  bool _disposed = false;

  void start() {
    if (_subs.isNotEmpty || _disposed) return;
    _subs
      ..add(
        _container.listen(
          homeStopsProvider,
          (_, _) => _maybePublish(),
          fireImmediately: true,
        ),
      )
      ..add(
        _container.listen(
          savedPlacesProvider,
          (_, _) => _maybePublish(),
          fireImmediately: true,
        ),
      )
      ..add(
        _container.listen(
          settingsNotifierProvider,
          (_, _) => _maybePublish(),
          fireImmediately: true,
        ),
      );
  }

  void dispose() {
    _disposed = true;
    for (final sub in _subs) {
      sub.close();
    }
    _subs.clear();
  }

  void _maybePublish() {
    if (_disposed) return;
    if (_publishing) {
      _dirty = true;
      return;
    }
    unawaited(_run());
  }

  Future<void> _run() async {
    _publishing = true;
    try {
      do {
        _dirty = false;
        try {
          await _publishIfChanged();
        } catch (e) {
          debugPrint('Siri snapshot sync failed: $e');
        }
      } while (_dirty && !_disposed);
    } finally {
      _publishing = false;
    }
  }

  Future<void> _publishIfChanged() async {
    final placesAsync = _container.read(savedPlacesProvider);
    if (placesAsync.isLoading &&
        !placesAsync.hasValue &&
        !placesAsync.hasError) {
      return; // wait for the places to load
    }
    // On AsyncError `.value` rethrows; fall back to previous data or [].
    final places = placesAsync.valueOrNull ?? const [];
    final snapshot = buildSiriSnapshot(
      stops: _container.read(homeStopsProvider).stops,
      places: places,
      settings: _container.read(settingsNotifierProvider),
      directionsUri: _container.read(directionsUriBuilderProvider),
      now: _clock(),
    );
    final last = _lastPublished;
    if (last != null &&
        last.copyWith(updatedAt: _epoch) ==
            snapshot.copyWith(updatedAt: _epoch)) {
      return;
    }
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
