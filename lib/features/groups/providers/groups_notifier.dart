import 'dart:math' as math;

import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/groups_repository.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/groups/group_time_format.dart';
import 'package:navigatemyday/features/groups/providers/groups_state.dart';

part 'groups_notifier.g.dart';

/// Groups state on top of [groupsRepositoryProvider].
///
/// Every mutation returns the [AppFailure] or null on success (create and
/// join return a record with the new group); the UI maps
/// failures with `GroupStrings.failure`. Overall sync status is in
/// [GroupsState.isSyncing] and [GroupsState.syncFailure].
@Riverpod(keepAlive: true)
class GroupsNotifier extends _$GroupsNotifier {
  Future<AppFailure?>? _syncing;
  Future<AppFailure?>? _restoring;

  GroupsRepository get _repo => ref.read(groupsRepositoryProvider);

  @override
  GroupsState build() {
    ref.watch(groupsRepositoryProvider);
    return const GroupsState();
  }

  // -------------------------------------------------------------------------
  // Selectors (sync, pure)
  // -------------------------------------------------------------------------

  /// Events of [groupId] sorted by start time (G-R17).
  List<GroupEvent> eventsFor(String groupId) {
    final list = [...?state.events[groupId]];
    list.sort((a, b) {
      final byStart = a.startsAt.compareTo(b.startsAt);
      return byStart != 0 ? byStart : a.id.compareTo(b.id);
    });
    return list;
  }

  /// Ids of events of [groupId] that touch the device-local day of [now]
  /// (starts, ends or runs through it): the default Day sheet selection
  /// (G-R24).
  List<String> todaysEventIds(String groupId, DateTime now) {
    final today = GroupTimeFormat.dateKey(now);
    return [
      for (final e in eventsFor(groupId))
        if (GroupTimeFormat.dateKey(e.startsAt).compareTo(today) <= 0 &&
            GroupTimeFormat.dateKey(e.endsAt).compareTo(today) >= 0)
          e.id,
    ];
  }

  /// The saved Day sheet of [groupId] for the device-local day of
  /// [localDate], if any.
  GroupDaySheet? daySheetFor(String groupId, DateTime localDate) =>
      state.daySheets[daySheetKey(groupId, GroupTimeFormat.dateKey(localDate))];

  /// Member count: the loaded list's length, else the server count (Q9).
  int memberCount(SharedGroup group) =>
      state.members[group.id]?.length ?? group.memberCount;

  /// Removes and returns the pending removal notice (the group's name) of
  /// [groupId], or null if there is none.
  String? consumeRemovedNotice(String groupId) {
    final notices = state.removedGroupNotices;
    final name = notices[groupId];
    if (name == null) return null;
    state = state.copyWith(removedGroupNotices: {...notices}..remove(groupId));
    return name;
  }

  /// Removes and returns every pending removal notice (group names, oldest
  /// first).
  List<String> consumeAllRemovedNotices() {
    final notices = state.removedGroupNotices;
    if (notices.isEmpty) return const <String>[];
    state = state.copyWith(removedGroupNotices: const <String, String>{});
    return notices.values.toList();
  }

  // -------------------------------------------------------------------------
  // Sync
  // -------------------------------------------------------------------------

  /// Syncs from the stored cursor. Concurrent calls share one run (G-R51).
  /// Returns the failure that stopped it, or null.
  Future<AppFailure?> syncAll() {
    final running = _syncing;
    if (running != null) return running;
    final run = _runSync().whenComplete(() => _syncing = null);
    _syncing = run;
    return run;
  }

  /// Cold start (G-R54): restores tokens once when none are stored, then
  /// syncs. A failed restore is reported and the sync is skipped.
  Future<AppFailure?> restoreIfEmptyThenSync() {
    final running = _restoring;
    if (running != null) return running;
    final run = _restoreThenSync().whenComplete(() => _restoring = null);
    _restoring = run;
    return run;
  }

  Future<AppFailure?> _restoreThenSync() async {
    final restored = await _repo.restoreIfEmpty();
    switch (restored) {
      case Err<List<SharedGroup>, AppFailure>(:final error):
        state = state.copyWith(syncFailure: error);
        return error;
      case Ok<List<SharedGroup>, AppFailure>(:final value):
        if (value.isNotEmpty) {
          final draft = _Draft(state);
          for (final g in value) {
            draft.upsertGroup(g);
          }
          state = draft.applyTo(state);
        }
    }
    return syncAll();
  }

  Future<AppFailure?> _runSync() async {
    final startState = state;
    final startIds = {for (final g in startState.groups) g.id};
    state = state.copyWith(isSyncing: true);
    final result = await _repo.syncAll(cursor: startState.cursor);
    switch (result) {
      case Err<SyncOutcome, AppFailure>(:final error):
        state = state.copyWith(isSyncing: false, syncFailure: error);
        return error;
      case Ok<SyncOutcome, AppFailure>(:final value):
        _applyOutcome(
          value,
          fullSync: startState.cursor == null,
          startIds: startIds,
        );
        state = state.copyWith(
          isSyncing: false,
          cursor: value.cursor,
          syncFailure: value.failure,
          hasSyncedOnce: state.hasSyncedOnce || value.failure == null,
        );
        return value.failure;
    }
  }

  void _applyOutcome(
    SyncOutcome outcome, {
    required bool fullSync,
    required Set<String> startIds,
  }) {
    final gotData =
        outcome.pages.isNotEmpty || outcome.restoredGroups.isNotEmpty;
    // A full resync (410 reset, or a null cursor) is authoritative: replace
    // what we hold, but only when it completed and returned something. Groups
    // added locally while it ran are kept.
    final replace =
        (outcome.cursorWasReset || fullSync) &&
        outcome.failure == null &&
        (gotData || outcome.cursorWasReset);
    final draft = replace ? _Draft.empty(state) : _Draft(state);
    for (final page in outcome.pages) {
      draft.applyPage(page);
    }
    for (final g in outcome.restoredGroups) {
      draft.upsertGroup(g);
    }
    if (replace) {
      for (final old in state.groups) {
        final kept = draft.groups.any((g) => g.id == old.id);
        if (kept) continue;
        if (!startIds.contains(old.id)) {
          draft.keepFrom(state, old.id);
        } else {
          draft.notices[old.id] = old.name;
        }
      }
      draft.members.removeWhere(
        (id, _) => !draft.groups.any((g) => g.id == id),
      );
    }
    state = draft.applyTo(state);
  }

  // -------------------------------------------------------------------------
  // Groups
  // -------------------------------------------------------------------------

  /// Creates a group, then syncs once. No members are fabricated (G-R13).
  /// On success `group` is set and `failure` is null, and the other way round.
  Future<({SharedGroup? group, AppFailure? failure})> createGroup(
    String name,
  ) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return (group: null, failure: const AppFailure.badRequest());
    }
    return _afterJoinOrCreate(await _repo.createGroup(name: trimmed));
  }

  /// Joins by [code], then syncs once. No members are fabricated (G-R13).
  /// On success `group` is set and `failure` is null, and the other way round.
  Future<({SharedGroup? group, AppFailure? failure})> joinGroup(
    String code, {
    bool asViewer = false,
  }) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) {
      return (group: null, failure: const AppFailure.badRequest());
    }
    return _afterJoinOrCreate(
      await _repo.joinGroup(code: trimmed, asViewer: asViewer),
    );
  }

  Future<({SharedGroup? group, AppFailure? failure})> _afterJoinOrCreate(
    Result<SharedGroup, AppFailure> result,
  ) async {
    final failure = _upsertGroupResult(result);
    if (failure != null) return (group: null, failure: failure);
    await syncAll();
    return (
      group: (result as Ok<SharedGroup, AppFailure>).value,
      failure: null,
    );
  }

  /// Issues a new join code for [groupId].
  Future<AppFailure?> rotateCode(String groupId) async =>
      _upsertGroupResult(await _repo.updateGroup(groupId, rotateCode: true));

  Future<AppFailure?> renameGroup(String groupId, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return const AppFailure.badRequest();
    return _upsertGroupResult(await _repo.updateGroup(groupId, name: trimmed));
  }

  /// Deletes the group (owner). On success it is removed with a notice.
  Future<AppFailure?> deleteGroup(String groupId) async =>
      _removeOnSuccess(groupId, await _repo.deleteGroup(groupId));

  /// Leaves the group. On success it is removed with a notice.
  Future<AppFailure?> leaveGroup(String groupId) async =>
      _removeOnSuccess(groupId, await _repo.leaveGroup(groupId));

  Future<AppFailure?> loadMembers(String groupId) async {
    final result = await _repo.listMembers(groupId);
    return _apply(result, (draft, members) {
      draft.members[groupId] = List.of(members);
    });
  }

  Future<AppFailure?> revokeMember(String groupId, String memberId) async {
    final result = await _repo.revokeMember(groupId, memberId);
    return _apply(result, (draft, _) {
      final loaded = draft.members[groupId];
      if (loaded != null) {
        draft.members[groupId] = [
          for (final m in loaded)
            if (m.id != memberId) m,
        ];
      }
      final i = draft.groups.indexWhere((g) => g.id == groupId);
      if (i >= 0) {
        draft.groups[i] = draft.groups[i].copyWith(
          memberCount: math.max(1, draft.groups[i].memberCount - 1),
        );
      }
    });
  }

  // -------------------------------------------------------------------------
  // Places
  // -------------------------------------------------------------------------

  Future<AppFailure?> createPlace(
    String groupId, {
    required String name,
    required String address,
  }) async {
    final result = await _repo.createPlace(
      groupId,
      name: name,
      address: address,
    );
    return _apply(result, (draft, place) => draft.upsertPlace(place));
  }

  Future<AppFailure?> updatePlace(
    String groupId,
    String placeId, {
    String? name,
    String? address,
  }) async {
    final result = await _repo.updatePlace(
      groupId,
      placeId,
      name: name,
      address: address,
    );
    return _apply(result, (draft, place) => draft.upsertPlace(place));
  }

  Future<AppFailure?> deletePlace(String groupId, String placeId) async {
    final result = await _repo.deletePlace(groupId, placeId);
    return _apply(result, (draft, _) => draft.removePlace(placeId));
  }

  // -------------------------------------------------------------------------
  // Events
  // -------------------------------------------------------------------------

  Future<AppFailure?> createEvent(
    String groupId, {
    required String title,
    required String address,
    required DateTime startsAt,
    required DateTime endsAt,
  }) async {
    final result = await _repo.createEvent(
      groupId,
      title: title,
      address: address,
      startsAt: startsAt,
      endsAt: endsAt,
    );
    return _apply(result, (draft, event) => draft.upsertEvent(event));
  }

  Future<AppFailure?> updateEvent(
    String groupId,
    String eventId, {
    String? title,
    String? address,
    DateTime? startsAt,
    DateTime? endsAt,
  }) async {
    final result = await _repo.updateEvent(
      groupId,
      eventId,
      title: title,
      address: address,
      startsAt: startsAt,
      endsAt: endsAt,
    );
    return _apply(result, (draft, event) => draft.upsertEvent(event));
  }

  Future<AppFailure?> deleteEvent(String groupId, String eventId) async {
    final result = await _repo.deleteEvent(groupId, eventId);
    return _apply(result, (draft, _) => draft.removeEvent(eventId));
  }

  // -------------------------------------------------------------------------
  // Day sheet
  // -------------------------------------------------------------------------

  /// Saves the Day sheet for the device-local date of [localDate] (G-R23).
  Future<AppFailure?> saveDaySheet(
    String groupId,
    DateTime localDate,
    List<String> eventIds,
  ) async {
    final date = GroupTimeFormat.dateKey(localDate);
    final result = await _repo.putDaySheet(groupId, date, eventIds);
    return _apply(result, (draft, sheet) {
      draft.sheets[daySheetKey(groupId, date)] = sheet;
    });
  }

  // -------------------------------------------------------------------------
  // Helpers
  // -------------------------------------------------------------------------

  AppFailure? _apply<T>(
    Result<T, AppFailure> result,
    void Function(_Draft draft, T value) apply,
  ) {
    switch (result) {
      case Err<T, AppFailure>(:final error):
        return error;
      case Ok<T, AppFailure>(:final value):
        final draft = _Draft(state);
        apply(draft, value);
        state = draft.applyTo(state);
        return null;
    }
  }

  AppFailure? _upsertGroupResult(Result<SharedGroup, AppFailure> result) =>
      _apply(result, (draft, group) => draft.upsertGroup(group));

  AppFailure? _removeOnSuccess(String groupId, Result<void, AppFailure> r) =>
      _apply(r, (draft, _) {
        final name = draft.removeGroup(groupId);
        if (name != null) draft.notices[groupId] = name;
      });
}

/// A mutable working copy of the group data, applied back in one step.
/// Lists inside the maps are replaced, never mutated, so old states stay
/// valid.
class _Draft {
  _Draft(GroupsState s)
    : groups = List.of(s.groups),
      members = Map.of(s.members),
      places = Map.of(s.places),
      events = Map.of(s.events),
      sheets = Map.of(s.daySheets),
      notices = Map.of(s.removedGroupNotices);

  /// Empty group data (for a full resync); keeps the notices.
  _Draft.empty(GroupsState s)
    : groups = [],
      members = Map.of(s.members),
      places = {},
      events = {},
      sheets = {},
      notices = Map.of(s.removedGroupNotices);

  final List<SharedGroup> groups;
  final Map<String, List<GroupMember>> members;
  final Map<String, List<GroupPlace>> places;
  final Map<String, List<GroupEvent>> events;
  final Map<String, GroupDaySheet> sheets;
  final Map<String, String> notices;

  GroupsState applyTo(GroupsState s) => s.copyWith(
    groups: groups,
    members: members,
    places: places,
    events: events,
    daySheets: sheets,
    removedGroupNotices: notices,
  );

  /// Adds or replaces a group. A group that is back drops its pending
  /// removal notice.
  void upsertGroup(SharedGroup g) {
    notices.remove(g.id);
    final i = groups.indexWhere((x) => x.id == g.id);
    if (i >= 0) {
      groups[i] = g;
    } else {
      groups.add(g);
    }
  }

  /// Removes a group and all its data; returns its name, or null if unknown.
  String? removeGroup(String id) {
    final i = groups.indexWhere((g) => g.id == id);
    final name = i >= 0 ? groups.removeAt(i).name : null;
    members.remove(id);
    places.remove(id);
    events.remove(id);
    sheets.removeWhere((key, _) => key.startsWith('$id|'));
    return name;
  }

  /// Carries a group added locally during a resync over from [old].
  void keepFrom(GroupsState old, String id) {
    upsertGroup(old.groups.firstWhere((g) => g.id == id));
    final p = old.places[id];
    if (p != null) places[id] = p;
    final e = old.events[id];
    if (e != null) events[id] = e;
    for (final entry in old.daySheets.entries) {
      if (entry.key.startsWith('$id|')) sheets[entry.key] = entry.value;
    }
  }

  void upsertPlace(GroupPlace place) {
    final list = places[place.groupId] ?? const <GroupPlace>[];
    final i = list.indexWhere((p) => p.id == place.id);
    places[place.groupId] = i >= 0
        ? [...list.sublist(0, i), place, ...list.sublist(i + 1)]
        : [...list, place];
  }

  void removePlace(String id) {
    for (final key in places.keys.toList()) {
      places[key] = [
        for (final p in places[key]!)
          if (p.id != id) p,
      ];
    }
  }

  void upsertEvent(GroupEvent event) {
    final list = events[event.groupId] ?? const <GroupEvent>[];
    final i = list.indexWhere((e) => e.id == event.id);
    events[event.groupId] = i >= 0
        ? [...list.sublist(0, i), event, ...list.sublist(i + 1)]
        : [...list, event];
  }

  void removeEvent(String id) {
    for (final key in events.keys.toList()) {
      events[key] = [
        for (final e in events[key]!)
          if (e.id != id) e,
      ];
    }
  }

  /// One sync page: tombstones first, then upserts (G-R47).
  void applyPage(SyncResponse page) {
    for (final id in [...page.deletedGroupIds, ...page.revokedGroupIds]) {
      final name = removeGroup(id);
      if (name != null) notices[id] = name;
    }
    page.deletedPlaceIds.forEach(removePlace);
    page.deletedEventIds.forEach(removeEvent);
    page.groups.forEach(upsertGroup);
    page.places.forEach(upsertPlace);
    page.events.forEach(upsertEvent);
    for (final sheet in page.daySheets) {
      sheets[daySheetKey(sheet.groupId, sheet.date)] = sheet;
    }
  }
}
