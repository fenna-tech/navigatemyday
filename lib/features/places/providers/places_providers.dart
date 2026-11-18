import 'dart:async';
import 'dart:developer' as developer;

import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/place_pins_repository.dart';
import 'package:navigatemyday/data/places/places_providers.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';

// Hand-written (not `@riverpod`) on purpose: `placesRepositoryProvider` and
// `placeCoordinateRefresherProvider` reach `drift_flutter` through
// `lib/data/places/places_providers.dart`, and any generator input that imports
// Flutter libraries hangs riverpod_generator's analyzer (see build.yaml).

/// The private saved places, live from the repository (P-R44, P-R45).
///
/// A read failure is emitted as a stream error carrying the [AppFailure]; the
/// stream stays open, so the next good emission recovers. Kept alive for the
/// session, so the first build also starts the once-per-run renewal of
/// expired Google coordinates (30-day policy) and the shared-pin cleanup
/// ([sharedPinsCleanupProvider]) in the background.
final StreamProvider<List<SavedPlace>> savedPlacesProvider =
    StreamProvider<List<SavedPlace>>((ref) {
      ref.read(sharedPinsCleanupProvider);
      unawaited(ref.read(placeCoordinateRefresherProvider).refreshExpired());
      return _UnpausableStream(
        ref
            .watch(placesRepositoryProvider)
            .watchAll()
            .transform(
              StreamTransformer<
                Result<List<SavedPlace>, AppFailure>,
                List<SavedPlace>
              >.fromHandlers(
                handleData: (result, sink) {
                  switch (result) {
                    case Ok<List<SavedPlace>, AppFailure>(:final value):
                      sink.add(value);
                    case Err<List<SavedPlace>, AppFailure>(:final error):
                      sink.addError(error, StackTrace.current);
                  }
                },
              ),
            ),
      );
    });

/// The Home pins of private and shared places, place id to `pinOrder`, live
/// from the repository (V-PL-4, V-PL-5). A read failure is emitted as a stream
/// error carrying the [AppFailure]; the stream stays open. Kept alive for the
/// session.
final placePinsProvider = StreamProvider<Map<String, int>>((ref) {
  return _UnpausableStream(
    ref
        .watch(placePinsRepositoryProvider)
        .watchPins()
        .transform(
          StreamTransformer<
            Result<Map<String, int>, AppFailure>,
            Map<String, int>
          >.fromHandlers(
            handleData: (result, sink) {
              switch (result) {
                case Ok<Map<String, int>, AppFailure>(:final value):
                  sink.add(value);
                case Err<Map<String, int>, AppFailure>(:final error):
                  sink.addError(error, StackTrace.current);
              }
            },
          ),
        ),
  );
});

/// Private places plus the shared places of the user's groups, with each
/// group's name and the user's role in it (P-R11, P-R35..P-R37), and each
/// shared place's pin (V-PL-4).
///
/// Loading and error states follow [savedPlacesProvider]; it also stays
/// loading until [placePinsProvider] has its first value. A pins error is
/// treated as no pins (shared places show unpinned) so Places keeps working;
/// a saved-places error stays an error. Shared places are whatever the Groups
/// state holds right now (none before the first sync). A private place whose
/// id is also a shared place is shown once, as the shared one (P-R49).
final placeEntriesProvider = Provider.autoDispose<AsyncValue<List<PlaceEntry>>>(
  (ref) {
    final saved = ref.watch(savedPlacesProvider);
    final pinsAsync = ref.watch(placePinsProvider);
    final groups = ref.watch(
      groupsNotifierProvider.select(
        (s) => (groups: s.groups, places: s.places),
      ),
    );
    final pinsLoading = !pinsAsync.hasValue && !pinsAsync.hasError;
    final pins = pinsAsync.value ?? const <String, int>{};

    final entries = saved.whenData((private) {
      final shared = <PlaceEntry>[
        for (final group in groups.groups)
          for (final place in groups.places[group.id] ?? const [])
            PlaceEntry.shared(
              place: place,
              groupName: group.name,
              role: group.role,
              pinOrder: pins[place.id],
            ),
      ];
      final sharedIds = {for (final e in shared) e.id};
      return <PlaceEntry>[
        for (final place in private)
          if (!sharedIds.contains(place.id)) PlaceEntry.private(place),
        ...shared,
      ];
    });
    if (entries is AsyncData<List<PlaceEntry>> && pinsLoading) {
      return const AsyncLoading<List<PlaceEntry>>();
    }
    return entries;
  },
);

/// The pinned places in Home-row order (V-HOME-4): every pinned entry, private
/// and shared, with a non-blank trimmed address (P-R16), sorted by `pinOrder`
/// then id (one sequence across both, V-PL-5). A pin whose place is not
/// loaded (a shared place before the first sync) is absent. Loading and error
/// states follow [placeEntriesProvider].
final pinnedPlacesProvider = Provider.autoDispose<AsyncValue<List<PlaceEntry>>>(
  (ref) {
    return ref.watch(placeEntriesProvider).whenData((entries) {
      final pinned =
          [
            for (final entry in entries)
              if (entry.pinOrder != null && entry.address.trim().isNotEmpty)
                entry,
          ]..sort((a, b) {
            final byOrder = a.pinOrder!.compareTo(b.pinOrder!);
            return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
          });
      return List<PlaceEntry>.unmodifiable(pinned);
    });
  },
);

/// The places the Home "+ Pin" sheet lists (V-HOME-5): entries that are not
/// pinned, private and shared, with a non-blank trimmed address, sorted by
/// name (case-insensitive) then id. Loading and error states follow
/// [placeEntriesProvider].
final unpinnedPlacesProvider =
    Provider.autoDispose<AsyncValue<List<PlaceEntry>>>((ref) {
      return ref.watch(placeEntriesProvider).whenData((entries) {
        final unpinned =
            [
              for (final entry in entries)
                if (entry.pinOrder == null && entry.address.trim().isNotEmpty)
                  entry,
            ]..sort((a, b) {
              final byName = a.name.toLowerCase().compareTo(
                b.name.toLowerCase(),
              );
              return byName != 0 ? byName : a.id.compareTo(b.id);
            });
        return List<PlaceEntry>.unmodifiable(unpinned);
      });
    });

/// Keeps the pins in line with what is known for certain (V-PL-4, V-HOME-4).
/// Pins are local and cannot be restored, so a pin is removed only on
/// positive evidence, never because a place is absent from the in-memory
/// Groups state:
/// - a shared place's tombstone, or its group tombstoned, revoked, left or
///   deleted ([GroupsRemovedSignal]): its pins go at once;
/// - a complete sync ([GroupsCompleteSyncSignal]; a failed, partial or empty
///   sync never is one): a shared pin whose group is not among the user's
///   groups, or whose place is absent from its group's snapshot, is marked
///   missing in the database; a later complete sync that still misses it at
///   least `kPinMissingGrace` (24 h) after the mark removes it, and one that
///   sees it clears the mark (`PlacePinsRepository.reconcileShared`). Each
///   cold start begins with a full sync, so orphans from earlier sessions (a
///   group left or a place deleted while the app was closed, or a removal
///   that failed) are cleared by the same rules;
/// - private pins whose saved place is gone, checked once
///   [savedPlacesProvider] has loaded.
///
/// Nothing is unpinned by absence before the first complete sync. A removed
/// pin whose id is also a saved private place stays, as a private pin
/// (P-R38). Failures are logged and kept for the next signal (at the latest
/// the next complete sync); nothing reaches the UI. Ids that are back in the
/// Groups state when a removal runs are left alone. Kept alive; started by
/// [savedPlacesProvider], which lives for the session.
final Provider<void> sharedPinsCleanupProvider = Provider<void>((ref) {
  final removedPlaces = <String>{};
  final removedGroups = <String>{};
  GroupsCompleteSyncSignal? complete;
  var privatePending = true;
  var disposed = false;
  var running = false;
  var rerun = false;

  void log(String what, AppFailure error) => developer.log(
    '$what failed (${error.runtimeType}); kept for retry',
    name: 'places',
  );

  Future<void> flush() async {
    if (running) {
      rerun = true;
      return;
    }
    running = true;
    try {
      do {
        rerun = false;
        final pins = ref.read(placePinsRepositoryProvider);
        final groups = ref.read(groupsNotifierProvider);
        final liveGroups = {for (final g in groups.groups) g.id};
        final livePlaces = <String, Set<String>>{
          for (final e in groups.places.entries)
            e.key: {for (final p in e.value) p.id},
        };

        removedGroups.removeAll(liveGroups);
        removedPlaces.removeAll({for (final ids in livePlaces.values) ...ids});
        if (removedPlaces.isNotEmpty || removedGroups.isNotEmpty) {
          final places = {...removedPlaces};
          final groupIds = {...removedGroups};
          final result = await pins.removeShared(
            placeIds: places,
            groupIds: groupIds,
          );
          if (disposed) return;
          switch (result) {
            case Ok<void, AppFailure>():
              removedPlaces.removeAll(places);
              removedGroups.removeAll(groupIds);
            case Err<void, AppFailure>(:final error):
              log('Shared pin removal', error);
          }
        }

        final sync = complete;
        if (sync != null) {
          // The state may have moved on since the sync: what it holds now
          // only ever keeps a pin.
          final snapshot = SharedPinsSnapshot(
            groupIds: {...sync.groupIds, ...liveGroups},
            placeIdsByGroup: {
              for (final e in sync.placeIdsByGroup.entries)
                e.key: {...e.value, ...?livePlaces[e.key]},
            },
          );
          final result = await pins.reconcileShared(
            snapshot,
            now: ref.read(clockProvider).now().toUtc(),
          );
          if (disposed) return;
          switch (result) {
            case Ok<void, AppFailure>():
              if (identical(complete, sync)) complete = null;
            case Err<void, AppFailure>(:final error):
              log('Shared pin reconcile', error);
          }
        }

        if (privatePending) {
          try {
            await ref.read(savedPlacesProvider.future);
          } catch (_) {
            // Saved places failed to load: an unloaded list is not an empty
            // one, so try again on the next signal.
            continue;
          }
          if (disposed) return;
          final result = await pins.removeOrphanedPrivatePins();
          if (disposed) return;
          switch (result) {
            case Ok<void, AppFailure>():
              privatePending = false;
            case Err<void, AppFailure>(:final error):
              log('Private pin cleanup', error);
          }
        }
      } while (rerun && !disposed);
    } finally {
      running = false;
    }
  }

  final subscription = ref.read(groupsSignalsProvider).stream.listen((signal) {
    switch (signal) {
      case GroupsRemovedSignal(:final placeIds, :final groupIds):
        removedPlaces.addAll(placeIds);
        removedGroups.addAll(groupIds);
      case GroupsCompleteSyncSignal():
        complete = signal;
    }
    unawaited(flush());
  });
  ref.onDispose(() {
    disposed = true;
    subscription.cancel();
  });
  // Not during this build: [savedPlacesProvider] may be the one building.
  Future<void>.microtask(() {
    if (!disposed) unawaited(flush());
  });
});

/// A pass-through [Stream] whose subscriptions ignore pause and resume.
///
/// Riverpod 3 pauses a `StreamProvider`'s subscription while the provider has
/// no active listener, including the gap between a dependent's invalidation
/// and its rebuild, and while the only listening widget is hidden. Riverpod 2
/// kept delivering. [savedPlacesProvider] and [placePinsProvider] are read
/// without widgets (background refresh, the Assisted Care sync, the pin
/// cleanup awaiting `savedPlacesProvider.future`), so they wrap their
/// repository stream in this to keep Riverpod 2's live delivery. Values,
/// errors and done pass through unchanged; cancel cancels the source.
class _UnpausableStream<T> extends Stream<T> {
  _UnpausableStream(this._source);

  final Stream<T> _source;

  @override
  bool get isBroadcast => _source.isBroadcast;

  @override
  StreamSubscription<T> listen(
    void Function(T event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => _UnpausableSubscription<T>(
    _source.listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    ),
  );
}

/// Delegates to the source subscription, except that [pause] and [resume]
/// do nothing (see [_UnpausableStream]).
class _UnpausableSubscription<T> implements StreamSubscription<T> {
  _UnpausableSubscription(this._inner);

  final StreamSubscription<T> _inner;

  @override
  Future<void> cancel() => _inner.cancel();

  @override
  void onData(void Function(T data)? handleData) => _inner.onData(handleData);

  @override
  void onError(Function? handleError) => _inner.onError(handleError);

  @override
  void onDone(void Function()? handleDone) => _inner.onDone(handleDone);

  @override
  void pause([Future<void>? resumeSignal]) {}

  @override
  void resume() {}

  @override
  bool get isPaused => false;

  @override
  Future<E> asFuture<E>([E? futureValue]) => _inner.asFuture(futureValue);
}

/// Whether the user belongs to at least one group (P-R11): gates the Groups
/// chip, the shared sections and "Move to shared group".
final hasGroupsProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(groupsNotifierProvider.select((s) => s.groups.isNotEmpty)),
);
