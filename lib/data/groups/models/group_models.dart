// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'group_models.freezed.dart';
part 'group_models.g.dart';

/// A member's role in a shared group.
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

  /// Unknown role strings are [GroupRole.viewer] (the least privilege).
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

// ---------------------------------------------------------------------------
// JSON helpers. The backend contract (docs/integrations/nmd-backend.md
// section 4) accepts camelCase and snake_case keys.
// ---------------------------------------------------------------------------

final RegExp _upper = RegExp('[A-Z]');

String _snakeCase(String key) =>
    key.replaceAllMapped(_upper, (m) => '_${m[0]!.toLowerCase()}');

/// Reads `key` (camelCase) or its snake_case twin.
Object? readCamelOrSnake(Map<dynamic, dynamic> json, String key) =>
    json[key] ?? json[_snakeCase(key)];

Object? _readDisplayName(Map<dynamic, dynamic> json, String key) =>
    json['displayName'] ?? json['display_name'] ?? json['name'];

GroupRole _roleFromJson(Object? value) =>
    GroupRole.fromString(value is String ? value : 'viewer');

String _roleToJson(GroupRole role) => role.name;

/// Parses an event time to a UTC instant. A string with an offset is
/// converted; a string without one is read as UTC (the app always sends UTC).
/// A missing or unparsable time throws [FormatException]; it is never
/// defaulted.
DateTime parseUtcInstant(Object? value) {
  if (value is! String || value.isEmpty) {
    throw const FormatException('missing event time');
  }
  final parsed = DateTime.parse(value);
  if (parsed.isUtc) return parsed;
  return DateTime.utc(
    parsed.year,
    parsed.month,
    parsed.day,
    parsed.hour,
    parsed.minute,
    parsed.second,
    parsed.millisecond,
    parsed.microsecond,
  );
}

/// Serialises an instant as UTC ISO-8601 with a trailing `Z`.
String formatUtcInstant(DateTime value) => value.toUtc().toIso8601String();

List<String> _stringList(Object? value) =>
    value is List ? [for (final e in value) e.toString()] : const <String>[];

/// Parses the rows of a sync page; a malformed row is dropped, the rest kept.
List<T> _rows<T>(Object? raw, T Function(Map<String, dynamic>) fromJson) {
  if (raw is! List) return <T>[];
  final rows = <T>[];
  for (final row in raw) {
    if (row is! Map) continue;
    try {
      rows.add(fromJson(Map<String, dynamic>.from(row)));
    } on FormatException {
      continue;
    } on TypeError {
      continue;
    }
  }
  return rows;
}

List<SharedGroup> _groupRows(Object? raw) => _rows(raw, SharedGroup.fromJson);

List<GroupPlace> _placeRows(Object? raw) => _rows(raw, GroupPlace.fromJson);

List<GroupEvent> _eventRows(Object? raw) => _rows(raw, GroupEvent.fromJson);

List<GroupDaySheet> _daySheetRows(Object? raw) =>
    _rows(raw, GroupDaySheet.fromJson);

// ---------------------------------------------------------------------------
// Models
// ---------------------------------------------------------------------------

@freezed
abstract class SharedGroup with _$SharedGroup {
  const factory SharedGroup({
    @JsonKey(defaultValue: '') required String id,
    @JsonKey(defaultValue: '') required String name,
    @JsonKey(readValue: readCamelOrSnake, defaultValue: '')
    required String joinCode,
    @JsonKey(fromJson: _roleFromJson, toJson: _roleToJson)
    required GroupRole role,
    @JsonKey(readValue: readCamelOrSnake, defaultValue: 1)
    required int memberCount,
    @JsonKey(readValue: readCamelOrSnake, defaultValue: 0)
    required int changeSeq,
  }) = _SharedGroup;

  factory SharedGroup.fromJson(Map<String, dynamic> json) =>
      _$SharedGroupFromJson(json);
}

@freezed
abstract class GroupMember with _$GroupMember {
  const factory GroupMember({
    @JsonKey(defaultValue: '') required String id,
    @JsonKey(readValue: _readDisplayName, defaultValue: '')
    required String displayName,
    @JsonKey(fromJson: _roleFromJson, toJson: _roleToJson)
    required GroupRole role,
    @JsonKey(readValue: readCamelOrSnake, defaultValue: false)
    required bool isMe,
    String? provider,
  }) = _GroupMember;

  factory GroupMember.fromJson(Map<String, dynamic> json) =>
      _$GroupMemberFromJson(json);
}

@Freezed(copyWith: false)
abstract class GroupPlace with _$GroupPlace {
  const GroupPlace._();

  const factory GroupPlace({
    @JsonKey(defaultValue: '') required String id,
    @JsonKey(readValue: readCamelOrSnake, defaultValue: '')
    required String groupId,
    @JsonKey(defaultValue: '') required String name,
    @JsonKey(defaultValue: '') required String address,
  }) = _GroupPlace;

  factory GroupPlace.fromJson(Map<String, dynamic> json) =>
      _$GroupPlaceFromJson(json);

  // Hand-written so the legacy GroupsController, which passes nullable
  // arguments, keeps compiling until it is rewired. Remove with it.
  GroupPlace copyWith({
    String? id,
    String? groupId,
    String? name,
    String? address,
  }) => GroupPlace(
    id: id ?? this.id,
    groupId: groupId ?? this.groupId,
    name: name ?? this.name,
    address: address ?? this.address,
  );
}

/// A group event. [startsAt] and [endsAt] are UTC instants.
@Freezed(copyWith: false)
abstract class GroupEvent with _$GroupEvent {
  const GroupEvent._();

  const factory GroupEvent({
    @JsonKey(defaultValue: '') required String id,
    @JsonKey(readValue: readCamelOrSnake, defaultValue: '')
    required String groupId,
    @JsonKey(defaultValue: '') required String title,
    @JsonKey(defaultValue: '') required String address,
    @JsonKey(
      readValue: readCamelOrSnake,
      fromJson: parseUtcInstant,
      toJson: formatUtcInstant,
    )
    required DateTime startsAt,
    @JsonKey(
      readValue: readCamelOrSnake,
      fromJson: parseUtcInstant,
      toJson: formatUtcInstant,
    )
    required DateTime endsAt,
  }) = _GroupEvent;

  factory GroupEvent.fromJson(Map<String, dynamic> json) =>
      _$GroupEventFromJson(json);

  // Hand-written so the legacy GroupsController, which passes nullable
  // arguments, keeps compiling until it is rewired. Remove with it.
  GroupEvent copyWith({
    String? id,
    String? groupId,
    String? title,
    String? address,
    DateTime? startsAt,
    DateTime? endsAt,
  }) => GroupEvent(
    id: id ?? this.id,
    groupId: groupId ?? this.groupId,
    title: title ?? this.title,
    address: address ?? this.address,
    startsAt: startsAt ?? this.startsAt,
    endsAt: endsAt ?? this.endsAt,
  );
}

/// The events chosen for one day (`date` is `YYYY-MM-DD`).
@Freezed(makeCollectionsUnmodifiable: false)
abstract class GroupDaySheet with _$GroupDaySheet {
  const factory GroupDaySheet({
    @JsonKey(readValue: readCamelOrSnake, defaultValue: '')
    required String groupId,
    @JsonKey(defaultValue: '') required String date,
    @JsonKey(readValue: readCamelOrSnake, fromJson: _stringList)
    required List<String> eventIds,
  }) = _GroupDaySheet;

  factory GroupDaySheet.fromJson(Map<String, dynamic> json) =>
      _$GroupDaySheetFromJson(json);
}

/// One page of `POST /sync`. Malformed rows in a page are dropped.
@Freezed(makeCollectionsUnmodifiable: false)
abstract class SyncResponse with _$SyncResponse {
  @JsonSerializable(explicitToJson: true)
  const factory SyncResponse({
    String? cursor,
    @JsonKey(fromJson: _groupRows)
    @Default(<SharedGroup>[])
    List<SharedGroup> groups,
    @JsonKey(fromJson: _placeRows)
    @Default(<GroupPlace>[])
    List<GroupPlace> places,
    @JsonKey(fromJson: _eventRows)
    @Default(<GroupEvent>[])
    List<GroupEvent> events,
    @JsonKey(readValue: readCamelOrSnake, fromJson: _daySheetRows)
    @Default(<GroupDaySheet>[])
    List<GroupDaySheet> daySheets,
    @JsonKey(readValue: readCamelOrSnake, fromJson: _stringList)
    @Default(<String>[])
    List<String> deletedGroupIds,
    @JsonKey(readValue: readCamelOrSnake, fromJson: _stringList)
    @Default(<String>[])
    List<String> deletedPlaceIds,
    @JsonKey(readValue: readCamelOrSnake, fromJson: _stringList)
    @Default(<String>[])
    List<String> deletedEventIds,
    @JsonKey(readValue: readCamelOrSnake, fromJson: _stringList)
    @Default(<String>[])
    List<String> revokedGroupIds,
    @JsonKey(readValue: readCamelOrSnake) @Default(false) bool hasMore,
  }) = _SyncResponse;

  factory SyncResponse.fromJson(Map<String, dynamic> json) =>
      _$SyncResponseFromJson(json);
}
