enum GroupRole {
  owner,
  editor,
  viewer;

  String get label {
    switch (this) {
      case GroupRole.owner:
        return 'Owner';
      case GroupRole.editor:
        return 'Editor';
      case GroupRole.viewer:
        return 'Viewer';
    }
  }

  bool get canEdit => this == GroupRole.owner || this == GroupRole.editor;

  bool get isOwner => this == GroupRole.owner;

  static GroupRole fromString(String value) {
    switch (value.trim().toLowerCase()) {
      case 'owner':
        return GroupRole.owner;
      case 'editor':
        return GroupRole.editor;
      case 'viewer':
      default:
        return GroupRole.viewer;
    }
  }
}

class SharedGroup {
  final String id;
  final String name;
  final String joinCode;
  final GroupRole role;
  final int memberCount;
  final int changeSeq;

  const SharedGroup({
    required this.id,
    required this.name,
    required this.joinCode,
    required this.role,
    required this.memberCount,
    required this.changeSeq,
  });

  factory SharedGroup.fromJson(Map<String, dynamic> json) {
    return SharedGroup(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      joinCode: (json['joinCode'] ?? json['join_code'] as String?) ?? '',
      role: GroupRole.fromString(
        (json['role'] as String?) ?? 'viewer',
      ),
      memberCount:
          (json['memberCount'] ?? json['member_count'] as num?)?.toInt() ?? 1,
      changeSeq:
          (json['changeSeq'] ?? json['change_seq'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'joinCode': joinCode,
      'role': role.name,
      'memberCount': memberCount,
      'changeSeq': changeSeq,
    };
  }

  SharedGroup copyWith({
    String? id,
    String? name,
    String? joinCode,
    GroupRole? role,
    int? memberCount,
    int? changeSeq,
  }) {
    return SharedGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      joinCode: joinCode ?? this.joinCode,
      role: role ?? this.role,
      memberCount: memberCount ?? this.memberCount,
      changeSeq: changeSeq ?? this.changeSeq,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SharedGroup &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          joinCode == other.joinCode &&
          role == other.role &&
          memberCount == other.memberCount &&
          changeSeq == other.changeSeq;

  @override
  int get hashCode => Object.hash(
        id,
        name,
        joinCode,
        role,
        memberCount,
        changeSeq,
      );

  @override
  String toString() =>
      'SharedGroup(id: $id, name: $name, joinCode: $joinCode, role: $role, memberCount: $memberCount, changeSeq: $changeSeq)';
}

class GroupMember {
  final String id;
  final String displayName;
  final GroupRole role;
  final bool isMe;
  final String? provider;

  const GroupMember({
    required this.id,
    required this.displayName,
    required this.role,
    required this.isMe,
    this.provider,
  });

  factory GroupMember.fromJson(Map<String, dynamic> json) {
    return GroupMember(
      id: (json['id'] as String?) ?? '',
      displayName: (json['displayName'] ??
              json['display_name'] ??
              json['name'] as String?) ??
          '',
      role: GroupRole.fromString(
        (json['role'] as String?) ?? 'viewer',
      ),
      isMe: (json['isMe'] ?? json['is_me'] as bool?) ?? false,
      provider: json['provider'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'displayName': displayName,
      'role': role.name,
      'isMe': isMe,
      if (provider != null) 'provider': provider,
    };
  }

  GroupMember copyWith({
    String? id,
    String? displayName,
    GroupRole? role,
    bool? isMe,
    String? provider,
  }) {
    return GroupMember(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      isMe: isMe ?? this.isMe,
      provider: provider ?? this.provider,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupMember &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          displayName == other.displayName &&
          role == other.role &&
          isMe == other.isMe &&
          provider == other.provider;

  @override
  int get hashCode => Object.hash(id, displayName, role, isMe, provider);

  @override
  String toString() =>
      'GroupMember(id: $id, displayName: $displayName, role: $role, isMe: $isMe, provider: $provider)';
}

class GroupPlace {
  final String id;
  final String groupId;
  final String name;
  final String address;

  const GroupPlace({
    required this.id,
    required this.groupId,
    required this.name,
    required this.address,
  });

  factory GroupPlace.fromJson(Map<String, dynamic> json) {
    return GroupPlace(
      id: (json['id'] as String?) ?? '',
      groupId: (json['groupId'] ?? json['group_id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      address: (json['address'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'groupId': groupId,
      'name': name,
      'address': address,
    };
  }

  GroupPlace copyWith({
    String? id,
    String? groupId,
    String? name,
    String? address,
  }) {
    return GroupPlace(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      name: name ?? this.name,
      address: address ?? this.address,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupPlace &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          groupId == other.groupId &&
          name == other.name &&
          address == other.address;

  @override
  int get hashCode => Object.hash(id, groupId, name, address);

  @override
  String toString() =>
      'GroupPlace(id: $id, groupId: $groupId, name: $name, address: $address)';
}

class GroupEvent {
  final String id;
  final String groupId;
  final String title;
  final String address;
  final DateTime startsAt;
  final DateTime endsAt;

  const GroupEvent({
    required this.id,
    required this.groupId,
    required this.title,
    required this.address,
    required this.startsAt,
    required this.endsAt,
  });

  factory GroupEvent.fromJson(Map<String, dynamic> json) {
    final rawStartsAt = json['startsAt'] ?? json['starts_at'];
    final rawEndsAt = json['endsAt'] ?? json['ends_at'];
    return GroupEvent(
      id: (json['id'] as String?) ?? '',
      groupId: (json['groupId'] ?? json['group_id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      address: (json['address'] as String?) ?? '',
      startsAt: rawStartsAt != null
          ? DateTime.parse(rawStartsAt as String)
          : DateTime.fromMillisecondsSinceEpoch(0),
      endsAt: rawEndsAt != null
          ? DateTime.parse(rawEndsAt as String)
          : DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'groupId': groupId,
      'title': title,
      'address': address,
      'startsAt': startsAt.toIso8601String(),
      'endsAt': endsAt.toIso8601String(),
    };
  }

  GroupEvent copyWith({
    String? id,
    String? groupId,
    String? title,
    String? address,
    DateTime? startsAt,
    DateTime? endsAt,
  }) {
    return GroupEvent(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      title: title ?? this.title,
      address: address ?? this.address,
      startsAt: startsAt ?? this.startsAt,
      endsAt: endsAt ?? this.endsAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupEvent &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          groupId == other.groupId &&
          title == other.title &&
          address == other.address &&
          startsAt == other.startsAt &&
          endsAt == other.endsAt;

  @override
  int get hashCode => Object.hash(
        id,
        groupId,
        title,
        address,
        startsAt,
        endsAt,
      );

  @override
  String toString() =>
      'GroupEvent(id: $id, groupId: $groupId, title: $title, address: $address, startsAt: $startsAt, endsAt: $endsAt)';
}

class GroupDaySheet {
  final String groupId;
  final String date; // YYYY-MM-DD
  final List<String> eventIds;

  const GroupDaySheet({
    required this.groupId,
    required this.date,
    required this.eventIds,
  });

  factory GroupDaySheet.fromJson(Map<String, dynamic> json) {
    final rawIds = json['eventIds'] ?? json['event_ids'];
    return GroupDaySheet(
      groupId: (json['groupId'] ?? json['group_id'] as String?) ?? '',
      date: (json['date'] as String?) ?? '',
      eventIds: rawIds is List
          ? rawIds.map((e) => e.toString()).toList()
          : const <String>[],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'groupId': groupId,
      'date': date,
      'eventIds': eventIds,
    };
  }

  GroupDaySheet copyWith({
    String? groupId,
    String? date,
    List<String>? eventIds,
  }) {
    return GroupDaySheet(
      groupId: groupId ?? this.groupId,
      date: date ?? this.date,
      eventIds: eventIds ?? this.eventIds,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! GroupDaySheet || runtimeType != other.runtimeType) return false;
    if (groupId != other.groupId || date != other.date) return false;
    if (eventIds.length != other.eventIds.length) return false;
    for (var i = 0; i < eventIds.length; i++) {
      if (eventIds[i] != other.eventIds[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
        groupId,
        date,
        Object.hashAll(eventIds),
      );

  @override
  String toString() =>
      'GroupDaySheet(groupId: $groupId, date: $date, eventIds: $eventIds)';
}

class SyncResponse {
  final String? cursor;
  final List<SharedGroup> groups;
  final List<GroupPlace> places;
  final List<GroupEvent> events;
  final List<GroupDaySheet> daySheets;
  final List<String> deletedGroupIds;
  final List<String> deletedPlaceIds;
  final List<String> deletedEventIds;
  final List<String> revokedGroupIds;
  final bool hasMore;

  const SyncResponse({
    this.cursor,
    this.groups = const [],
    this.places = const [],
    this.events = const [],
    this.daySheets = const [],
    this.deletedGroupIds = const [],
    this.deletedPlaceIds = const [],
    this.deletedEventIds = const [],
    this.revokedGroupIds = const [],
    this.hasMore = false,
  });

  factory SyncResponse.fromJson(Map<String, dynamic> json) {
    List<T> parseList<T>(
      dynamic raw,
      T Function(Map<String, dynamic>) fromJson,
    ) {
      if (raw is List) {
        return raw
            .whereType<Map<String, dynamic>>()
            .map(fromJson)
            .toList();
      }
      return const [];
    }

    List<String> parseStringList(dynamic raw) {
      if (raw is List) {
        return raw.map((e) => e.toString()).toList();
      }
      return const [];
    }

    return SyncResponse(
      cursor: json['cursor'] as String?,
      groups: parseList(
        json['groups'],
        SharedGroup.fromJson,
      ),
      places: parseList(
        json['places'],
        GroupPlace.fromJson,
      ),
      events: parseList(
        json['events'],
        GroupEvent.fromJson,
      ),
      daySheets: parseList(
        json['daySheets'] ?? json['day_sheets'],
        GroupDaySheet.fromJson,
      ),
      deletedGroupIds: parseStringList(
        json['deletedGroupIds'] ?? json['deleted_group_ids'],
      ),
      deletedPlaceIds: parseStringList(
        json['deletedPlaceIds'] ?? json['deleted_place_ids'],
      ),
      deletedEventIds: parseStringList(
        json['deletedEventIds'] ?? json['deleted_event_ids'],
      ),
      revokedGroupIds: parseStringList(
        json['revokedGroupIds'] ?? json['revoked_group_ids'],
      ),
      hasMore: (json['hasMore'] ?? json['has_more'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (cursor != null) 'cursor': cursor,
      'groups': groups.map((g) => g.toJson()).toList(),
      'places': places.map((p) => p.toJson()).toList(),
      'events': events.map((e) => e.toJson()).toList(),
      'daySheets': daySheets.map((d) => d.toJson()).toList(),
      'deletedGroupIds': deletedGroupIds,
      'deletedPlaceIds': deletedPlaceIds,
      'deletedEventIds': deletedEventIds,
      'revokedGroupIds': revokedGroupIds,
      'hasMore': hasMore,
    };
  }

  SyncResponse copyWith({
    String? cursor,
    List<SharedGroup>? groups,
    List<GroupPlace>? places,
    List<GroupEvent>? events,
    List<GroupDaySheet>? daySheets,
    List<String>? deletedGroupIds,
    List<String>? deletedPlaceIds,
    List<String>? deletedEventIds,
    List<String>? revokedGroupIds,
    bool? hasMore,
  }) {
    return SyncResponse(
      cursor: cursor ?? this.cursor,
      groups: groups ?? this.groups,
      places: places ?? this.places,
      events: events ?? this.events,
      daySheets: daySheets ?? this.daySheets,
      deletedGroupIds: deletedGroupIds ?? this.deletedGroupIds,
      deletedPlaceIds: deletedPlaceIds ?? this.deletedPlaceIds,
      deletedEventIds: deletedEventIds ?? this.deletedEventIds,
      revokedGroupIds: revokedGroupIds ?? this.revokedGroupIds,
      hasMore: hasMore ?? this.hasMore,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SyncResponse || runtimeType != other.runtimeType) return false;
    return cursor == other.cursor && hasMore == other.hasMore;
  }

  @override
  int get hashCode => Object.hash(cursor, hasMore);

  @override
  String toString() =>
      'SyncResponse(cursor: $cursor, groups: ${groups.length}, places: ${places.length}, events: ${events.length}, daySheets: ${daySheets.length}, hasMore: $hasMore)';
}

class NmdApiException implements Exception {
  final int statusCode;
  final String code;
  final String message;

  const NmdApiException({
    required this.statusCode,
    required this.code,
    required this.message,
  });

  factory NmdApiException.fromJson(int statusCode, Map<String, dynamic> json) {
    final code = (json['code'] as String?) ?? statusCodeToCode(statusCode);
    final message = (json['error'] as String?) ??
        (json['message'] as String?) ??
        'Request failed with status $statusCode';
    return NmdApiException(
      statusCode: statusCode,
      code: code,
      message: message,
    );
  }

  static String statusCodeToCode(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'bad_request';
      case 401:
        return 'unauthorized';
      case 403:
        return 'forbidden';
      case 404:
        return 'not_found';
      case 409:
        return 'conflict';
      case 410:
        return 'gone';
      default:
        return 'server';
    }
  }

  @override
  String toString() =>
      'NmdApiException($statusCode, code: $code, message: $message)';
}
