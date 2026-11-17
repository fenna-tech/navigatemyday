import 'dart:math';

import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/fakes/sample_groups.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/http/uuid_v4.dart';
import 'package:navigatemyday/data/groups/groups_repository.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/result.dart';

/// Stateful in-memory [GroupsRepository] for the demo flavor and tests. No
/// network, no secure storage: every mutation is applied locally and
/// [syncAll] returns the current snapshot as one page.
///
/// Seeded with the storyboard "Family Care" group (see [buildSampleGroups])
/// unless [seeded] is false. Never used in the dev or prod flavors.
class FakeGroupsRepository implements GroupsRepository {
  FakeGroupsRepository({
    Clock clock = const SystemClock(),
    bool seeded = true,
    Random? random,
  }) : _random = random ?? Random() {
    if (seeded) {
      final data = buildSampleGroups(clock.now());
      _groups.addAll(data.groups);
      _members.addAll({
        for (final e in data.members.entries) e.key: [...e.value],
      });
      _places.addAll({
        for (final e in data.places.entries) e.key: [...e.value],
      });
      _events.addAll({
        for (final e in data.events.entries) e.key: [...e.value],
      });
      _sheets.addAll({
        for (final e in data.daySheets.entries) e.key: {...e.value},
      });
    }
  }

  /// A repository with no groups.
  FakeGroupsRepository.empty({Clock clock = const SystemClock()})
    : this(clock: clock, seeded: false);

  final Random _random;

  final List<SharedGroup> _groups = [];
  final Map<String, List<GroupMember>> _members = {};
  final Map<String, List<GroupPlace>> _places = {};
  final Map<String, List<GroupEvent>> _events = {};
  final Map<String, Map<String, GroupDaySheet>> _sheets = {};

  int _syncs = 0;
  AppFailure? _nextFailure;

  /// The next call (any method but [checkHealth]) returns this failure once.
  void failNextWith(AppFailure failure) => _nextFailure = failure;

  /// Current groups, in insertion order.
  List<SharedGroup> get groups => List.unmodifiable(_groups);

  /// How many times [syncAll] or [sync] ran.
  int get syncCount => _syncs;

  AppFailure? _takeFailure() {
    final failure = _nextFailure;
    _nextFailure = null;
    return failure;
  }

  Future<Result<T, AppFailure>> _run<T>(T Function() action) async {
    final failure = _takeFailure();
    if (failure != null) return Err(failure);
    try {
      return Ok(action());
    } on _Missing {
      return const Err(AppFailure.notFound(statusCode: 404));
    } on _Forbidden {
      return const Err(AppFailure.forbidden(statusCode: 403));
    }
  }

  /// A UUID v4, like the ids the server and the repository create.
  String _newId(String prefix) => uuidV4(_random);

  static const _codeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  String _newCode() => List.generate(
    6,
    (_) => _codeAlphabet[_random.nextInt(_codeAlphabet.length)],
  ).join();

  int _indexOf(String groupId) {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index < 0) throw const _Missing();
    return index;
  }

  void _add(SharedGroup group, List<GroupMember> members) {
    final index = _groups.indexWhere((g) => g.id == group.id);
    if (index >= 0) {
      _groups[index] = group;
    } else {
      _groups.add(group);
    }
    _members[group.id] = List.of(members);
    _places.remove(group.id);
    _events.remove(group.id);
    _sheets.remove(group.id);
  }

  void _remove(String groupId) {
    _groups.removeWhere((g) => g.id == groupId);
    _members.remove(groupId);
    _places.remove(groupId);
    _events.remove(groupId);
    _sheets.remove(groupId);
  }

  @override
  Future<Result<SharedGroup, AppFailure>> createGroup({required String name}) =>
      _run(() {
        final group = SharedGroup(
          id: _newId('group'),
          name: name,
          joinCode: _newCode(),
          role: GroupRole.owner,
          changeSeq: 1,
        );
        _add(group, const [
          GroupMember(
            id: 'member_you',
            displayName: 'You (Owner)',
            role: GroupRole.owner,
            isMe: true,
          ),
        ]);
        return group;
      });

  @override
  Future<Result<SharedGroup, AppFailure>> joinGroup({
    required String code,
    bool asViewer = false,
  }) => _run(() {
    final role = asViewer ? GroupRole.viewer : GroupRole.editor;
    final group = SharedGroup(
      id: _newId('group'),
      name: 'Shared Group ($code)',
      // The server sends the join code to the owner only.
      joinCode: '',
      role: role,
      changeSeq: 1,
    );
    _add(group, [
      const GroupMember(
        id: 'member_owner',
        displayName: 'Owner',
        role: GroupRole.owner,
        isMe: false,
      ),
      GroupMember(
        id: 'member_you',
        displayName: 'You (${_roleName(role)})',
        role: role,
        isMe: true,
      ),
    ]);
    return group;
  });

  @override
  Future<Result<List<SharedGroup>, AppFailure>> restore() =>
      _run(() => List.of(_groups));

  @override
  Future<Result<List<SharedGroup>, AppFailure>> restoreIfEmpty() =>
      _run(() => const <SharedGroup>[]);

  SyncResponse _snapshot() => SyncResponse(
    cursor: 'fake-${++_syncs}',
    groups: List.of(_groups),
    places: [for (final list in _places.values) ...list],
    events: [for (final list in _events.values) ...list],
    daySheets: [for (final byDate in _sheets.values) ...byDate.values],
  );

  @override
  Future<Result<SyncResponse, AppFailure>> sync({String? cursor}) =>
      _run(_snapshot);

  @override
  Future<Result<SyncOutcome, AppFailure>> syncAll({String? cursor}) => _run(() {
    final page = _snapshot();
    return SyncOutcome(cursor: page.cursor, pages: [page]);
  });

  @override
  Future<Result<SharedGroup, AppFailure>> updateGroup(
    String groupId, {
    String? name,
    bool rotateCode = false,
  }) => _run(() {
    final index = _indexOf(groupId);
    final current = _groups[index];
    final updated = current.copyWith(
      name: name ?? current.name,
      joinCode: rotateCode ? _newCode() : current.joinCode,
      changeSeq: current.changeSeq + 1,
    );
    _groups[index] = updated;
    return updated;
  });

  @override
  Future<Result<void, AppFailure>> deleteGroup(String groupId) => _run(() {
    _indexOf(groupId);
    _remove(groupId);
  });

  @override
  Future<Result<void, AppFailure>> leaveGroup(String groupId) => _run(() {
    _indexOf(groupId);
    _remove(groupId);
  });

  @override
  Future<Result<List<GroupMember>, AppFailure>> listMembers(String groupId) =>
      _run(() {
        final group = _groups[_indexOf(groupId)];
        // Like the server: the members list is owner-only.
        if (!group.role.isOwner) throw const _Forbidden();
        return List.of(_members[groupId] ?? const <GroupMember>[]);
      });

  @override
  Future<Result<GroupMember, AppFailure>> updateMyMember(
    String groupId, {
    String? deviceName,
    String? provider,
    String? idToken,
  }) => _run(() {
    _indexOf(groupId);
    final members = _members[groupId] ?? <GroupMember>[];
    final index = members.indexWhere((m) => m.isMe);
    if (index < 0) throw const _Missing();
    final updated = members[index].copyWith(
      displayName: deviceName ?? members[index].displayName,
      provider: provider ?? members[index].provider,
    );
    members[index] = updated;
    return updated;
  });

  @override
  Future<Result<void, AppFailure>> revokeMember(
    String groupId,
    String memberId,
  ) => _run(() {
    final index = _indexOf(groupId);
    final members = _members[groupId] ?? <GroupMember>[];
    final before = members.length;
    members.removeWhere((m) => m.id == memberId);
    if (members.length == before) throw const _Missing();
    final group = _groups[index];
    _groups[index] = group.copyWith(changeSeq: group.changeSeq + 1);
  });

  @override
  Future<Result<GroupPlace, AppFailure>> createPlace(
    String groupId, {
    String? id,
    required String name,
    required String address,
  }) => _run(() {
    _indexOf(groupId);
    final place = GroupPlace(
      id: id ?? _newId('place'),
      groupId: groupId,
      name: name,
      address: address,
    );
    _places.putIfAbsent(groupId, () => []).add(place);
    return place;
  });

  @override
  Future<Result<GroupPlace, AppFailure>> updatePlace(
    String groupId,
    String placeId, {
    String? name,
    String? address,
  }) => _run(() {
    _indexOf(groupId);
    final list = _places[groupId] ?? <GroupPlace>[];
    final index = list.indexWhere((p) => p.id == placeId);
    if (index < 0) throw const _Missing();
    final current = list[index];
    final updated = current.copyWith(
      name: name ?? current.name,
      address: address ?? current.address,
    );
    list[index] = updated;
    return updated;
  });

  @override
  Future<Result<void, AppFailure>> deletePlace(
    String groupId,
    String placeId,
  ) => _run(() {
    _indexOf(groupId);
    final list = _places[groupId] ?? <GroupPlace>[];
    final before = list.length;
    list.removeWhere((p) => p.id == placeId);
    if (list.length == before) throw const _Missing();
  });

  @override
  Future<Result<GroupEvent, AppFailure>> createEvent(
    String groupId, {
    String? id,
    required String title,
    required String address,
    required DateTime startsAt,
    required DateTime endsAt,
  }) => _run(() {
    _indexOf(groupId);
    final event = GroupEvent(
      id: id ?? _newId('event'),
      groupId: groupId,
      title: title,
      address: address,
      startsAt: startsAt.toUtc(),
      endsAt: endsAt.toUtc(),
    );
    _events.putIfAbsent(groupId, () => []).add(event);
    return event;
  });

  @override
  Future<Result<GroupEvent, AppFailure>> updateEvent(
    String groupId,
    String eventId, {
    String? title,
    String? address,
    DateTime? startsAt,
    DateTime? endsAt,
  }) => _run(() {
    _indexOf(groupId);
    final list = _events[groupId] ?? <GroupEvent>[];
    final index = list.indexWhere((e) => e.id == eventId);
    if (index < 0) throw const _Missing();
    final current = list[index];
    final updated = current.copyWith(
      title: title ?? current.title,
      address: address ?? current.address,
      startsAt: startsAt?.toUtc() ?? current.startsAt,
      endsAt: endsAt?.toUtc() ?? current.endsAt,
    );
    list[index] = updated;
    return updated;
  });

  @override
  Future<Result<void, AppFailure>> deleteEvent(
    String groupId,
    String eventId,
  ) => _run(() {
    _indexOf(groupId);
    final list = _events[groupId] ?? <GroupEvent>[];
    final before = list.length;
    list.removeWhere((e) => e.id == eventId);
    if (list.length == before) throw const _Missing();
  });

  @override
  Future<Result<GroupDaySheet, AppFailure>> putDaySheet(
    String groupId,
    String date,
    List<String> eventIds,
  ) => _run(() {
    _indexOf(groupId);
    final sheet = GroupDaySheet(
      groupId: groupId,
      date: date,
      eventIds: List.of(eventIds),
    );
    _sheets.putIfAbsent(groupId, () => {})[date] = sheet;
    return sheet;
  });

  @override
  Future<bool> checkHealth() async => true;
}

/// English role name for fake member names (the fake is not user-facing l10n).
String _roleName(GroupRole role) => switch (role) {
  GroupRole.owner => 'Owner',
  GroupRole.editor => 'Editor',
  GroupRole.viewer => 'Viewer',
};

class _Missing implements Exception {
  const _Missing();
}

class _Forbidden implements Exception {
  const _Forbidden();
}
