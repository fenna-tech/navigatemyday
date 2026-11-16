import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';

part 'sync_outcome.freezed.dart';

/// What one `CalendarSyncRepository.refresh` of a source did.
///
/// Calendars sync independently: a failure of one never undoes the others, so
/// a refresh can end partly successful.
@Freezed(makeCollectionsUnmodifiable: false)
abstract class SyncOutcome with _$SyncOutcome {
  const SyncOutcome._();

  const factory SyncOutcome({
    /// Calendar id -> why that calendar did not sync. Empty when all did.
    required Map<String, AppFailure> failures,

    /// True when at least one calendar synced.
    required bool anySucceeded,

    /// The latest successful sync of any calendar of the source (this refresh
    /// or an earlier one), or null if none ever succeeded.
    required DateTime? lastSuccessAt,
  }) = _SyncOutcome;

  /// Whether every requested calendar synced.
  bool get isComplete => failures.isEmpty;

  /// Whether the cached events shown are stale: some calendar did not sync.
  bool get hasFailures => failures.isNotEmpty;
}
