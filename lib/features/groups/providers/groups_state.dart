import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';

part 'groups_state.freezed.dart';

/// Immutable Groups state held by `GroupsNotifier`.
///
/// Group data lives in memory only (G-R54). Day sheets are keyed by
/// [daySheetKey]. Collections are never mutated in place: every update
/// replaces them.
@Freezed(makeCollectionsUnmodifiable: false)
abstract class GroupsState with _$GroupsState {
  const factory GroupsState({
    @Default(<SharedGroup>[]) List<SharedGroup> groups,
    @Default(<String, List<GroupMember>>{})
    Map<String, List<GroupMember>> members,
    @Default(<String, List<GroupPlace>>{}) Map<String, List<GroupPlace>> places,
    @Default(<String, List<GroupEvent>>{}) Map<String, List<GroupEvent>> events,

    /// Key: `groupId|yyyy-MM-dd` (device-local date, G-R23).
    @Default(<String, GroupDaySheet>{}) Map<String, GroupDaySheet> daySheets,

    /// The sync cursor; null means the next sync is a full sync.
    String? cursor,
    @Default(false) bool isSyncing,

    /// True once a sync finished without an overall failure.
    @Default(false) bool hasSyncedOnce,

    /// Why the last sync failed or stopped early; null after a clean sync.
    AppFailure? syncFailure,

    /// Group id to name of groups removed by sync, leave or delete, oldest
    /// first, for the one-time notice (G-R16, G-R50).
    @Default(<String, String>{}) Map<String, String> removedGroupNotices,
  }) = _GroupsState;
}

/// The [GroupsState.daySheets] key for [groupId] and a `yyyy-MM-dd` [date].
String daySheetKey(String groupId, String date) => '$groupId|$date';
