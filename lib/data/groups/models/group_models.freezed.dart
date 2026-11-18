// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'group_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SharedGroup {

@JsonKey(defaultValue: '') String get id;@JsonKey(defaultValue: '') String get name;@JsonKey(readValue: readCamelOrSnake, defaultValue: '') String get joinCode;@JsonKey(fromJson: _roleFromJson, toJson: _roleToJson) GroupRole get role;/// The server sends no member count; null unless a caller sets it.
@JsonKey(readValue: readCamelOrSnake) int? get memberCount;@JsonKey(readValue: readCamelOrSnake, fromJson: _seqFromJson) int get changeSeq;
/// Create a copy of SharedGroup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SharedGroupCopyWith<SharedGroup> get copyWith => _$SharedGroupCopyWithImpl<SharedGroup>(this as SharedGroup, _$identity);

  /// Serializes this SharedGroup to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SharedGroup;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SharedGroup&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.joinCode, _this.joinCode) || other.joinCode == _this.joinCode)&&(identical(other.role, _this.role) || other.role == _this.role)&&(identical(other.memberCount, _this.memberCount) || other.memberCount == _this.memberCount)&&(identical(other.changeSeq, _this.changeSeq) || other.changeSeq == _this.changeSeq));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SharedGroup;
  return Object.hash(runtimeType,_this.id,_this.name,_this.joinCode,_this.role,_this.memberCount,_this.changeSeq);
}

@override
String toString() {
  final _this = this as SharedGroup;
  return 'SharedGroup(id: ${_this.id}, name: ${_this.name}, joinCode: ${_this.joinCode}, role: ${_this.role}, memberCount: ${_this.memberCount}, changeSeq: ${_this.changeSeq})';
}


}

/// @nodoc
abstract mixin class $SharedGroupCopyWith<$Res>  {
  factory $SharedGroupCopyWith(SharedGroup value, $Res Function(SharedGroup) _then) = _$SharedGroupCopyWithImpl;
@useResult
$Res call({
@JsonKey(defaultValue: '') String id,@JsonKey(defaultValue: '') String name,@JsonKey(readValue: readCamelOrSnake, defaultValue: '') String joinCode,@JsonKey(fromJson: _roleFromJson, toJson: _roleToJson) GroupRole role,@JsonKey(readValue: readCamelOrSnake) int? memberCount,@JsonKey(readValue: readCamelOrSnake, fromJson: _seqFromJson) int changeSeq
});




}
/// @nodoc
class _$SharedGroupCopyWithImpl<$Res>
    implements $SharedGroupCopyWith<$Res> {
  _$SharedGroupCopyWithImpl(this._self, this._then);

  final SharedGroup _self;
  final $Res Function(SharedGroup) _then;

/// Create a copy of SharedGroup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? joinCode = null,Object? role = null,Object? memberCount = freezed,Object? changeSeq = null,}) {
  return _then(SharedGroup(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,joinCode: null == joinCode ? _self.joinCode : joinCode // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as GroupRole,memberCount: freezed == memberCount ? _self.memberCount : memberCount // ignore: cast_nullable_to_non_nullable
as int?,changeSeq: null == changeSeq ? _self.changeSeq : changeSeq // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [SharedGroup].
extension SharedGroupPatterns on SharedGroup {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SharedGroup value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SharedGroup() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SharedGroup value)  $default,){
final _that = this;
switch (_that) {
case _SharedGroup():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SharedGroup value)?  $default,){
final _that = this;
switch (_that) {
case _SharedGroup() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(defaultValue: '')  String id, @JsonKey(defaultValue: '')  String name, @JsonKey(readValue: readCamelOrSnake, defaultValue: '')  String joinCode, @JsonKey(fromJson: _roleFromJson, toJson: _roleToJson)  GroupRole role, @JsonKey(readValue: readCamelOrSnake)  int? memberCount, @JsonKey(readValue: readCamelOrSnake, fromJson: _seqFromJson)  int changeSeq)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SharedGroup() when $default != null:
return $default(_that.id,_that.name,_that.joinCode,_that.role,_that.memberCount,_that.changeSeq);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(defaultValue: '')  String id, @JsonKey(defaultValue: '')  String name, @JsonKey(readValue: readCamelOrSnake, defaultValue: '')  String joinCode, @JsonKey(fromJson: _roleFromJson, toJson: _roleToJson)  GroupRole role, @JsonKey(readValue: readCamelOrSnake)  int? memberCount, @JsonKey(readValue: readCamelOrSnake, fromJson: _seqFromJson)  int changeSeq)  $default,) {final _that = this;
switch (_that) {
case _SharedGroup():
return $default(_that.id,_that.name,_that.joinCode,_that.role,_that.memberCount,_that.changeSeq);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(defaultValue: '')  String id, @JsonKey(defaultValue: '')  String name, @JsonKey(readValue: readCamelOrSnake, defaultValue: '')  String joinCode, @JsonKey(fromJson: _roleFromJson, toJson: _roleToJson)  GroupRole role, @JsonKey(readValue: readCamelOrSnake)  int? memberCount, @JsonKey(readValue: readCamelOrSnake, fromJson: _seqFromJson)  int changeSeq)?  $default,) {final _that = this;
switch (_that) {
case _SharedGroup() when $default != null:
return $default(_that.id,_that.name,_that.joinCode,_that.role,_that.memberCount,_that.changeSeq);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SharedGroup implements SharedGroup {
  const _SharedGroup({@JsonKey(defaultValue: '') required this.id, @JsonKey(defaultValue: '') required this.name, @JsonKey(readValue: readCamelOrSnake, defaultValue: '') required this.joinCode, @JsonKey(fromJson: _roleFromJson, toJson: _roleToJson) required this.role, @JsonKey(readValue: readCamelOrSnake) this.memberCount, @JsonKey(readValue: readCamelOrSnake, fromJson: _seqFromJson) required this.changeSeq});
  factory _SharedGroup.fromJson(Map<String, dynamic> json) => _$SharedGroupFromJson(json);

@override@JsonKey(defaultValue: '') final  String id;
@override@JsonKey(defaultValue: '') final  String name;
@override@JsonKey(readValue: readCamelOrSnake, defaultValue: '') final  String joinCode;
@override@JsonKey(fromJson: _roleFromJson, toJson: _roleToJson) final  GroupRole role;
/// The server sends no member count; null unless a caller sets it.
@override@JsonKey(readValue: readCamelOrSnake) final  int? memberCount;
@override@JsonKey(readValue: readCamelOrSnake, fromJson: _seqFromJson) final  int changeSeq;

/// Create a copy of SharedGroup
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SharedGroupCopyWith<_SharedGroup> get copyWith => __$SharedGroupCopyWithImpl<_SharedGroup>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SharedGroupToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SharedGroup&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.joinCode, joinCode) || other.joinCode == joinCode)&&(identical(other.role, role) || other.role == role)&&(identical(other.memberCount, memberCount) || other.memberCount == memberCount)&&(identical(other.changeSeq, changeSeq) || other.changeSeq == changeSeq));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,joinCode,role,memberCount,changeSeq);
}

@override
String toString() {
    return 'SharedGroup(id: $id, name: $name, joinCode: $joinCode, role: $role, memberCount: $memberCount, changeSeq: $changeSeq)';
}


}

/// @nodoc
abstract mixin class _$SharedGroupCopyWith<$Res> implements $SharedGroupCopyWith<$Res> {
  factory _$SharedGroupCopyWith(_SharedGroup value, $Res Function(_SharedGroup) _then) = __$SharedGroupCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(defaultValue: '') String id,@JsonKey(defaultValue: '') String name,@JsonKey(readValue: readCamelOrSnake, defaultValue: '') String joinCode,@JsonKey(fromJson: _roleFromJson, toJson: _roleToJson) GroupRole role,@JsonKey(readValue: readCamelOrSnake) int? memberCount,@JsonKey(readValue: readCamelOrSnake, fromJson: _seqFromJson) int changeSeq
});




}
/// @nodoc
class __$SharedGroupCopyWithImpl<$Res>
    implements _$SharedGroupCopyWith<$Res> {
  __$SharedGroupCopyWithImpl(this._self, this._then);

  final _SharedGroup _self;
  final $Res Function(_SharedGroup) _then;

/// Create a copy of SharedGroup
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? joinCode = null,Object? role = null,Object? memberCount = freezed,Object? changeSeq = null,}) {
  return _then(_SharedGroup(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,joinCode: null == joinCode ? _self.joinCode : joinCode // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as GroupRole,memberCount: freezed == memberCount ? _self.memberCount : memberCount // ignore: cast_nullable_to_non_nullable
as int?,changeSeq: null == changeSeq ? _self.changeSeq : changeSeq // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$GroupMember {

@JsonKey(readValue: _readMemberId, defaultValue: '') String get id;@JsonKey(readValue: _readDisplayName, defaultValue: '') String get displayName;@JsonKey(fromJson: _roleFromJson, toJson: _roleToJson) GroupRole get role;@JsonKey(readValue: _readIsMe, defaultValue: false) bool get isMe;@JsonKey(readValue: _readProvider) String? get provider;/// Verified account email (owner-only data).
@JsonKey(readValue: _readEmail) String? get email;@JsonKey(readValue: readCamelOrSnake, fromJson: _optionalInstant) DateTime? get joinedAt;
/// Create a copy of GroupMember
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GroupMemberCopyWith<GroupMember> get copyWith => _$GroupMemberCopyWithImpl<GroupMember>(this as GroupMember, _$identity);

  /// Serializes this GroupMember to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GroupMember;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GroupMember&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.displayName, _this.displayName) || other.displayName == _this.displayName)&&(identical(other.role, _this.role) || other.role == _this.role)&&(identical(other.isMe, _this.isMe) || other.isMe == _this.isMe)&&(identical(other.provider, _this.provider) || other.provider == _this.provider)&&(identical(other.email, _this.email) || other.email == _this.email)&&(identical(other.joinedAt, _this.joinedAt) || other.joinedAt == _this.joinedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GroupMember;
  return Object.hash(runtimeType,_this.id,_this.displayName,_this.role,_this.isMe,_this.provider,_this.email,_this.joinedAt);
}

@override
String toString() {
  final _this = this as GroupMember;
  return 'GroupMember(id: ${_this.id}, displayName: ${_this.displayName}, role: ${_this.role}, isMe: ${_this.isMe}, provider: ${_this.provider}, email: ${_this.email}, joinedAt: ${_this.joinedAt})';
}


}

/// @nodoc
abstract mixin class $GroupMemberCopyWith<$Res>  {
  factory $GroupMemberCopyWith(GroupMember value, $Res Function(GroupMember) _then) = _$GroupMemberCopyWithImpl;
@useResult
$Res call({
@JsonKey(readValue: _readMemberId, defaultValue: '') String id,@JsonKey(readValue: _readDisplayName, defaultValue: '') String displayName,@JsonKey(fromJson: _roleFromJson, toJson: _roleToJson) GroupRole role,@JsonKey(readValue: _readIsMe, defaultValue: false) bool isMe,@JsonKey(readValue: _readProvider) String? provider,@JsonKey(readValue: _readEmail) String? email,@JsonKey(readValue: readCamelOrSnake, fromJson: _optionalInstant) DateTime? joinedAt
});




}
/// @nodoc
class _$GroupMemberCopyWithImpl<$Res>
    implements $GroupMemberCopyWith<$Res> {
  _$GroupMemberCopyWithImpl(this._self, this._then);

  final GroupMember _self;
  final $Res Function(GroupMember) _then;

/// Create a copy of GroupMember
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? displayName = null,Object? role = null,Object? isMe = null,Object? provider = freezed,Object? email = freezed,Object? joinedAt = freezed,}) {
  return _then(GroupMember(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as GroupRole,isMe: null == isMe ? _self.isMe : isMe // ignore: cast_nullable_to_non_nullable
as bool,provider: freezed == provider ? _self.provider : provider // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,joinedAt: freezed == joinedAt ? _self.joinedAt : joinedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [GroupMember].
extension GroupMemberPatterns on GroupMember {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GroupMember value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GroupMember() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GroupMember value)  $default,){
final _that = this;
switch (_that) {
case _GroupMember():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GroupMember value)?  $default,){
final _that = this;
switch (_that) {
case _GroupMember() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(readValue: _readMemberId, defaultValue: '')  String id, @JsonKey(readValue: _readDisplayName, defaultValue: '')  String displayName, @JsonKey(fromJson: _roleFromJson, toJson: _roleToJson)  GroupRole role, @JsonKey(readValue: _readIsMe, defaultValue: false)  bool isMe, @JsonKey(readValue: _readProvider)  String? provider, @JsonKey(readValue: _readEmail)  String? email, @JsonKey(readValue: readCamelOrSnake, fromJson: _optionalInstant)  DateTime? joinedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GroupMember() when $default != null:
return $default(_that.id,_that.displayName,_that.role,_that.isMe,_that.provider,_that.email,_that.joinedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(readValue: _readMemberId, defaultValue: '')  String id, @JsonKey(readValue: _readDisplayName, defaultValue: '')  String displayName, @JsonKey(fromJson: _roleFromJson, toJson: _roleToJson)  GroupRole role, @JsonKey(readValue: _readIsMe, defaultValue: false)  bool isMe, @JsonKey(readValue: _readProvider)  String? provider, @JsonKey(readValue: _readEmail)  String? email, @JsonKey(readValue: readCamelOrSnake, fromJson: _optionalInstant)  DateTime? joinedAt)  $default,) {final _that = this;
switch (_that) {
case _GroupMember():
return $default(_that.id,_that.displayName,_that.role,_that.isMe,_that.provider,_that.email,_that.joinedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(readValue: _readMemberId, defaultValue: '')  String id, @JsonKey(readValue: _readDisplayName, defaultValue: '')  String displayName, @JsonKey(fromJson: _roleFromJson, toJson: _roleToJson)  GroupRole role, @JsonKey(readValue: _readIsMe, defaultValue: false)  bool isMe, @JsonKey(readValue: _readProvider)  String? provider, @JsonKey(readValue: _readEmail)  String? email, @JsonKey(readValue: readCamelOrSnake, fromJson: _optionalInstant)  DateTime? joinedAt)?  $default,) {final _that = this;
switch (_that) {
case _GroupMember() when $default != null:
return $default(_that.id,_that.displayName,_that.role,_that.isMe,_that.provider,_that.email,_that.joinedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GroupMember implements GroupMember {
  const _GroupMember({@JsonKey(readValue: _readMemberId, defaultValue: '') required this.id, @JsonKey(readValue: _readDisplayName, defaultValue: '') required this.displayName, @JsonKey(fromJson: _roleFromJson, toJson: _roleToJson) required this.role, @JsonKey(readValue: _readIsMe, defaultValue: false) required this.isMe, @JsonKey(readValue: _readProvider) this.provider, @JsonKey(readValue: _readEmail) this.email, @JsonKey(readValue: readCamelOrSnake, fromJson: _optionalInstant) this.joinedAt});
  factory _GroupMember.fromJson(Map<String, dynamic> json) => _$GroupMemberFromJson(json);

@override@JsonKey(readValue: _readMemberId, defaultValue: '') final  String id;
@override@JsonKey(readValue: _readDisplayName, defaultValue: '') final  String displayName;
@override@JsonKey(fromJson: _roleFromJson, toJson: _roleToJson) final  GroupRole role;
@override@JsonKey(readValue: _readIsMe, defaultValue: false) final  bool isMe;
@override@JsonKey(readValue: _readProvider) final  String? provider;
/// Verified account email (owner-only data).
@override@JsonKey(readValue: _readEmail) final  String? email;
@override@JsonKey(readValue: readCamelOrSnake, fromJson: _optionalInstant) final  DateTime? joinedAt;

/// Create a copy of GroupMember
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GroupMemberCopyWith<_GroupMember> get copyWith => __$GroupMemberCopyWithImpl<_GroupMember>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GroupMemberToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GroupMember&&(identical(other.id, id) || other.id == id)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.role, role) || other.role == role)&&(identical(other.isMe, isMe) || other.isMe == isMe)&&(identical(other.provider, provider) || other.provider == provider)&&(identical(other.email, email) || other.email == email)&&(identical(other.joinedAt, joinedAt) || other.joinedAt == joinedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,displayName,role,isMe,provider,email,joinedAt);
}

@override
String toString() {
    return 'GroupMember(id: $id, displayName: $displayName, role: $role, isMe: $isMe, provider: $provider, email: $email, joinedAt: $joinedAt)';
}


}

/// @nodoc
abstract mixin class _$GroupMemberCopyWith<$Res> implements $GroupMemberCopyWith<$Res> {
  factory _$GroupMemberCopyWith(_GroupMember value, $Res Function(_GroupMember) _then) = __$GroupMemberCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(readValue: _readMemberId, defaultValue: '') String id,@JsonKey(readValue: _readDisplayName, defaultValue: '') String displayName,@JsonKey(fromJson: _roleFromJson, toJson: _roleToJson) GroupRole role,@JsonKey(readValue: _readIsMe, defaultValue: false) bool isMe,@JsonKey(readValue: _readProvider) String? provider,@JsonKey(readValue: _readEmail) String? email,@JsonKey(readValue: readCamelOrSnake, fromJson: _optionalInstant) DateTime? joinedAt
});




}
/// @nodoc
class __$GroupMemberCopyWithImpl<$Res>
    implements _$GroupMemberCopyWith<$Res> {
  __$GroupMemberCopyWithImpl(this._self, this._then);

  final _GroupMember _self;
  final $Res Function(_GroupMember) _then;

/// Create a copy of GroupMember
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? displayName = null,Object? role = null,Object? isMe = null,Object? provider = freezed,Object? email = freezed,Object? joinedAt = freezed,}) {
  return _then(_GroupMember(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as GroupRole,isMe: null == isMe ? _self.isMe : isMe // ignore: cast_nullable_to_non_nullable
as bool,provider: freezed == provider ? _self.provider : provider // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,joinedAt: freezed == joinedAt ? _self.joinedAt : joinedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$GroupPlace {

@JsonKey(defaultValue: '') String get id;@JsonKey(readValue: readCamelOrSnake, defaultValue: '') String get groupId;@JsonKey(defaultValue: '') String get name;@JsonKey(defaultValue: '') String get address;/// Server-geocoded; null when geocoding was unavailable.
@JsonKey(fromJson: _doubleFromJson) double? get lat;@JsonKey(fromJson: _doubleFromJson) double? get lng;
/// Create a copy of GroupPlace
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GroupPlaceCopyWith<GroupPlace> get copyWith => _$GroupPlaceCopyWithImpl<GroupPlace>(this as GroupPlace, _$identity);

  /// Serializes this GroupPlace to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GroupPlace;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GroupPlace&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.groupId, _this.groupId) || other.groupId == _this.groupId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.address, _this.address) || other.address == _this.address)&&(identical(other.lat, _this.lat) || other.lat == _this.lat)&&(identical(other.lng, _this.lng) || other.lng == _this.lng));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GroupPlace;
  return Object.hash(runtimeType,_this.id,_this.groupId,_this.name,_this.address,_this.lat,_this.lng);
}

@override
String toString() {
  final _this = this as GroupPlace;
  return 'GroupPlace(id: ${_this.id}, groupId: ${_this.groupId}, name: ${_this.name}, address: ${_this.address}, lat: ${_this.lat}, lng: ${_this.lng})';
}


}

/// @nodoc
abstract mixin class $GroupPlaceCopyWith<$Res>  {
  factory $GroupPlaceCopyWith(GroupPlace value, $Res Function(GroupPlace) _then) = _$GroupPlaceCopyWithImpl;
@useResult
$Res call({
@JsonKey(defaultValue: '') String id,@JsonKey(readValue: readCamelOrSnake, defaultValue: '') String groupId,@JsonKey(defaultValue: '') String name,@JsonKey(defaultValue: '') String address,@JsonKey(fromJson: _doubleFromJson) double? lat,@JsonKey(fromJson: _doubleFromJson) double? lng
});




}
/// @nodoc
class _$GroupPlaceCopyWithImpl<$Res>
    implements $GroupPlaceCopyWith<$Res> {
  _$GroupPlaceCopyWithImpl(this._self, this._then);

  final GroupPlace _self;
  final $Res Function(GroupPlace) _then;

/// Create a copy of GroupPlace
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? groupId = null,Object? name = null,Object? address = null,Object? lat = freezed,Object? lng = freezed,}) {
  return _then(GroupPlace(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,groupId: null == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}

}


/// Adds pattern-matching-related methods to [GroupPlace].
extension GroupPlacePatterns on GroupPlace {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GroupPlace value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GroupPlace() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GroupPlace value)  $default,){
final _that = this;
switch (_that) {
case _GroupPlace():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GroupPlace value)?  $default,){
final _that = this;
switch (_that) {
case _GroupPlace() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(defaultValue: '')  String id, @JsonKey(readValue: readCamelOrSnake, defaultValue: '')  String groupId, @JsonKey(defaultValue: '')  String name, @JsonKey(defaultValue: '')  String address, @JsonKey(fromJson: _doubleFromJson)  double? lat, @JsonKey(fromJson: _doubleFromJson)  double? lng)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GroupPlace() when $default != null:
return $default(_that.id,_that.groupId,_that.name,_that.address,_that.lat,_that.lng);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(defaultValue: '')  String id, @JsonKey(readValue: readCamelOrSnake, defaultValue: '')  String groupId, @JsonKey(defaultValue: '')  String name, @JsonKey(defaultValue: '')  String address, @JsonKey(fromJson: _doubleFromJson)  double? lat, @JsonKey(fromJson: _doubleFromJson)  double? lng)  $default,) {final _that = this;
switch (_that) {
case _GroupPlace():
return $default(_that.id,_that.groupId,_that.name,_that.address,_that.lat,_that.lng);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(defaultValue: '')  String id, @JsonKey(readValue: readCamelOrSnake, defaultValue: '')  String groupId, @JsonKey(defaultValue: '')  String name, @JsonKey(defaultValue: '')  String address, @JsonKey(fromJson: _doubleFromJson)  double? lat, @JsonKey(fromJson: _doubleFromJson)  double? lng)?  $default,) {final _that = this;
switch (_that) {
case _GroupPlace() when $default != null:
return $default(_that.id,_that.groupId,_that.name,_that.address,_that.lat,_that.lng);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GroupPlace extends GroupPlace {
  const _GroupPlace({@JsonKey(defaultValue: '') required this.id, @JsonKey(readValue: readCamelOrSnake, defaultValue: '') required this.groupId, @JsonKey(defaultValue: '') required this.name, @JsonKey(defaultValue: '') required this.address, @JsonKey(fromJson: _doubleFromJson) this.lat, @JsonKey(fromJson: _doubleFromJson) this.lng}): super._();
  factory _GroupPlace.fromJson(Map<String, dynamic> json) => _$GroupPlaceFromJson(json);

@override@JsonKey(defaultValue: '') final  String id;
@override@JsonKey(readValue: readCamelOrSnake, defaultValue: '') final  String groupId;
@override@JsonKey(defaultValue: '') final  String name;
@override@JsonKey(defaultValue: '') final  String address;
/// Server-geocoded; null when geocoding was unavailable.
@override@JsonKey(fromJson: _doubleFromJson) final  double? lat;
@override@JsonKey(fromJson: _doubleFromJson) final  double? lng;

/// Create a copy of GroupPlace
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GroupPlaceCopyWith<_GroupPlace> get copyWith => __$GroupPlaceCopyWithImpl<_GroupPlace>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GroupPlaceToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GroupPlace&&(identical(other.id, id) || other.id == id)&&(identical(other.groupId, groupId) || other.groupId == groupId)&&(identical(other.name, name) || other.name == name)&&(identical(other.address, address) || other.address == address)&&(identical(other.lat, lat) || other.lat == lat)&&(identical(other.lng, lng) || other.lng == lng));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,groupId,name,address,lat,lng);
}

@override
String toString() {
    return 'GroupPlace(id: $id, groupId: $groupId, name: $name, address: $address, lat: $lat, lng: $lng)';
}


}

/// @nodoc
abstract mixin class _$GroupPlaceCopyWith<$Res> implements $GroupPlaceCopyWith<$Res> {
  factory _$GroupPlaceCopyWith(_GroupPlace value, $Res Function(_GroupPlace) _then) = __$GroupPlaceCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(defaultValue: '') String id,@JsonKey(readValue: readCamelOrSnake, defaultValue: '') String groupId,@JsonKey(defaultValue: '') String name,@JsonKey(defaultValue: '') String address,@JsonKey(fromJson: _doubleFromJson) double? lat,@JsonKey(fromJson: _doubleFromJson) double? lng
});




}
/// @nodoc
class __$GroupPlaceCopyWithImpl<$Res>
    implements _$GroupPlaceCopyWith<$Res> {
  __$GroupPlaceCopyWithImpl(this._self, this._then);

  final _GroupPlace _self;
  final $Res Function(_GroupPlace) _then;

/// Create a copy of GroupPlace
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? groupId = null,Object? name = null,Object? address = null,Object? lat = freezed,Object? lng = freezed,}) {
  return _then(_GroupPlace(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,groupId: null == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}


}


/// @nodoc
mixin _$GroupEvent {

@JsonKey(defaultValue: '') String get id;@JsonKey(readValue: readCamelOrSnake, defaultValue: '') String get groupId;@JsonKey(defaultValue: '') String get title;@JsonKey(defaultValue: '') String get address;@JsonKey(readValue: readCamelOrSnake, fromJson: parseUtcInstant, toJson: formatUtcInstant) DateTime get startsAt;@JsonKey(readValue: readCamelOrSnake, fromJson: parseUtcInstant, toJson: formatUtcInstant) DateTime get endsAt;/// Server-geocoded; null when geocoding was unavailable.
@JsonKey(fromJson: _doubleFromJson) double? get lat;@JsonKey(fromJson: _doubleFromJson) double? get lng;
/// Create a copy of GroupEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GroupEventCopyWith<GroupEvent> get copyWith => _$GroupEventCopyWithImpl<GroupEvent>(this as GroupEvent, _$identity);

  /// Serializes this GroupEvent to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GroupEvent;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GroupEvent&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.groupId, _this.groupId) || other.groupId == _this.groupId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.address, _this.address) || other.address == _this.address)&&(identical(other.startsAt, _this.startsAt) || other.startsAt == _this.startsAt)&&(identical(other.endsAt, _this.endsAt) || other.endsAt == _this.endsAt)&&(identical(other.lat, _this.lat) || other.lat == _this.lat)&&(identical(other.lng, _this.lng) || other.lng == _this.lng));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GroupEvent;
  return Object.hash(runtimeType,_this.id,_this.groupId,_this.title,_this.address,_this.startsAt,_this.endsAt,_this.lat,_this.lng);
}

@override
String toString() {
  final _this = this as GroupEvent;
  return 'GroupEvent(id: ${_this.id}, groupId: ${_this.groupId}, title: ${_this.title}, address: ${_this.address}, startsAt: ${_this.startsAt}, endsAt: ${_this.endsAt}, lat: ${_this.lat}, lng: ${_this.lng})';
}


}

/// @nodoc
abstract mixin class $GroupEventCopyWith<$Res>  {
  factory $GroupEventCopyWith(GroupEvent value, $Res Function(GroupEvent) _then) = _$GroupEventCopyWithImpl;
@useResult
$Res call({
@JsonKey(defaultValue: '') String id,@JsonKey(readValue: readCamelOrSnake, defaultValue: '') String groupId,@JsonKey(defaultValue: '') String title,@JsonKey(defaultValue: '') String address,@JsonKey(readValue: readCamelOrSnake, fromJson: parseUtcInstant, toJson: formatUtcInstant) DateTime startsAt,@JsonKey(readValue: readCamelOrSnake, fromJson: parseUtcInstant, toJson: formatUtcInstant) DateTime endsAt,@JsonKey(fromJson: _doubleFromJson) double? lat,@JsonKey(fromJson: _doubleFromJson) double? lng
});




}
/// @nodoc
class _$GroupEventCopyWithImpl<$Res>
    implements $GroupEventCopyWith<$Res> {
  _$GroupEventCopyWithImpl(this._self, this._then);

  final GroupEvent _self;
  final $Res Function(GroupEvent) _then;

/// Create a copy of GroupEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? groupId = null,Object? title = null,Object? address = null,Object? startsAt = null,Object? endsAt = null,Object? lat = freezed,Object? lng = freezed,}) {
  return _then(GroupEvent(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,groupId: null == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,startsAt: null == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}

}


/// Adds pattern-matching-related methods to [GroupEvent].
extension GroupEventPatterns on GroupEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GroupEvent value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GroupEvent() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GroupEvent value)  $default,){
final _that = this;
switch (_that) {
case _GroupEvent():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GroupEvent value)?  $default,){
final _that = this;
switch (_that) {
case _GroupEvent() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(defaultValue: '')  String id, @JsonKey(readValue: readCamelOrSnake, defaultValue: '')  String groupId, @JsonKey(defaultValue: '')  String title, @JsonKey(defaultValue: '')  String address, @JsonKey(readValue: readCamelOrSnake, fromJson: parseUtcInstant, toJson: formatUtcInstant)  DateTime startsAt, @JsonKey(readValue: readCamelOrSnake, fromJson: parseUtcInstant, toJson: formatUtcInstant)  DateTime endsAt, @JsonKey(fromJson: _doubleFromJson)  double? lat, @JsonKey(fromJson: _doubleFromJson)  double? lng)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GroupEvent() when $default != null:
return $default(_that.id,_that.groupId,_that.title,_that.address,_that.startsAt,_that.endsAt,_that.lat,_that.lng);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(defaultValue: '')  String id, @JsonKey(readValue: readCamelOrSnake, defaultValue: '')  String groupId, @JsonKey(defaultValue: '')  String title, @JsonKey(defaultValue: '')  String address, @JsonKey(readValue: readCamelOrSnake, fromJson: parseUtcInstant, toJson: formatUtcInstant)  DateTime startsAt, @JsonKey(readValue: readCamelOrSnake, fromJson: parseUtcInstant, toJson: formatUtcInstant)  DateTime endsAt, @JsonKey(fromJson: _doubleFromJson)  double? lat, @JsonKey(fromJson: _doubleFromJson)  double? lng)  $default,) {final _that = this;
switch (_that) {
case _GroupEvent():
return $default(_that.id,_that.groupId,_that.title,_that.address,_that.startsAt,_that.endsAt,_that.lat,_that.lng);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(defaultValue: '')  String id, @JsonKey(readValue: readCamelOrSnake, defaultValue: '')  String groupId, @JsonKey(defaultValue: '')  String title, @JsonKey(defaultValue: '')  String address, @JsonKey(readValue: readCamelOrSnake, fromJson: parseUtcInstant, toJson: formatUtcInstant)  DateTime startsAt, @JsonKey(readValue: readCamelOrSnake, fromJson: parseUtcInstant, toJson: formatUtcInstant)  DateTime endsAt, @JsonKey(fromJson: _doubleFromJson)  double? lat, @JsonKey(fromJson: _doubleFromJson)  double? lng)?  $default,) {final _that = this;
switch (_that) {
case _GroupEvent() when $default != null:
return $default(_that.id,_that.groupId,_that.title,_that.address,_that.startsAt,_that.endsAt,_that.lat,_that.lng);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GroupEvent extends GroupEvent {
  const _GroupEvent({@JsonKey(defaultValue: '') required this.id, @JsonKey(readValue: readCamelOrSnake, defaultValue: '') required this.groupId, @JsonKey(defaultValue: '') required this.title, @JsonKey(defaultValue: '') required this.address, @JsonKey(readValue: readCamelOrSnake, fromJson: parseUtcInstant, toJson: formatUtcInstant) required this.startsAt, @JsonKey(readValue: readCamelOrSnake, fromJson: parseUtcInstant, toJson: formatUtcInstant) required this.endsAt, @JsonKey(fromJson: _doubleFromJson) this.lat, @JsonKey(fromJson: _doubleFromJson) this.lng}): super._();
  factory _GroupEvent.fromJson(Map<String, dynamic> json) => _$GroupEventFromJson(json);

@override@JsonKey(defaultValue: '') final  String id;
@override@JsonKey(readValue: readCamelOrSnake, defaultValue: '') final  String groupId;
@override@JsonKey(defaultValue: '') final  String title;
@override@JsonKey(defaultValue: '') final  String address;
@override@JsonKey(readValue: readCamelOrSnake, fromJson: parseUtcInstant, toJson: formatUtcInstant) final  DateTime startsAt;
@override@JsonKey(readValue: readCamelOrSnake, fromJson: parseUtcInstant, toJson: formatUtcInstant) final  DateTime endsAt;
/// Server-geocoded; null when geocoding was unavailable.
@override@JsonKey(fromJson: _doubleFromJson) final  double? lat;
@override@JsonKey(fromJson: _doubleFromJson) final  double? lng;

/// Create a copy of GroupEvent
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GroupEventCopyWith<_GroupEvent> get copyWith => __$GroupEventCopyWithImpl<_GroupEvent>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GroupEventToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GroupEvent&&(identical(other.id, id) || other.id == id)&&(identical(other.groupId, groupId) || other.groupId == groupId)&&(identical(other.title, title) || other.title == title)&&(identical(other.address, address) || other.address == address)&&(identical(other.startsAt, startsAt) || other.startsAt == startsAt)&&(identical(other.endsAt, endsAt) || other.endsAt == endsAt)&&(identical(other.lat, lat) || other.lat == lat)&&(identical(other.lng, lng) || other.lng == lng));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,groupId,title,address,startsAt,endsAt,lat,lng);
}

@override
String toString() {
    return 'GroupEvent(id: $id, groupId: $groupId, title: $title, address: $address, startsAt: $startsAt, endsAt: $endsAt, lat: $lat, lng: $lng)';
}


}

/// @nodoc
abstract mixin class _$GroupEventCopyWith<$Res> implements $GroupEventCopyWith<$Res> {
  factory _$GroupEventCopyWith(_GroupEvent value, $Res Function(_GroupEvent) _then) = __$GroupEventCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(defaultValue: '') String id,@JsonKey(readValue: readCamelOrSnake, defaultValue: '') String groupId,@JsonKey(defaultValue: '') String title,@JsonKey(defaultValue: '') String address,@JsonKey(readValue: readCamelOrSnake, fromJson: parseUtcInstant, toJson: formatUtcInstant) DateTime startsAt,@JsonKey(readValue: readCamelOrSnake, fromJson: parseUtcInstant, toJson: formatUtcInstant) DateTime endsAt,@JsonKey(fromJson: _doubleFromJson) double? lat,@JsonKey(fromJson: _doubleFromJson) double? lng
});




}
/// @nodoc
class __$GroupEventCopyWithImpl<$Res>
    implements _$GroupEventCopyWith<$Res> {
  __$GroupEventCopyWithImpl(this._self, this._then);

  final _GroupEvent _self;
  final $Res Function(_GroupEvent) _then;

/// Create a copy of GroupEvent
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? groupId = null,Object? title = null,Object? address = null,Object? startsAt = null,Object? endsAt = null,Object? lat = freezed,Object? lng = freezed,}) {
  return _then(_GroupEvent(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,groupId: null == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,startsAt: null == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}


}


/// @nodoc
mixin _$GroupDaySheet {

@JsonKey(readValue: readCamelOrSnake, defaultValue: '') String get groupId;@JsonKey(defaultValue: '') String get date;@JsonKey(readValue: readCamelOrSnake, fromJson: _stringList) List<String> get eventIds;
/// Create a copy of GroupDaySheet
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GroupDaySheetCopyWith<GroupDaySheet> get copyWith => _$GroupDaySheetCopyWithImpl<GroupDaySheet>(this as GroupDaySheet, _$identity);

  /// Serializes this GroupDaySheet to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GroupDaySheet;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GroupDaySheet&&(identical(other.groupId, _this.groupId) || other.groupId == _this.groupId)&&(identical(other.date, _this.date) || other.date == _this.date)&&const DeepCollectionEquality().equals(other.eventIds, _this.eventIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GroupDaySheet;
  return Object.hash(runtimeType,_this.groupId,_this.date,const DeepCollectionEquality().hash(_this.eventIds));
}

@override
String toString() {
  final _this = this as GroupDaySheet;
  return 'GroupDaySheet(groupId: ${_this.groupId}, date: ${_this.date}, eventIds: ${_this.eventIds})';
}


}

/// @nodoc
abstract mixin class $GroupDaySheetCopyWith<$Res>  {
  factory $GroupDaySheetCopyWith(GroupDaySheet value, $Res Function(GroupDaySheet) _then) = _$GroupDaySheetCopyWithImpl;
@useResult
$Res call({
@JsonKey(readValue: readCamelOrSnake, defaultValue: '') String groupId,@JsonKey(defaultValue: '') String date,@JsonKey(readValue: readCamelOrSnake, fromJson: _stringList) List<String> eventIds
});




}
/// @nodoc
class _$GroupDaySheetCopyWithImpl<$Res>
    implements $GroupDaySheetCopyWith<$Res> {
  _$GroupDaySheetCopyWithImpl(this._self, this._then);

  final GroupDaySheet _self;
  final $Res Function(GroupDaySheet) _then;

/// Create a copy of GroupDaySheet
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? groupId = null,Object? date = null,Object? eventIds = null,}) {
  return _then(GroupDaySheet(
groupId: null == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as String,eventIds: null == eventIds ? _self.eventIds : eventIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [GroupDaySheet].
extension GroupDaySheetPatterns on GroupDaySheet {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GroupDaySheet value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GroupDaySheet() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GroupDaySheet value)  $default,){
final _that = this;
switch (_that) {
case _GroupDaySheet():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GroupDaySheet value)?  $default,){
final _that = this;
switch (_that) {
case _GroupDaySheet() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(readValue: readCamelOrSnake, defaultValue: '')  String groupId, @JsonKey(defaultValue: '')  String date, @JsonKey(readValue: readCamelOrSnake, fromJson: _stringList)  List<String> eventIds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GroupDaySheet() when $default != null:
return $default(_that.groupId,_that.date,_that.eventIds);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(readValue: readCamelOrSnake, defaultValue: '')  String groupId, @JsonKey(defaultValue: '')  String date, @JsonKey(readValue: readCamelOrSnake, fromJson: _stringList)  List<String> eventIds)  $default,) {final _that = this;
switch (_that) {
case _GroupDaySheet():
return $default(_that.groupId,_that.date,_that.eventIds);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(readValue: readCamelOrSnake, defaultValue: '')  String groupId, @JsonKey(defaultValue: '')  String date, @JsonKey(readValue: readCamelOrSnake, fromJson: _stringList)  List<String> eventIds)?  $default,) {final _that = this;
switch (_that) {
case _GroupDaySheet() when $default != null:
return $default(_that.groupId,_that.date,_that.eventIds);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GroupDaySheet implements GroupDaySheet {
  const _GroupDaySheet({@JsonKey(readValue: readCamelOrSnake, defaultValue: '') required this.groupId, @JsonKey(defaultValue: '') required this.date, @JsonKey(readValue: readCamelOrSnake, fromJson: _stringList) required this.eventIds});
  factory _GroupDaySheet.fromJson(Map<String, dynamic> json) => _$GroupDaySheetFromJson(json);

@override@JsonKey(readValue: readCamelOrSnake, defaultValue: '') final  String groupId;
@override@JsonKey(defaultValue: '') final  String date;
@override@JsonKey(readValue: readCamelOrSnake, fromJson: _stringList) final  List<String> eventIds;

/// Create a copy of GroupDaySheet
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GroupDaySheetCopyWith<_GroupDaySheet> get copyWith => __$GroupDaySheetCopyWithImpl<_GroupDaySheet>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GroupDaySheetToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GroupDaySheet&&(identical(other.groupId, groupId) || other.groupId == groupId)&&(identical(other.date, date) || other.date == date)&&const DeepCollectionEquality().equals(other.eventIds, eventIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,groupId,date,const DeepCollectionEquality().hash(eventIds));
}

@override
String toString() {
    return 'GroupDaySheet(groupId: $groupId, date: $date, eventIds: $eventIds)';
}


}

/// @nodoc
abstract mixin class _$GroupDaySheetCopyWith<$Res> implements $GroupDaySheetCopyWith<$Res> {
  factory _$GroupDaySheetCopyWith(_GroupDaySheet value, $Res Function(_GroupDaySheet) _then) = __$GroupDaySheetCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(readValue: readCamelOrSnake, defaultValue: '') String groupId,@JsonKey(defaultValue: '') String date,@JsonKey(readValue: readCamelOrSnake, fromJson: _stringList) List<String> eventIds
});




}
/// @nodoc
class __$GroupDaySheetCopyWithImpl<$Res>
    implements _$GroupDaySheetCopyWith<$Res> {
  __$GroupDaySheetCopyWithImpl(this._self, this._then);

  final _GroupDaySheet _self;
  final $Res Function(_GroupDaySheet) _then;

/// Create a copy of GroupDaySheet
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? groupId = null,Object? date = null,Object? eventIds = null,}) {
  return _then(_GroupDaySheet(
groupId: null == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as String,eventIds: null == eventIds ? _self.eventIds : eventIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}


/// @nodoc
mixin _$SyncResponse {

 String? get cursor;@JsonKey(fromJson: _groupRows) List<SharedGroup> get groups;@JsonKey(fromJson: _placeRows) List<GroupPlace> get places;@JsonKey(fromJson: _eventRows) List<GroupEvent> get events;@JsonKey(readValue: readCamelOrSnake, fromJson: _daySheetRows) List<GroupDaySheet> get daySheets;@JsonKey(readValue: _readDeletedGroups, fromJson: _stringList) List<String> get deletedGroupIds;@JsonKey(readValue: _readDeletedPlaces, fromJson: _stringList) List<String> get deletedPlaceIds;@JsonKey(readValue: _readDeletedEvents, fromJson: _stringList) List<String> get deletedEventIds;@JsonKey(readValue: _readRevoked, fromJson: _stringList) List<String> get revokedGroupIds;@JsonKey(readValue: readCamelOrSnake) bool get hasMore;
/// Create a copy of SyncResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SyncResponseCopyWith<SyncResponse> get copyWith => _$SyncResponseCopyWithImpl<SyncResponse>(this as SyncResponse, _$identity);

  /// Serializes this SyncResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SyncResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncResponse&&(identical(other.cursor, _this.cursor) || other.cursor == _this.cursor)&&const DeepCollectionEquality().equals(other.groups, _this.groups)&&const DeepCollectionEquality().equals(other.places, _this.places)&&const DeepCollectionEquality().equals(other.events, _this.events)&&const DeepCollectionEquality().equals(other.daySheets, _this.daySheets)&&const DeepCollectionEquality().equals(other.deletedGroupIds, _this.deletedGroupIds)&&const DeepCollectionEquality().equals(other.deletedPlaceIds, _this.deletedPlaceIds)&&const DeepCollectionEquality().equals(other.deletedEventIds, _this.deletedEventIds)&&const DeepCollectionEquality().equals(other.revokedGroupIds, _this.revokedGroupIds)&&(identical(other.hasMore, _this.hasMore) || other.hasMore == _this.hasMore));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SyncResponse;
  return Object.hash(runtimeType,_this.cursor,const DeepCollectionEquality().hash(_this.groups),const DeepCollectionEquality().hash(_this.places),const DeepCollectionEquality().hash(_this.events),const DeepCollectionEquality().hash(_this.daySheets),const DeepCollectionEquality().hash(_this.deletedGroupIds),const DeepCollectionEquality().hash(_this.deletedPlaceIds),const DeepCollectionEquality().hash(_this.deletedEventIds),const DeepCollectionEquality().hash(_this.revokedGroupIds),_this.hasMore);
}

@override
String toString() {
  final _this = this as SyncResponse;
  return 'SyncResponse(cursor: ${_this.cursor}, groups: ${_this.groups}, places: ${_this.places}, events: ${_this.events}, daySheets: ${_this.daySheets}, deletedGroupIds: ${_this.deletedGroupIds}, deletedPlaceIds: ${_this.deletedPlaceIds}, deletedEventIds: ${_this.deletedEventIds}, revokedGroupIds: ${_this.revokedGroupIds}, hasMore: ${_this.hasMore})';
}


}

/// @nodoc
abstract mixin class $SyncResponseCopyWith<$Res>  {
  factory $SyncResponseCopyWith(SyncResponse value, $Res Function(SyncResponse) _then) = _$SyncResponseCopyWithImpl;
@useResult
$Res call({
 String? cursor,@JsonKey(fromJson: _groupRows) List<SharedGroup> groups,@JsonKey(fromJson: _placeRows) List<GroupPlace> places,@JsonKey(fromJson: _eventRows) List<GroupEvent> events,@JsonKey(readValue: readCamelOrSnake, fromJson: _daySheetRows) List<GroupDaySheet> daySheets,@JsonKey(readValue: _readDeletedGroups, fromJson: _stringList) List<String> deletedGroupIds,@JsonKey(readValue: _readDeletedPlaces, fromJson: _stringList) List<String> deletedPlaceIds,@JsonKey(readValue: _readDeletedEvents, fromJson: _stringList) List<String> deletedEventIds,@JsonKey(readValue: _readRevoked, fromJson: _stringList) List<String> revokedGroupIds,@JsonKey(readValue: readCamelOrSnake) bool hasMore
});




}
/// @nodoc
class _$SyncResponseCopyWithImpl<$Res>
    implements $SyncResponseCopyWith<$Res> {
  _$SyncResponseCopyWithImpl(this._self, this._then);

  final SyncResponse _self;
  final $Res Function(SyncResponse) _then;

/// Create a copy of SyncResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? cursor = freezed,Object? groups = null,Object? places = null,Object? events = null,Object? daySheets = null,Object? deletedGroupIds = null,Object? deletedPlaceIds = null,Object? deletedEventIds = null,Object? revokedGroupIds = null,Object? hasMore = null,}) {
  return _then(SyncResponse(
cursor: freezed == cursor ? _self.cursor : cursor // ignore: cast_nullable_to_non_nullable
as String?,groups: null == groups ? _self.groups : groups // ignore: cast_nullable_to_non_nullable
as List<SharedGroup>,places: null == places ? _self.places : places // ignore: cast_nullable_to_non_nullable
as List<GroupPlace>,events: null == events ? _self.events : events // ignore: cast_nullable_to_non_nullable
as List<GroupEvent>,daySheets: null == daySheets ? _self.daySheets : daySheets // ignore: cast_nullable_to_non_nullable
as List<GroupDaySheet>,deletedGroupIds: null == deletedGroupIds ? _self.deletedGroupIds : deletedGroupIds // ignore: cast_nullable_to_non_nullable
as List<String>,deletedPlaceIds: null == deletedPlaceIds ? _self.deletedPlaceIds : deletedPlaceIds // ignore: cast_nullable_to_non_nullable
as List<String>,deletedEventIds: null == deletedEventIds ? _self.deletedEventIds : deletedEventIds // ignore: cast_nullable_to_non_nullable
as List<String>,revokedGroupIds: null == revokedGroupIds ? _self.revokedGroupIds : revokedGroupIds // ignore: cast_nullable_to_non_nullable
as List<String>,hasMore: null == hasMore ? _self.hasMore : hasMore // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [SyncResponse].
extension SyncResponsePatterns on SyncResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SyncResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SyncResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SyncResponse value)  $default,){
final _that = this;
switch (_that) {
case _SyncResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SyncResponse value)?  $default,){
final _that = this;
switch (_that) {
case _SyncResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? cursor, @JsonKey(fromJson: _groupRows)  List<SharedGroup> groups, @JsonKey(fromJson: _placeRows)  List<GroupPlace> places, @JsonKey(fromJson: _eventRows)  List<GroupEvent> events, @JsonKey(readValue: readCamelOrSnake, fromJson: _daySheetRows)  List<GroupDaySheet> daySheets, @JsonKey(readValue: _readDeletedGroups, fromJson: _stringList)  List<String> deletedGroupIds, @JsonKey(readValue: _readDeletedPlaces, fromJson: _stringList)  List<String> deletedPlaceIds, @JsonKey(readValue: _readDeletedEvents, fromJson: _stringList)  List<String> deletedEventIds, @JsonKey(readValue: _readRevoked, fromJson: _stringList)  List<String> revokedGroupIds, @JsonKey(readValue: readCamelOrSnake)  bool hasMore)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SyncResponse() when $default != null:
return $default(_that.cursor,_that.groups,_that.places,_that.events,_that.daySheets,_that.deletedGroupIds,_that.deletedPlaceIds,_that.deletedEventIds,_that.revokedGroupIds,_that.hasMore);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? cursor, @JsonKey(fromJson: _groupRows)  List<SharedGroup> groups, @JsonKey(fromJson: _placeRows)  List<GroupPlace> places, @JsonKey(fromJson: _eventRows)  List<GroupEvent> events, @JsonKey(readValue: readCamelOrSnake, fromJson: _daySheetRows)  List<GroupDaySheet> daySheets, @JsonKey(readValue: _readDeletedGroups, fromJson: _stringList)  List<String> deletedGroupIds, @JsonKey(readValue: _readDeletedPlaces, fromJson: _stringList)  List<String> deletedPlaceIds, @JsonKey(readValue: _readDeletedEvents, fromJson: _stringList)  List<String> deletedEventIds, @JsonKey(readValue: _readRevoked, fromJson: _stringList)  List<String> revokedGroupIds, @JsonKey(readValue: readCamelOrSnake)  bool hasMore)  $default,) {final _that = this;
switch (_that) {
case _SyncResponse():
return $default(_that.cursor,_that.groups,_that.places,_that.events,_that.daySheets,_that.deletedGroupIds,_that.deletedPlaceIds,_that.deletedEventIds,_that.revokedGroupIds,_that.hasMore);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? cursor, @JsonKey(fromJson: _groupRows)  List<SharedGroup> groups, @JsonKey(fromJson: _placeRows)  List<GroupPlace> places, @JsonKey(fromJson: _eventRows)  List<GroupEvent> events, @JsonKey(readValue: readCamelOrSnake, fromJson: _daySheetRows)  List<GroupDaySheet> daySheets, @JsonKey(readValue: _readDeletedGroups, fromJson: _stringList)  List<String> deletedGroupIds, @JsonKey(readValue: _readDeletedPlaces, fromJson: _stringList)  List<String> deletedPlaceIds, @JsonKey(readValue: _readDeletedEvents, fromJson: _stringList)  List<String> deletedEventIds, @JsonKey(readValue: _readRevoked, fromJson: _stringList)  List<String> revokedGroupIds, @JsonKey(readValue: readCamelOrSnake)  bool hasMore)?  $default,) {final _that = this;
switch (_that) {
case _SyncResponse() when $default != null:
return $default(_that.cursor,_that.groups,_that.places,_that.events,_that.daySheets,_that.deletedGroupIds,_that.deletedPlaceIds,_that.deletedEventIds,_that.revokedGroupIds,_that.hasMore);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(explicitToJson: true)
class _SyncResponse implements SyncResponse {
  const _SyncResponse({this.cursor, @JsonKey(fromJson: _groupRows) this.groups = const <SharedGroup>[], @JsonKey(fromJson: _placeRows) this.places = const <GroupPlace>[], @JsonKey(fromJson: _eventRows) this.events = const <GroupEvent>[], @JsonKey(readValue: readCamelOrSnake, fromJson: _daySheetRows) this.daySheets = const <GroupDaySheet>[], @JsonKey(readValue: _readDeletedGroups, fromJson: _stringList) this.deletedGroupIds = const <String>[], @JsonKey(readValue: _readDeletedPlaces, fromJson: _stringList) this.deletedPlaceIds = const <String>[], @JsonKey(readValue: _readDeletedEvents, fromJson: _stringList) this.deletedEventIds = const <String>[], @JsonKey(readValue: _readRevoked, fromJson: _stringList) this.revokedGroupIds = const <String>[], @JsonKey(readValue: readCamelOrSnake) this.hasMore = false});
  factory _SyncResponse.fromJson(Map<String, dynamic> json) => _$SyncResponseFromJson(json);

@override final  String? cursor;
@override@JsonKey(fromJson: _groupRows) final  List<SharedGroup> groups;
@override@JsonKey(fromJson: _placeRows) final  List<GroupPlace> places;
@override@JsonKey(fromJson: _eventRows) final  List<GroupEvent> events;
@override@JsonKey(readValue: readCamelOrSnake, fromJson: _daySheetRows) final  List<GroupDaySheet> daySheets;
@override@JsonKey(readValue: _readDeletedGroups, fromJson: _stringList) final  List<String> deletedGroupIds;
@override@JsonKey(readValue: _readDeletedPlaces, fromJson: _stringList) final  List<String> deletedPlaceIds;
@override@JsonKey(readValue: _readDeletedEvents, fromJson: _stringList) final  List<String> deletedEventIds;
@override@JsonKey(readValue: _readRevoked, fromJson: _stringList) final  List<String> revokedGroupIds;
@override@JsonKey(readValue: readCamelOrSnake) final  bool hasMore;

/// Create a copy of SyncResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SyncResponseCopyWith<_SyncResponse> get copyWith => __$SyncResponseCopyWithImpl<_SyncResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SyncResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SyncResponse&&(identical(other.cursor, cursor) || other.cursor == cursor)&&const DeepCollectionEquality().equals(other.groups, groups)&&const DeepCollectionEquality().equals(other.places, places)&&const DeepCollectionEquality().equals(other.events, events)&&const DeepCollectionEquality().equals(other.daySheets, daySheets)&&const DeepCollectionEquality().equals(other.deletedGroupIds, deletedGroupIds)&&const DeepCollectionEquality().equals(other.deletedPlaceIds, deletedPlaceIds)&&const DeepCollectionEquality().equals(other.deletedEventIds, deletedEventIds)&&const DeepCollectionEquality().equals(other.revokedGroupIds, revokedGroupIds)&&(identical(other.hasMore, hasMore) || other.hasMore == hasMore));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,cursor,const DeepCollectionEquality().hash(groups),const DeepCollectionEquality().hash(places),const DeepCollectionEquality().hash(events),const DeepCollectionEquality().hash(daySheets),const DeepCollectionEquality().hash(deletedGroupIds),const DeepCollectionEquality().hash(deletedPlaceIds),const DeepCollectionEquality().hash(deletedEventIds),const DeepCollectionEquality().hash(revokedGroupIds),hasMore);
}

@override
String toString() {
    return 'SyncResponse(cursor: $cursor, groups: $groups, places: $places, events: $events, daySheets: $daySheets, deletedGroupIds: $deletedGroupIds, deletedPlaceIds: $deletedPlaceIds, deletedEventIds: $deletedEventIds, revokedGroupIds: $revokedGroupIds, hasMore: $hasMore)';
}


}

/// @nodoc
abstract mixin class _$SyncResponseCopyWith<$Res> implements $SyncResponseCopyWith<$Res> {
  factory _$SyncResponseCopyWith(_SyncResponse value, $Res Function(_SyncResponse) _then) = __$SyncResponseCopyWithImpl;
@override @useResult
$Res call({
 String? cursor,@JsonKey(fromJson: _groupRows) List<SharedGroup> groups,@JsonKey(fromJson: _placeRows) List<GroupPlace> places,@JsonKey(fromJson: _eventRows) List<GroupEvent> events,@JsonKey(readValue: readCamelOrSnake, fromJson: _daySheetRows) List<GroupDaySheet> daySheets,@JsonKey(readValue: _readDeletedGroups, fromJson: _stringList) List<String> deletedGroupIds,@JsonKey(readValue: _readDeletedPlaces, fromJson: _stringList) List<String> deletedPlaceIds,@JsonKey(readValue: _readDeletedEvents, fromJson: _stringList) List<String> deletedEventIds,@JsonKey(readValue: _readRevoked, fromJson: _stringList) List<String> revokedGroupIds,@JsonKey(readValue: readCamelOrSnake) bool hasMore
});




}
/// @nodoc
class __$SyncResponseCopyWithImpl<$Res>
    implements _$SyncResponseCopyWith<$Res> {
  __$SyncResponseCopyWithImpl(this._self, this._then);

  final _SyncResponse _self;
  final $Res Function(_SyncResponse) _then;

/// Create a copy of SyncResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? cursor = freezed,Object? groups = null,Object? places = null,Object? events = null,Object? daySheets = null,Object? deletedGroupIds = null,Object? deletedPlaceIds = null,Object? deletedEventIds = null,Object? revokedGroupIds = null,Object? hasMore = null,}) {
  return _then(_SyncResponse(
cursor: freezed == cursor ? _self.cursor : cursor // ignore: cast_nullable_to_non_nullable
as String?,groups: null == groups ? _self.groups : groups // ignore: cast_nullable_to_non_nullable
as List<SharedGroup>,places: null == places ? _self.places : places // ignore: cast_nullable_to_non_nullable
as List<GroupPlace>,events: null == events ? _self.events : events // ignore: cast_nullable_to_non_nullable
as List<GroupEvent>,daySheets: null == daySheets ? _self.daySheets : daySheets // ignore: cast_nullable_to_non_nullable
as List<GroupDaySheet>,deletedGroupIds: null == deletedGroupIds ? _self.deletedGroupIds : deletedGroupIds // ignore: cast_nullable_to_non_nullable
as List<String>,deletedPlaceIds: null == deletedPlaceIds ? _self.deletedPlaceIds : deletedPlaceIds // ignore: cast_nullable_to_non_nullable
as List<String>,deletedEventIds: null == deletedEventIds ? _self.deletedEventIds : deletedEventIds // ignore: cast_nullable_to_non_nullable
as List<String>,revokedGroupIds: null == revokedGroupIds ? _self.revokedGroupIds : revokedGroupIds // ignore: cast_nullable_to_non_nullable
as List<String>,hasMore: null == hasMore ? _self.hasMore : hasMore // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
