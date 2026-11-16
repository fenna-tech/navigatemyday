import 'package:freezed_annotation/freezed_annotation.dart';

part 'sync_state.freezed.dart';

/// Where incremental sync of one calendar stands. Stored by the calendar
/// cache, keyed by source and calendar id. All instants are UTC.
@freezed
abstract class SyncState with _$SyncState {
  const factory SyncState({
    /// Cursor for the next incremental call, or null: the next call is a full
    /// fetch (cleared by the daily reset).
    String? syncToken,

    /// The window of the last full fetch. Incremental results belong to it.
    required DateTime windowStart,
    required DateTime windowEnd,

    /// When the cached rows were last replaced in full.
    required DateTime lastFullSyncAt,

    /// When this calendar last synced without error.
    required DateTime lastSuccessAt,
  }) = _SyncState;
}
