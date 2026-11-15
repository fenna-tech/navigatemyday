// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'group_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SharedGroup _$SharedGroupFromJson(Map<String, dynamic> json) => _SharedGroup(
  id: json['id'] as String? ?? '',
  name: json['name'] as String? ?? '',
  joinCode: readCamelOrSnake(json, 'joinCode') as String? ?? '',
  role: _roleFromJson(json['role']),
  memberCount: (readCamelOrSnake(json, 'memberCount') as num?)?.toInt(),
  changeSeq: _seqFromJson(readCamelOrSnake(json, 'changeSeq')),
);

Map<String, dynamic> _$SharedGroupToJson(_SharedGroup instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'joinCode': instance.joinCode,
      'role': _roleToJson(instance.role),
      'memberCount': instance.memberCount,
      'changeSeq': instance.changeSeq,
    };

_GroupMember _$GroupMemberFromJson(Map<String, dynamic> json) => _GroupMember(
  id: _readMemberId(json, 'id') as String? ?? '',
  displayName: _readDisplayName(json, 'displayName') as String? ?? '',
  role: _roleFromJson(json['role']),
  isMe: _readIsMe(json, 'isMe') as bool? ?? false,
  provider: _readProvider(json, 'provider') as String?,
  email: _readEmail(json, 'email') as String?,
  joinedAt: _optionalInstant(readCamelOrSnake(json, 'joinedAt')),
);

Map<String, dynamic> _$GroupMemberToJson(_GroupMember instance) =>
    <String, dynamic>{
      'id': instance.id,
      'displayName': instance.displayName,
      'role': _roleToJson(instance.role),
      'isMe': instance.isMe,
      'provider': instance.provider,
      'email': instance.email,
      'joinedAt': instance.joinedAt?.toIso8601String(),
    };

_GroupPlace _$GroupPlaceFromJson(Map<String, dynamic> json) => _GroupPlace(
  id: json['id'] as String? ?? '',
  groupId: readCamelOrSnake(json, 'groupId') as String? ?? '',
  name: json['name'] as String? ?? '',
  address: json['address'] as String? ?? '',
  lat: _doubleFromJson(json['lat']),
  lng: _doubleFromJson(json['lng']),
);

Map<String, dynamic> _$GroupPlaceToJson(_GroupPlace instance) =>
    <String, dynamic>{
      'id': instance.id,
      'groupId': instance.groupId,
      'name': instance.name,
      'address': instance.address,
      'lat': instance.lat,
      'lng': instance.lng,
    };

_GroupEvent _$GroupEventFromJson(Map<String, dynamic> json) => _GroupEvent(
  id: json['id'] as String? ?? '',
  groupId: readCamelOrSnake(json, 'groupId') as String? ?? '',
  title: json['title'] as String? ?? '',
  address: json['address'] as String? ?? '',
  startsAt: parseUtcInstant(readCamelOrSnake(json, 'startsAt')),
  endsAt: parseUtcInstant(readCamelOrSnake(json, 'endsAt')),
  lat: _doubleFromJson(json['lat']),
  lng: _doubleFromJson(json['lng']),
);

Map<String, dynamic> _$GroupEventToJson(_GroupEvent instance) =>
    <String, dynamic>{
      'id': instance.id,
      'groupId': instance.groupId,
      'title': instance.title,
      'address': instance.address,
      'startsAt': formatUtcInstant(instance.startsAt),
      'endsAt': formatUtcInstant(instance.endsAt),
      'lat': instance.lat,
      'lng': instance.lng,
    };

_GroupDaySheet _$GroupDaySheetFromJson(Map<String, dynamic> json) =>
    _GroupDaySheet(
      groupId: readCamelOrSnake(json, 'groupId') as String? ?? '',
      date: json['date'] as String? ?? '',
      eventIds: _stringList(readCamelOrSnake(json, 'eventIds')),
    );

Map<String, dynamic> _$GroupDaySheetToJson(_GroupDaySheet instance) =>
    <String, dynamic>{
      'groupId': instance.groupId,
      'date': instance.date,
      'eventIds': instance.eventIds,
    };

_SyncResponse _$SyncResponseFromJson(Map<String, dynamic> json) =>
    _SyncResponse(
      cursor: json['cursor'] as String?,
      groups: json['groups'] == null
          ? const <SharedGroup>[]
          : _groupRows(json['groups']),
      places: json['places'] == null
          ? const <GroupPlace>[]
          : _placeRows(json['places']),
      events: json['events'] == null
          ? const <GroupEvent>[]
          : _eventRows(json['events']),
      daySheets: readCamelOrSnake(json, 'daySheets') == null
          ? const <GroupDaySheet>[]
          : _daySheetRows(readCamelOrSnake(json, 'daySheets')),
      deletedGroupIds: _readDeletedGroups(json, 'deletedGroupIds') == null
          ? const <String>[]
          : _stringList(_readDeletedGroups(json, 'deletedGroupIds')),
      deletedPlaceIds: _readDeletedPlaces(json, 'deletedPlaceIds') == null
          ? const <String>[]
          : _stringList(_readDeletedPlaces(json, 'deletedPlaceIds')),
      deletedEventIds: _readDeletedEvents(json, 'deletedEventIds') == null
          ? const <String>[]
          : _stringList(_readDeletedEvents(json, 'deletedEventIds')),
      revokedGroupIds: _readRevoked(json, 'revokedGroupIds') == null
          ? const <String>[]
          : _stringList(_readRevoked(json, 'revokedGroupIds')),
      hasMore: readCamelOrSnake(json, 'hasMore') as bool? ?? false,
    );

Map<String, dynamic> _$SyncResponseToJson(_SyncResponse instance) =>
    <String, dynamic>{
      'cursor': instance.cursor,
      'groups': instance.groups.map((e) => e.toJson()).toList(),
      'places': instance.places.map((e) => e.toJson()).toList(),
      'events': instance.events.map((e) => e.toJson()).toList(),
      'daySheets': instance.daySheets.map((e) => e.toJson()).toList(),
      'deletedGroupIds': instance.deletedGroupIds,
      'deletedPlaceIds': instance.deletedPlaceIds,
      'deletedEventIds': instance.deletedEventIds,
      'revokedGroupIds': instance.revokedGroupIds,
      'hasMore': instance.hasMore,
    };
