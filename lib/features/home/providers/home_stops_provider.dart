import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_reading.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/home/next_up_selection.dart';
import 'package:navigatemyday/features/home/providers/home_stops_state.dart';
import 'package:navigatemyday/features/settings/providers/calendar_access_provider.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

// Hand-written (not `@riverpod`) on purpose: it reads `eventsProvider` and
// `activeCalendarAccessProvider`, which reach `drift_flutter` through the
// calendar sync repository (see build.yaml).

/// Home's Next Up stops, derived from [eventsProvider] (H-R1).
///
/// Same calendar selection as Events (H-R2); today's timed events that have
/// not ended (end-exclusive, H-R3, H-R6) with an address (H-R7); no all-day
/// (H-R4) or multi-day (H-R5) events; ordered by start, end, title
/// (case-insensitive), then id (H-R9). Recomputed when events, settings or
/// "now" change (H-R11, H-R12). Empty while calendar access is not full
/// (H-R31): for Apple Calendar the OS permission, for Google and Microsoft a
/// connected account ([activeCalendarAccessProvider]).
final homeStopsProvider = Provider.autoDispose<HomeStopsState>((ref) {
  final settings = ref.watch(settingsNotifierProvider);
  final calendarAccess = ref.watch(activeCalendarAccessProvider);
  final events = ref.watch(eventsProvider);
  final eventsNotifier = ref.read(eventsProvider.notifier);
  final now = ref.watch(currentNowProvider);

  // Not read yet: loading (V-HOME-12).
  if (calendarAccess == null) {
    // A failed Apple permission read never resolves: show the body with no
    // stops from that source rather than the skeleton forever.
    final read = ref.watch(permissionStatusNotifierProvider);
    if (settings.activeSource == CalendarSource.apple &&
        read.hasError &&
        read.value == null) {
      return const HomeStopsState(hasCalendarAccess: false);
    }
    return const HomeStopsState(hasCalendarAccess: false, isLoading: true);
  }
  // Not full access: no stops (H-R31).
  if (calendarAccess != CalendarPermissionState.fullAccess) {
    return const HomeStopsState(hasCalendarAccess: false);
  }
  // Full access, but the events cache has not emitted yet (V-HOME-12).
  if (!eventsNotifier.hasLoadedCache) {
    return const HomeStopsState(hasCalendarAccess: true, isLoading: true);
  }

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

  final stops = <HomeStop>[
    for (final event in selected)
      () {
        final address = event.location!.trim();
        final mode = eventsNotifier.effectiveTravelMode(event);
        final reading = eventsNotifier.etaReadingFor(
          location: event.etaDestination,
          mode: mode,
          eventStart: event.startsAt,
        );
        return HomeStop(
          eventId: event.id,
          title: event.title,
          address: address,
          startsAt: event.startsAt,
          endsAt: event.endsAt,
          travelMode: mode,
          etaMinutes: reading.minutes,
          etaPending: reading is EtaPending,
          calendarName: event.calendarName,
        );
      }(),
  ];

  return HomeStopsState(hasCalendarAccess: true, stops: stops);
});
