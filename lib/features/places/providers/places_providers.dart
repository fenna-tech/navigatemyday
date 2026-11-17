import 'dart:async';
import 'dart:developer' as developer;

import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/places_providers.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/groups/providers/groups_state.dart';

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
      return ref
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
          );
    });

/// The Home pins of private and shared places, place id to `pinOrder`, live
/// from the repository (V-PL-4, V-PL-5). A read failure is emitted as a stream
/// error carrying the [AppFailure]; the stream stays open. Kept alive for the
/// session.
final placePinsProvider = StreamProvider<Map<String, int>>((ref) {
  return ref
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
    final pins = pinsAsync.valueOrNull ?? const <String, int>{};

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

/// Removes the pin of a shared place once it leaves the Groups state
/// (V-PL-4, V-HOME-4): a tombstone, leaving or deleting the group, or a
/// revoked membership. The Groups state only drops places for those reasons
/// (a failed sync keeps it, `GroupsNotifier._runSync`); a full resync replaces
/// it with the server's answer. Ids whose place is now private (a failed move,
/// P-R38) keep their pin. The first value never unpins.
///
/// Removed ids wait in a pending set until the unpin succeeds: a failed
/// `unpinAll` keeps them for the next Groups change, and ids are only checked
/// against the private places once [savedPlacesProvider] has a value (an
/// unloaded list is not an empty one). An id that comes back into the Groups
/// state leaves the set. Kept alive; started by [savedPlacesProvider], which
/// lives for the session.
final Provider<void> sharedPinsCleanupProvider = Provider<void>((ref) {
  Set<String> sharedIds(GroupsState s) => {
    for (final list in s.places.values)
      for (final place in list) place.id,
  };
  var previous = sharedIds(ref.read(groupsNotifierProvider));
  final pending = <String>{};
  var disposed = false;
  var running = false;
  var rerun = false;
  ref.onDispose(() => disposed = true);

  Future<void> flush() async {
    if (running) {
      rerun = true;
      return;
    }
    running = true;
    try {
      do {
        rerun = false;
        if (pending.isEmpty) break;
        final List<SavedPlace> saved;
        try {
          saved =
              ref.read(savedPlacesProvider).valueOrNull ??
              await ref.read(savedPlacesProvider.future);
        } catch (_) {
          return; // Saved places failed to load: keep the ids pending.
        }
        if (disposed) return;
        pending.removeAll({for (final place in saved) place.id});
        if (pending.isEmpty) break;
        final batch = {...pending};
        final result = await ref
            .read(placePinsRepositoryProvider)
            .unpinAll(batch);
        if (disposed) return;
        switch (result) {
          case Ok<void, AppFailure>():
            pending.removeAll(batch);
          case Err<void, AppFailure>(:final error):
            developer.log(
              'Shared pin cleanup failed (${error.runtimeType}); '
              '${batch.length} id(s) kept for retry',
              name: 'places',
            );
        }
      } while (rerun && !disposed);
    } finally {
      running = false;
    }
  }

  ref.listen(groupsNotifierProvider.select(sharedIds), (_, next) {
    final gone = previous.difference(next);
    previous = next;
    pending.removeAll(next);
    pending.addAll(gone);
    if (pending.isEmpty) return;
    unawaited(flush());
  });
});

/// Whether the user belongs to at least one group (P-R11): gates the Groups
/// chip, the shared sections and "Move to shared group".
final hasGroupsProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(groupsNotifierProvider.select((s) => s.groups.isNotEmpty)),
);
