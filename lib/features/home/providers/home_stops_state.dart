import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';

part 'home_stops_state.freezed.dart';

/// Home's derived state: the ordered remaining stops, or none while calendar
/// access is not full (H-R31): [hasCalendarAccess] is then false.
@Freezed(makeCollectionsUnmodifiable: false)
abstract class HomeStopsState with _$HomeStopsState {
  const factory HomeStopsState({
    required bool hasCalendarAccess,

    /// True until Home knows what to show: the calendar access is not read
    /// yet, or (with full access) the events cache has not emitted yet
    /// (V-HOME-12).
    @Default(false) bool isLoading,
    @Default(<HomeStop>[]) List<HomeStop> stops,
  }) = _HomeStopsState;
}
