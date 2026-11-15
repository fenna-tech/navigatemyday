import 'dart:async';

import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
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
/// expired Google coordinates (30-day policy) in the background.
final savedPlacesProvider = StreamProvider<List<SavedPlace>>((ref) {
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

/// Private places plus the shared places of the user's groups, with each
/// group's name and the user's role in it (P-R11, P-R35..P-R37).
///
/// Loading and error states follow [savedPlacesProvider]. Shared places are
/// whatever the Groups state holds right now (none before the first sync). A
/// private place whose id is also a shared place is shown once, as the shared
/// one (P-R49).
final placeEntriesProvider = Provider.autoDispose<AsyncValue<List<PlaceEntry>>>(
  (ref) {
    final saved = ref.watch(savedPlacesProvider);
    final groups = ref.watch(
      groupsNotifierProvider.select(
        (s) => (groups: s.groups, places: s.places),
      ),
    );

    return saved.whenData((private) {
      final shared = <PlaceEntry>[
        for (final group in groups.groups)
          for (final place in groups.places[group.id] ?? const [])
            PlaceEntry.shared(
              place: place,
              groupName: group.name,
              role: group.role,
            ),
      ];
      final sharedIds = {for (final e in shared) e.id};
      return <PlaceEntry>[
        for (final place in private)
          if (!sharedIds.contains(place.id)) PlaceEntry.private(place),
        ...shared,
      ];
    });
  },
);

/// Whether the user belongs to at least one group (P-R11): gates the Groups
/// chip, the shared sections and "Move to shared group".
final hasGroupsProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(groupsNotifierProvider.select((s) => s.groups.isNotEmpty)),
);
