import 'package:navigatemyday/data/groups/models/group_models.dart';

/// Builds a group for tests. Defaults: owner, 1 member.
SharedGroup fxGroup(
  String id, {
  String? name,
  GroupRole role = GroupRole.owner,
  int memberCount = 1,
  String joinCode = 'ABC123',
}) => SharedGroup(
  id: id,
  name: name ?? 'Group $id',
  joinCode: joinCode,
  role: role,
  memberCount: memberCount,
  changeSeq: 1,
);

/// Builds an event for tests. Times are stored as UTC instants.
GroupEvent fxEvent(
  String id,
  String groupId, {
  String? title,
  required DateTime startsAt,
  DateTime? endsAt,
  String address = '1 Main St',
}) => GroupEvent(
  id: id,
  groupId: groupId,
  title: title ?? 'Event $id',
  address: address,
  startsAt: startsAt.toUtc(),
  endsAt: (endsAt ?? startsAt.add(const Duration(hours: 1))).toUtc(),
);

GroupPlace fxPlace(String id, String groupId, {String? name}) => GroupPlace(
  id: id,
  groupId: groupId,
  name: name ?? 'Place $id',
  address: '2 Side St',
);

GroupMember fxMember(
  String id, {
  String? name,
  GroupRole role = GroupRole.editor,
  bool isMe = false,
}) => GroupMember(
  id: id,
  displayName: name ?? 'Member $id',
  role: role,
  isMe: isMe,
);

/// A sync page for tests.
SyncResponse fxPage({
  String? cursor,
  List<SharedGroup> groups = const [],
  List<GroupPlace> places = const [],
  List<GroupEvent> events = const [],
  List<GroupDaySheet> daySheets = const [],
  List<String> deletedGroupIds = const [],
  List<String> revokedGroupIds = const [],
  List<String> deletedPlaceIds = const [],
  List<String> deletedEventIds = const [],
}) => SyncResponse(
  cursor: cursor,
  groups: groups,
  places: places,
  events: events,
  daySheets: daySheets,
  deletedGroupIds: deletedGroupIds,
  revokedGroupIds: revokedGroupIds,
  deletedPlaceIds: deletedPlaceIds,
  deletedEventIds: deletedEventIds,
);
