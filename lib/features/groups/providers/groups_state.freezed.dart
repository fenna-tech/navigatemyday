// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'groups_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$GroupsState {

 List<SharedGroup> get groups; Map<String, List<GroupMember>> get members; Map<String, List<GroupPlace>> get places; Map<String, List<GroupEvent>> get events;/// The sync cursor; null means the next sync is a full sync.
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
  final _this = this as GroupsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GroupsState&&const DeepCollectionEquality().equals(other.groups, _this.groups)&&const DeepCollectionEquality().equals(other.members, _this.members)&&const DeepCollectionEquality().equals(other.places, _this.places)&&const DeepCollectionEquality().equals(other.events, _this.events)&&(identical(other.cursor, _this.cursor) || other.cursor == _this.cursor)&&(identical(other.isSyncing, _this.isSyncing) || other.isSyncing == _this.isSyncing)&&(identical(other.hasSyncedOnce, _this.hasSyncedOnce) || other.hasSyncedOnce == _this.hasSyncedOnce)&&(identical(other.syncFailure, _this.syncFailure) || other.syncFailure == _this.syncFailure)&&const DeepCollectionEquality().equals(other.removedGroupNotices, _this.removedGroupNotices));
}


@override
int get hashCode {
  final _this = this as GroupsState;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.groups),const DeepCollectionEquality().hash(_this.members),const DeepCollectionEquality().hash(_this.places),const DeepCollectionEquality().hash(_this.events),_this.cursor,_this.isSyncing,_this.hasSyncedOnce,_this.syncFailure,const DeepCollectionEquality().hash(_this.removedGroupNotices));
}

@override
String toString() {
  final _this = this as GroupsState;
  return 'GroupsState(groups: ${_this.groups}, members: ${_this.members}, places: ${_this.places}, events: ${_this.events}, cursor: ${_this.cursor}, isSyncing: ${_this.isSyncing}, hasSyncedOnce: ${_this.hasSyncedOnce}, syncFailure: ${_this.syncFailure}, removedGroupNotices: ${_this.removedGroupNotices})';
}


}

/// @nodoc
abstract mixin class $GroupsStateCopyWith<$Res>  {
  factory $GroupsStateCopyWith(GroupsState value, $Res Function(GroupsState) _then) = _$GroupsStateCopyWithImpl;
@useResult
$Res call({
 List<SharedGroup> groups, Map<String, List<GroupMember>> members, Map<String, List<GroupPlace>> places, Map<String, List<GroupEvent>> events, String? cursor, bool isSyncing, bool hasSyncedOnce, AppFailure? syncFailure, Map<String, String> removedGroupNotices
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
@pragma('vm:prefer-inline') @override $Res call({Object? groups = null,Object? members = null,Object? places = null,Object? events = null,Object? cursor = freezed,Object? isSyncing = null,Object? hasSyncedOnce = null,Object? syncFailure = freezed,Object? removedGroupNotices = null,}) {
  return _then(GroupsState(
groups: null == groups ? _self.groups : groups // ignore: cast_nullable_to_non_nullable
as List<SharedGroup>,members: null == members ? _self.members : members // ignore: cast_nullable_to_non_nullable
as Map<String, List<GroupMember>>,places: null == places ? _self.places : places // ignore: cast_nullable_to_non_nullable
as Map<String, List<GroupPlace>>,events: null == events ? _self.events : events // ignore: cast_nullable_to_non_nullable
as Map<String, List<GroupEvent>>,cursor: freezed == cursor ? _self.cursor : cursor // ignore: cast_nullable_to_non_nullable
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<SharedGroup> groups,  Map<String, List<GroupMember>> members,  Map<String, List<GroupPlace>> places,  Map<String, List<GroupEvent>> events,  String? cursor,  bool isSyncing,  bool hasSyncedOnce,  AppFailure? syncFailure,  Map<String, String> removedGroupNotices)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GroupsState() when $default != null:
return $default(_that.groups,_that.members,_that.places,_that.events,_that.cursor,_that.isSyncing,_that.hasSyncedOnce,_that.syncFailure,_that.removedGroupNotices);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<SharedGroup> groups,  Map<String, List<GroupMember>> members,  Map<String, List<GroupPlace>> places,  Map<String, List<GroupEvent>> events,  String? cursor,  bool isSyncing,  bool hasSyncedOnce,  AppFailure? syncFailure,  Map<String, String> removedGroupNotices)  $default,) {final _that = this;
switch (_that) {
case _GroupsState():
return $default(_that.groups,_that.members,_that.places,_that.events,_that.cursor,_that.isSyncing,_that.hasSyncedOnce,_that.syncFailure,_that.removedGroupNotices);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<SharedGroup> groups,  Map<String, List<GroupMember>> members,  Map<String, List<GroupPlace>> places,  Map<String, List<GroupEvent>> events,  String? cursor,  bool isSyncing,  bool hasSyncedOnce,  AppFailure? syncFailure,  Map<String, String> removedGroupNotices)?  $default,) {final _that = this;
switch (_that) {
case _GroupsState() when $default != null:
return $default(_that.groups,_that.members,_that.places,_that.events,_that.cursor,_that.isSyncing,_that.hasSyncedOnce,_that.syncFailure,_that.removedGroupNotices);case _:
  return null;

}
}

}

/// @nodoc


class _GroupsState implements GroupsState {
  const _GroupsState({this.groups = const <SharedGroup>[], this.members = const <String, List<GroupMember>>{}, this.places = const <String, List<GroupPlace>>{}, this.events = const <String, List<GroupEvent>>{}, this.cursor, this.isSyncing = false, this.hasSyncedOnce = false, this.syncFailure, this.removedGroupNotices = const <String, String>{}});
  

@override@JsonKey() final  List<SharedGroup> groups;
@override@JsonKey() final  Map<String, List<GroupMember>> members;
@override@JsonKey() final  Map<String, List<GroupPlace>> places;
@override@JsonKey() final  Map<String, List<GroupEvent>> events;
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
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GroupsState&&const DeepCollectionEquality().equals(other.groups, groups)&&const DeepCollectionEquality().equals(other.members, members)&&const DeepCollectionEquality().equals(other.places, places)&&const DeepCollectionEquality().equals(other.events, events)&&(identical(other.cursor, cursor) || other.cursor == cursor)&&(identical(other.isSyncing, isSyncing) || other.isSyncing == isSyncing)&&(identical(other.hasSyncedOnce, hasSyncedOnce) || other.hasSyncedOnce == hasSyncedOnce)&&(identical(other.syncFailure, syncFailure) || other.syncFailure == syncFailure)&&const DeepCollectionEquality().equals(other.removedGroupNotices, removedGroupNotices));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(groups),const DeepCollectionEquality().hash(members),const DeepCollectionEquality().hash(places),const DeepCollectionEquality().hash(events),cursor,isSyncing,hasSyncedOnce,syncFailure,const DeepCollectionEquality().hash(removedGroupNotices));
}

@override
String toString() {
    return 'GroupsState(groups: $groups, members: $members, places: $places, events: $events, cursor: $cursor, isSyncing: $isSyncing, hasSyncedOnce: $hasSyncedOnce, syncFailure: $syncFailure, removedGroupNotices: $removedGroupNotices)';
}


}

/// @nodoc
abstract mixin class _$GroupsStateCopyWith<$Res> implements $GroupsStateCopyWith<$Res> {
  factory _$GroupsStateCopyWith(_GroupsState value, $Res Function(_GroupsState) _then) = __$GroupsStateCopyWithImpl;
@override @useResult
$Res call({
 List<SharedGroup> groups, Map<String, List<GroupMember>> members, Map<String, List<GroupPlace>> places, Map<String, List<GroupEvent>> events, String? cursor, bool isSyncing, bool hasSyncedOnce, AppFailure? syncFailure, Map<String, String> removedGroupNotices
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
@override @pragma('vm:prefer-inline') $Res call({Object? groups = null,Object? members = null,Object? places = null,Object? events = null,Object? cursor = freezed,Object? isSyncing = null,Object? hasSyncedOnce = null,Object? syncFailure = freezed,Object? removedGroupNotices = null,}) {
  return _then(_GroupsState(
groups: null == groups ? _self.groups : groups // ignore: cast_nullable_to_non_nullable
as List<SharedGroup>,members: null == members ? _self.members : members // ignore: cast_nullable_to_non_nullable
as Map<String, List<GroupMember>>,places: null == places ? _self.places : places // ignore: cast_nullable_to_non_nullable
as Map<String, List<GroupPlace>>,events: null == events ? _self.events : events // ignore: cast_nullable_to_non_nullable
as Map<String, List<GroupEvent>>,cursor: freezed == cursor ? _self.cursor : cursor // ignore: cast_nullable_to_non_nullable
as String?,isSyncing: null == isSyncing ? _self.isSyncing : isSyncing // ignore: cast_nullable_to_non_nullable
as bool,hasSyncedOnce: null == hasSyncedOnce ? _self.hasSyncedOnce : hasSyncedOnce // ignore: cast_nullable_to_non_nullable
as bool,syncFailure: freezed == syncFailure ? _self.syncFailure : syncFailure // ignore: cast_nullable_to_non_nullable
as AppFailure?,removedGroupNotices: null == removedGroupNotices ? _self.removedGroupNotices : removedGroupNotices // ignore: cast_nullable_to_non_nullable
as Map<String, String>,
  ));
}


}

// dart format on
