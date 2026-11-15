// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'groups_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$GroupsState {

 List<SharedGroup> get groups; Map<String, List<GroupMember>> get members; Map<String, List<GroupPlace>> get places; Map<String, List<GroupEvent>> get events;/// Key: `groupId|yyyy-MM-dd` (device-local date, G-R23).
 Map<String, GroupDaySheet> get daySheets;/// The sync cursor; null means the next sync is a full sync.
 String? get cursor; bool get isSyncing;/// True once a sync finished without an overall failure.
 bool get hasSyncedOnce;/// Why the last sync failed or stopped early; null after a clean sync.
 AppFailure? get syncFailure;/// Group id to name of groups removed by sync, leave or delete, oldest
/// first, for the one-time notice (G-R16, G-R50).
 Map<String, String> get removedGroupNotices;
/// Create a copy of GroupsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GroupsStateCopyWith<GroupsState> get copyWith => _$GroupsStateCopyWithImpl<GroupsState>(this as GroupsState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GroupsState&&const DeepCollectionEquality().equals(other.groups, groups)&&const DeepCollectionEquality().equals(other.members, members)&&const DeepCollectionEquality().equals(other.places, places)&&const DeepCollectionEquality().equals(other.events, events)&&const DeepCollectionEquality().equals(other.daySheets, daySheets)&&(identical(other.cursor, cursor) || other.cursor == cursor)&&(identical(other.isSyncing, isSyncing) || other.isSyncing == isSyncing)&&(identical(other.hasSyncedOnce, hasSyncedOnce) || other.hasSyncedOnce == hasSyncedOnce)&&(identical(other.syncFailure, syncFailure) || other.syncFailure == syncFailure)&&const DeepCollectionEquality().equals(other.removedGroupNotices, removedGroupNotices));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(groups),const DeepCollectionEquality().hash(members),const DeepCollectionEquality().hash(places),const DeepCollectionEquality().hash(events),const DeepCollectionEquality().hash(daySheets),cursor,isSyncing,hasSyncedOnce,syncFailure,const DeepCollectionEquality().hash(removedGroupNotices));

@override
String toString() {
  return 'GroupsState(groups: $groups, members: $members, places: $places, events: $events, daySheets: $daySheets, cursor: $cursor, isSyncing: $isSyncing, hasSyncedOnce: $hasSyncedOnce, syncFailure: $syncFailure, removedGroupNotices: $removedGroupNotices)';
}


}

/// @nodoc
abstract mixin class $GroupsStateCopyWith<$Res>  {
  factory $GroupsStateCopyWith(GroupsState value, $Res Function(GroupsState) _then) = _$GroupsStateCopyWithImpl;
@useResult
$Res call({
 List<SharedGroup> groups, Map<String, List<GroupMember>> members, Map<String, List<GroupPlace>> places, Map<String, List<GroupEvent>> events, Map<String, GroupDaySheet> daySheets, String? cursor, bool isSyncing, bool hasSyncedOnce, AppFailure? syncFailure, Map<String, String> removedGroupNotices
});




}
/// @nodoc
class _$GroupsStateCopyWithImpl<$Res>
    implements $GroupsStateCopyWith<$Res> {
  _$GroupsStateCopyWithImpl(this._self, this._then);

  final GroupsState _self;
  final $Res Function(GroupsState) _then;

/// Create a copy of GroupsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? groups = null,Object? members = null,Object? places = null,Object? events = null,Object? daySheets = null,Object? cursor = freezed,Object? isSyncing = null,Object? hasSyncedOnce = null,Object? syncFailure = freezed,Object? removedGroupNotices = null,}) {
  return _then(_self.copyWith(
groups: null == groups ? _self.groups : groups // ignore: cast_nullable_to_non_nullable
as List<SharedGroup>,members: null == members ? _self.members : members // ignore: cast_nullable_to_non_nullable
as Map<String, List<GroupMember>>,places: null == places ? _self.places : places // ignore: cast_nullable_to_non_nullable
as Map<String, List<GroupPlace>>,events: null == events ? _self.events : events // ignore: cast_nullable_to_non_nullable
as Map<String, List<GroupEvent>>,daySheets: null == daySheets ? _self.daySheets : daySheets // ignore: cast_nullable_to_non_nullable
as Map<String, GroupDaySheet>,cursor: freezed == cursor ? _self.cursor : cursor // ignore: cast_nullable_to_non_nullable
as String?,isSyncing: null == isSyncing ? _self.isSyncing : isSyncing // ignore: cast_nullable_to_non_nullable
as bool,hasSyncedOnce: null == hasSyncedOnce ? _self.hasSyncedOnce : hasSyncedOnce // ignore: cast_nullable_to_non_nullable
as bool,syncFailure: freezed == syncFailure ? _self.syncFailure : syncFailure // ignore: cast_nullable_to_non_nullable
as AppFailure?,removedGroupNotices: null == removedGroupNotices ? _self.removedGroupNotices : removedGroupNotices // ignore: cast_nullable_to_non_nullable
as Map<String, String>,
  ));
}

}


/// Adds pattern-matching-related methods to [GroupsState].
extension GroupsStatePatterns on GroupsState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GroupsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GroupsState() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GroupsState value)  $default,){
final _that = this;
switch (_that) {
case _GroupsState():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GroupsState value)?  $default,){
final _that = this;
switch (_that) {
case _GroupsState() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<SharedGroup> groups,  Map<String, List<GroupMember>> members,  Map<String, List<GroupPlace>> places,  Map<String, List<GroupEvent>> events,  Map<String, GroupDaySheet> daySheets,  String? cursor,  bool isSyncing,  bool hasSyncedOnce,  AppFailure? syncFailure,  Map<String, String> removedGroupNotices)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GroupsState() when $default != null:
return $default(_that.groups,_that.members,_that.places,_that.events,_that.daySheets,_that.cursor,_that.isSyncing,_that.hasSyncedOnce,_that.syncFailure,_that.removedGroupNotices);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<SharedGroup> groups,  Map<String, List<GroupMember>> members,  Map<String, List<GroupPlace>> places,  Map<String, List<GroupEvent>> events,  Map<String, GroupDaySheet> daySheets,  String? cursor,  bool isSyncing,  bool hasSyncedOnce,  AppFailure? syncFailure,  Map<String, String> removedGroupNotices)  $default,) {final _that = this;
switch (_that) {
case _GroupsState():
return $default(_that.groups,_that.members,_that.places,_that.events,_that.daySheets,_that.cursor,_that.isSyncing,_that.hasSyncedOnce,_that.syncFailure,_that.removedGroupNotices);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<SharedGroup> groups,  Map<String, List<GroupMember>> members,  Map<String, List<GroupPlace>> places,  Map<String, List<GroupEvent>> events,  Map<String, GroupDaySheet> daySheets,  String? cursor,  bool isSyncing,  bool hasSyncedOnce,  AppFailure? syncFailure,  Map<String, String> removedGroupNotices)?  $default,) {final _that = this;
switch (_that) {
case _GroupsState() when $default != null:
return $default(_that.groups,_that.members,_that.places,_that.events,_that.daySheets,_that.cursor,_that.isSyncing,_that.hasSyncedOnce,_that.syncFailure,_that.removedGroupNotices);case _:
  return null;

}
}

}

/// @nodoc


class _GroupsState implements GroupsState {
  const _GroupsState({this.groups = const <SharedGroup>[], this.members = const <String, List<GroupMember>>{}, this.places = const <String, List<GroupPlace>>{}, this.events = const <String, List<GroupEvent>>{}, this.daySheets = const <String, GroupDaySheet>{}, this.cursor, this.isSyncing = false, this.hasSyncedOnce = false, this.syncFailure, this.removedGroupNotices = const <String, String>{}});
  

@override@JsonKey() final  List<SharedGroup> groups;
@override@JsonKey() final  Map<String, List<GroupMember>> members;
@override@JsonKey() final  Map<String, List<GroupPlace>> places;
@override@JsonKey() final  Map<String, List<GroupEvent>> events;
/// Key: `groupId|yyyy-MM-dd` (device-local date, G-R23).
@override@JsonKey() final  Map<String, GroupDaySheet> daySheets;
/// The sync cursor; null means the next sync is a full sync.
@override final  String? cursor;
@override@JsonKey() final  bool isSyncing;
/// True once a sync finished without an overall failure.
@override@JsonKey() final  bool hasSyncedOnce;
/// Why the last sync failed or stopped early; null after a clean sync.
@override final  AppFailure? syncFailure;
/// Group id to name of groups removed by sync, leave or delete, oldest
/// first, for the one-time notice (G-R16, G-R50).
@override@JsonKey() final  Map<String, String> removedGroupNotices;

/// Create a copy of GroupsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GroupsStateCopyWith<_GroupsState> get copyWith => __$GroupsStateCopyWithImpl<_GroupsState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _GroupsState&&const DeepCollectionEquality().equals(other.groups, groups)&&const DeepCollectionEquality().equals(other.members, members)&&const DeepCollectionEquality().equals(other.places, places)&&const DeepCollectionEquality().equals(other.events, events)&&const DeepCollectionEquality().equals(other.daySheets, daySheets)&&(identical(other.cursor, cursor) || other.cursor == cursor)&&(identical(other.isSyncing, isSyncing) || other.isSyncing == isSyncing)&&(identical(other.hasSyncedOnce, hasSyncedOnce) || other.hasSyncedOnce == hasSyncedOnce)&&(identical(other.syncFailure, syncFailure) || other.syncFailure == syncFailure)&&const DeepCollectionEquality().equals(other.removedGroupNotices, removedGroupNotices));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(groups),const DeepCollectionEquality().hash(members),const DeepCollectionEquality().hash(places),const DeepCollectionEquality().hash(events),const DeepCollectionEquality().hash(daySheets),cursor,isSyncing,hasSyncedOnce,syncFailure,const DeepCollectionEquality().hash(removedGroupNotices));

@override
String toString() {
  return 'GroupsState(groups: $groups, members: $members, places: $places, events: $events, daySheets: $daySheets, cursor: $cursor, isSyncing: $isSyncing, hasSyncedOnce: $hasSyncedOnce, syncFailure: $syncFailure, removedGroupNotices: $removedGroupNotices)';
}


}

/// @nodoc
abstract mixin class _$GroupsStateCopyWith<$Res> implements $GroupsStateCopyWith<$Res> {
  factory _$GroupsStateCopyWith(_GroupsState value, $Res Function(_GroupsState) _then) = __$GroupsStateCopyWithImpl;
@override @useResult
$Res call({
 List<SharedGroup> groups, Map<String, List<GroupMember>> members, Map<String, List<GroupPlace>> places, Map<String, List<GroupEvent>> events, Map<String, GroupDaySheet> daySheets, String? cursor, bool isSyncing, bool hasSyncedOnce, AppFailure? syncFailure, Map<String, String> removedGroupNotices
});




}
/// @nodoc
class __$GroupsStateCopyWithImpl<$Res>
    implements _$GroupsStateCopyWith<$Res> {
  __$GroupsStateCopyWithImpl(this._self, this._then);

  final _GroupsState _self;
  final $Res Function(_GroupsState) _then;

/// Create a copy of GroupsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? groups = null,Object? members = null,Object? places = null,Object? events = null,Object? daySheets = null,Object? cursor = freezed,Object? isSyncing = null,Object? hasSyncedOnce = null,Object? syncFailure = freezed,Object? removedGroupNotices = null,}) {
  return _then(_GroupsState(
groups: null == groups ? _self.groups : groups // ignore: cast_nullable_to_non_nullable
as List<SharedGroup>,members: null == members ? _self.members : members // ignore: cast_nullable_to_non_nullable
as Map<String, List<GroupMember>>,places: null == places ? _self.places : places // ignore: cast_nullable_to_non_nullable
as Map<String, List<GroupPlace>>,events: null == events ? _self.events : events // ignore: cast_nullable_to_non_nullable
as Map<String, List<GroupEvent>>,daySheets: null == daySheets ? _self.daySheets : daySheets // ignore: cast_nullable_to_non_nullable
as Map<String, GroupDaySheet>,cursor: freezed == cursor ? _self.cursor : cursor // ignore: cast_nullable_to_non_nullable
as String?,isSyncing: null == isSyncing ? _self.isSyncing : isSyncing // ignore: cast_nullable_to_non_nullable
as bool,hasSyncedOnce: null == hasSyncedOnce ? _self.hasSyncedOnce : hasSyncedOnce // ignore: cast_nullable_to_non_nullable
as bool,syncFailure: freezed == syncFailure ? _self.syncFailure : syncFailure // ignore: cast_nullable_to_non_nullable
as AppFailure?,removedGroupNotices: null == removedGroupNotices ? _self.removedGroupNotices : removedGroupNotices // ignore: cast_nullable_to_non_nullable
as Map<String, String>,
  ));
}


}

// dart format on
