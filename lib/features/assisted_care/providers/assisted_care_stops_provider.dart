import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/home/next_up_selection.dart';
import 'package:navigatemyday/features/home/providers/home_stops_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

// Hand-written (not `@riverpod`) on purpose: `settingsNotifierProvider`
// reaches `drift_flutter` through the settings repository, which riverpod_
// generator's analyzer cannot link (see build.yaml). Same as the Places and
// Settings providers.

/// The assisted group the user chose, or null (AC-R28).
///
/// Resolved only when the stored `assistedGroupId` matches a group in the
/// Groups state. Null, a group the user left, and groups not synced yet all
/// read as "None"; the stored id is never touched here.
final assistedCareGroupProvider = Provider.autoDispose<SharedGroup?>((ref) {
  final id = ref.watch(
    settingsNotifierProvider.select((s) => s.assistedGroupId),
  );
  if (id == null) return null;
  final groups = ref.watch(groupsNotifierProvider.select((s) => s.groups));
  for (final group in groups) {
    if (group.id == id) return group;
  }
  return null;
});

/// The stops Assisted Care shows: the first is the hero, the rest are LATER
/// TODAY (AC-R6, AC-R11..AC-R13, AC-R16, AC-R35).
///
/// Home's stops plus the events of the assisted group, run through the same
/// pure selection as Home ([selectNextUp]) and merged into one ordered list.
/// Group events become [HomeStop]s with the default travel mode, no ETA and an
/// empty calendar name (AC-R12). They do not depend on calendar access
/// (AC-R16). With no resolved group the list is Home's stops.
final assistedCareStopsProvider = Provider.autoDispose<List<HomeStop>>((ref) {
  final personal = ref.watch(homeStopsProvider).stops;
  final group = ref.watch(assistedCareGroupProvider);
  if (group == null) return personal;

  final now = ref.watch(currentNowProvider);
  final mode = ref.watch(
    settingsNotifierProvider.select((s) => s.defaultTravelMode),
  );
  final events = ref.watch(
    groupsNotifierProvider.select((s) => s.events[group.id]),
  );
  if (events == null || events.isEmpty) return personal;

  final merged = <HomeStop>[
    ...personal,
    for (final event in events)
      HomeStop(
        eventId: event.id,
        title: event.title,
        address: event.address.trim(),
        startsAt: event.startsAt,
        endsAt: event.endsAt,
        travelMode: mode,
      ),
  ];
  return selectNextUp<HomeStop>(
    merged,
    now: now,
    key: (stop) => (
      id: stop.eventId,
      title: stop.title,
      address: stop.address,
      startsAt: stop.startsAt,
      endsAt: stop.endsAt,
    ),
  );
});
