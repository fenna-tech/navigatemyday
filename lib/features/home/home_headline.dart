import 'package:flutter/foundation.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

/// Leave-by headline of the Home hero (V-HOME-7). The page maps each case to a
/// localized string.
sealed class HomeHeadline {
  const HomeHeadline();
}

/// "Leave by <time>": the ETA is known and the leave-by instant is still ahead.
final class HomeHeadlineLeaveBy extends HomeHeadline {
  const HomeHeadlineLeaveBy(this.at);
  final DateTime at;

  @override
  bool operator ==(Object other) =>
      other is HomeHeadlineLeaveBy && other.at == at;

  @override
  int get hashCode => Object.hash(HomeHeadlineLeaveBy, at);
}

/// "Leave now": the ETA is known and the leave-by instant has passed.
final class HomeHeadlineLeaveNow extends HomeHeadline {
  const HomeHeadlineLeaveNow();

  @override
  bool operator ==(Object other) => other is HomeHeadlineLeaveNow;

  @override
  int get hashCode => (HomeHeadlineLeaveNow).hashCode;
}

/// "Starts at <time>": no ETA and the stop has not started.
final class HomeHeadlineStartsAt extends HomeHeadline {
  const HomeHeadlineStartsAt(this.at);
  final DateTime at;

  @override
  bool operator ==(Object other) =>
      other is HomeHeadlineStartsAt && other.at == at;

  @override
  int get hashCode => Object.hash(HomeHeadlineStartsAt, at);
}

/// "Started <time>": no ETA and the stop has already started.
final class HomeHeadlineStartedAt extends HomeHeadline {
  const HomeHeadlineStartedAt(this.at);
  final DateTime at;

  @override
  bool operator ==(Object other) =>
      other is HomeHeadlineStartedAt && other.at == at;

  @override
  int get hashCode => Object.hash(HomeHeadlineStartedAt, at);
}

/// V-HOME-7. Pass [etaMinutes] = null when the ETA is pending or unknown.
/// All instants are UTC in and UTC out.
HomeHeadline homeHeadline({
  required DateTime startsAt,
  required DateTime now,
  int? etaMinutes,
}) {
  if (etaMinutes != null) {
    final leaveBy = startsAt.subtract(Duration(minutes: etaMinutes));
    return leaveBy.isAfter(now)
        ? HomeHeadlineLeaveBy(leaveBy)
        : const HomeHeadlineLeaveNow();
  }
  return startsAt.isAfter(now)
      ? HomeHeadlineStartsAt(startsAt)
      : HomeHeadlineStartedAt(startsAt);
}

/// V-HOME-8: "Live ETA" only on iOS when driving.
bool isLiveEta({required TargetPlatform platform, required TravelMode mode}) =>
    platform == TargetPlatform.iOS && mode == TravelMode.driving;
