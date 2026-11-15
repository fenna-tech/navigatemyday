import 'package:riverpod/riverpod.dart' show Ref;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/home/providers/home_stops_state.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

part 'home_stops_provider.g.dart';

/// Home's Next Up stops, derived from [eventsProvider] (H-R1).
///
/// Same calendar selection as Events (H-R2); today's timed events that have
/// not ended (end-exclusive, H-R3, H-R6) with an address (H-R7); no all-day
/// (H-R4) or multi-day (H-R5) events; ordered by start, end, title
/// (case-insensitive), then id (H-R9). Recomputed when events, settings or
/// "now" change (H-R11, H-R12). Empty while calendar access is not full
/// (H-R31).
@riverpod
HomeStopsState homeStops(Ref ref) {
  final settings = ref.watch(settingsNotifierProvider);
  final calendarPermission = ref
      .watch(permissionStatusNotifierProvider)
      .valueOrNull
      ?.calendar;
  final events = ref.watch(eventsProvider);
  final eventsNotifier = ref.read(eventsProvider.notifier);
  final now = ref.watch(currentNowProvider);

  // Not full access, or not read yet: no stops (H-R31).
  if (calendarPermission != CalendarPermissionState.fullAccess) {
    return const HomeStopsState(hasCalendarAccess: false);
  }

  final localNow = now.toLocal();
  final tomorrow = DateTime(localNow.year, localNow.month, localNow.day + 1);
  final choice = settings.activeChoice;

  final selected = <CalendarEvent>[];
  for (final event in events) {
    if (event.isAllDay) continue;
    if (!isEventVisible(event, choice)) continue;
    final address = event.location?.trim();
    if (address == null || address.isEmpty) continue;
    if (!event.endsAt.isAfter(now)) continue;
    if (!event.startsAt.isBefore(tomorrow)) continue;
    if (_isMultiDay(event)) continue;
    selected.add(event);
  }

  selected.sort((a, b) {
    final byStart = a.startsAt.compareTo(b.startsAt);
    if (byStart != 0) return byStart;
    final byEnd = a.endsAt.compareTo(b.endsAt);
    if (byEnd != 0) return byEnd;
    final byTitle = a.title.toLowerCase().compareTo(b.title.toLowerCase());
    if (byTitle != 0) return byTitle;
    return a.id.compareTo(b.id);
  });

  final stops = <HomeStop>[
    for (final event in selected)
      () {
        final address = event.location!.trim();
        final mode = eventsNotifier.effectiveTravelMode(event);
        return HomeStop(
          eventId: event.id,
          title: event.title,
          address: address,
          startsAt: event.startsAt,
          endsAt: event.endsAt,
          travelMode: mode,
          etaMinutes: eventsNotifier.etaMinutesFor(
            location: address,
            mode: mode,
          ),
          calendarName: event.calendarName,
        );
      }(),
  ];

  return HomeStopsState(hasCalendarAccess: true, stops: stops);
}

/// A timed event covering three or more local days, i.e. crossing two or more
/// local midnights (H-R5, same definition as Events).
bool _isMultiDay(CalendarEvent event) {
  final start = event.startsAt.toLocal();
  final secondMidnight = DateTime(start.year, start.month, start.day + 2);
  return event.endsAt.isAfter(secondMidnight);
}
