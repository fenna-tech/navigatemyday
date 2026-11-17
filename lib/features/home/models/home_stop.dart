import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

export 'package:navigatemyday/data/travel/travel_mode.dart';

part 'home_stop.freezed.dart';

/// A remaining stop on Home's Next Up list, derived from an event (H-R1).
///
/// A view model: times are UTC instants (format with `EventTimeFormat` for
/// display, H-R21), [address] is the trimmed location (H-R7), [travelMode] is
/// the event's effective mode (H-R14), and [etaMinutes] is derived on read and
/// null when no estimate exists (H-R15). No leave-by is stored (H-R16).
@freezed
abstract class HomeStop with _$HomeStop {
  const factory HomeStop({
    required String eventId,
    required String title,
    required String address,
    required DateTime startsAt,
    required DateTime endsAt,
    required TravelMode travelMode,
    int? etaMinutes,

    /// True while the first ETA lookup for the stop is in flight; [etaMinutes]
    /// is then null (V-HOME-8).
    @Default(false) bool etaPending,

    /// Name of the event's calendar; shown in the detail sheet when not empty
    /// (H-R29).
    @Default('') String calendarName,
  }) = _HomeStop;
}
