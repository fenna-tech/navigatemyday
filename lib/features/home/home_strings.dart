// TODO(M5): move to lib/l10n/*.arb

import 'package:navigatemyday/data/travel/travel_mode.dart';

/// User-facing strings of the Home (Next Up) feature, until l10n exists (M5).
abstract final class HomeStrings {
  /// Screen title.
  static const title = 'Next Up';

  /// Overline of the hero card (H-R18), e.g. `NEXT STOP · DRIVING`.
  static String nextStopOverline(TravelMode mode) =>
      'NEXT STOP · ${mode.label.toUpperCase()}';

  /// Hero headline for a stop that has not started yet (H-R17).
  static String startsAt(String time) => 'Starts at $time';

  /// Hero headline for a stop already in progress (H-R17).
  static String startedAt(String time) => 'Started $time';

  /// Hero ETA pill (H-R20).
  static String etaPill(int minutes) => '$minutes min';

  /// Later row subtitle: start time, plus the ETA when known (H-R19).
  static String laterSubtitle(String time, int? etaMinutes) =>
      etaMinutes == null ? time : '$time · ${etaMinutes}m';

  /// Heading of the list of remaining stops.
  static const laterToday = 'LATER TODAY';

  /// Directions button (hero and detail sheet).
  static const startDirections = 'Start directions';

  /// Later row directions button.
  static const go = 'Go';

  /// Detail sheet compass row: mode label, plus the ETA when known (H-R29).
  static String detailMode(TravelMode mode, int? etaMinutes) =>
      etaMinutes == null ? mode.label : '${mode.label} · $etaMinutes min ETA';

  /// Shown when the maps app could not be opened (H-R26).
  static const mapsOpenFailed =
      "Couldn't open Maps. Try again or check that a maps app is installed.";

  /// Empty state title (H-R32).
  static const emptyTitle = "You're all clear for today";

  /// Empty state body (H-R32).
  static const emptyBody =
      "No remaining stops with addresses on today's schedule.";

  /// Empty state button to the Events tab (H-R32).
  static const viewEvents = 'View Events';

  /// Empty state button to the Places tab (H-R32).
  static const savedPlaces = 'Saved Places';
}
