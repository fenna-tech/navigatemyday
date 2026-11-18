// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sync_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SyncState {

/// Cursor for the next incremental call, or null: the next call is a full
/// fetch (cleared by the daily reset).
 String? get syncToken;/// The window of the last full fetch. Incremental results belong to it.
 DateTime get windowStart; DateTime get windowEnd;/// When the cached rows were last replaced in full.
 DateTime get lastFullSyncAt;/// When this calendar last synced without error.
 DateTime get lastSuccessAt;
/// Create a copy of SyncState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SyncStateCopyWith<SyncState> get copyWith => _$SyncStateCopyWithImpl<SyncState>(this as SyncState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SyncState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncState&&(identical(other.syncToken, _this.syncToken) || other.syncToken == _this.syncToken)&&(identical(other.windowStart, _this.windowStart) || other.windowStart == _this.windowStart)&&(identical(other.windowEnd, _this.windowEnd) || other.windowEnd == _this.windowEnd)&&(identical(other.lastFullSyncAt, _this.lastFullSyncAt) || other.lastFullSyncAt == _this.lastFullSyncAt)&&(identical(other.lastSuccessAt, _this.lastSuccessAt) || other.lastSuccessAt == _this.lastSuccessAt));
}


@override
int get hashCode {
  final _this = this as SyncState;
  return Object.hash(runtimeType,_this.syncToken,_this.windowStart,_this.windowEnd,_this.lastFullSyncAt,_this.lastSuccessAt);
}

@override
String toString() {
  final _this = this as SyncState;
  return 'SyncState(syncToken: ${_this.syncToken}, windowStart: ${_this.windowStart}, windowEnd: ${_this.windowEnd}, lastFullSyncAt: ${_this.lastFullSyncAt}, lastSuccessAt: ${_this.lastSuccessAt})';
}


}

/// @nodoc
abstract mixin class $SyncStateCopyWith<$Res>  {
  factory $SyncStateCopyWith(SyncState value, $Res Function(SyncState) _then) = _$SyncStateCopyWithImpl;
@useResult
$Res call({
 String? syncToken, DateTime windowStart, DateTime windowEnd, DateTime lastFullSyncAt, DateTime lastSuccessAt
});




}
/// @nodoc
class _$SyncStateCopyWithImpl<$Res>
    implements $SyncStateCopyWith<$Res> {
  _$SyncStateCopyWithImpl(this._self, this._then);

  final SyncState _self;
  final $Res Function(SyncState) _then;

/// Create a copy of SyncState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? syncToken = freezed,Object? windowStart = null,Object? windowEnd = null,Object? lastFullSyncAt = null,Object? lastSuccessAt = null,}) {
  return _then(SyncState(
syncToken: freezed == syncToken ? _self.syncToken : syncToken // ignore: cast_nullable_to_non_nullable
as String?,windowStart: null == windowStart ? _self.windowStart : windowStart // ignore: cast_nullable_to_non_nullable
as DateTime,windowEnd: null == windowEnd ? _self.windowEnd : windowEnd // ignore: cast_nullable_to_non_nullable
as DateTime,lastFullSyncAt: null == lastFullSyncAt ? _self.lastFullSyncAt : lastFullSyncAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastSuccessAt: null == lastSuccessAt ? _self.lastSuccessAt : lastSuccessAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [SyncState].
extension SyncStatePatterns on SyncState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SyncState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SyncState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SyncState value)  $default,){
final _that = this;
switch (_that) {
case _SyncState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SyncState value)?  $default,){
final _that = this;
switch (_that) {
case _SyncState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? syncToken,  DateTime windowStart,  DateTime windowEnd,  DateTime lastFullSyncAt,  DateTime lastSuccessAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SyncState() when $default != null:
return $default(_that.syncToken,_that.windowStart,_that.windowEnd,_that.lastFullSyncAt,_that.lastSuccessAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? syncToken,  DateTime windowStart,  DateTime windowEnd,  DateTime lastFullSyncAt,  DateTime lastSuccessAt)  $default,) {final _that = this;
switch (_that) {
case _SyncState():
return $default(_that.syncToken,_that.windowStart,_that.windowEnd,_that.lastFullSyncAt,_that.lastSuccessAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? syncToken,  DateTime windowStart,  DateTime windowEnd,  DateTime lastFullSyncAt,  DateTime lastSuccessAt)?  $default,) {final _that = this;
switch (_that) {
case _SyncState() when $default != null:
return $default(_that.syncToken,_that.windowStart,_that.windowEnd,_that.lastFullSyncAt,_that.lastSuccessAt);case _:
  return null;

}
}

}

/// @nodoc


class _SyncState implements SyncState {
  const _SyncState({this.syncToken, required this.windowStart, required this.windowEnd, required this.lastFullSyncAt, required this.lastSuccessAt});
  

/// Cursor for the next incremental call, or null: the next call is a full
/// fetch (cleared by the daily reset).
@override final  String? syncToken;
/// The window of the last full fetch. Incremental results belong to it.
@override final  DateTime windowStart;
@override final  DateTime windowEnd;
/// When the cached rows were last replaced in full.
@override final  DateTime lastFullSyncAt;
/// When this calendar last synced without error.
@override final  DateTime lastSuccessAt;

/// Create a copy of SyncState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SyncStateCopyWith<_SyncState> get copyWith => __$SyncStateCopyWithImpl<_SyncState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SyncState&&(identical(other.syncToken, syncToken) || other.syncToken == syncToken)&&(identical(other.windowStart, windowStart) || other.windowStart == windowStart)&&(identical(other.windowEnd, windowEnd) || other.windowEnd == windowEnd)&&(identical(other.lastFullSyncAt, lastFullSyncAt) || other.lastFullSyncAt == lastFullSyncAt)&&(identical(other.lastSuccessAt, lastSuccessAt) || other.lastSuccessAt == lastSuccessAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,syncToken,windowStart,windowEnd,lastFullSyncAt,lastSuccessAt);
}

@override
String toString() {
    return 'SyncState(syncToken: $syncToken, windowStart: $windowStart, windowEnd: $windowEnd, lastFullSyncAt: $lastFullSyncAt, lastSuccessAt: $lastSuccessAt)';
}


}

/// @nodoc
abstract mixin class _$SyncStateCopyWith<$Res> implements $SyncStateCopyWith<$Res> {
  factory _$SyncStateCopyWith(_SyncState value, $Res Function(_SyncState) _then) = __$SyncStateCopyWithImpl;
@override @useResult
$Res call({
 String? syncToken, DateTime windowStart, DateTime windowEnd, DateTime lastFullSyncAt, DateTime lastSuccessAt
});




}
/// @nodoc
class __$SyncStateCopyWithImpl<$Res>
    implements _$SyncStateCopyWith<$Res> {
  __$SyncStateCopyWithImpl(this._self, this._then);

  final _SyncState _self;
  final $Res Function(_SyncState) _then;

/// Create a copy of SyncState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? syncToken = freezed,Object? windowStart = null,Object? windowEnd = null,Object? lastFullSyncAt = null,Object? lastSuccessAt = null,}) {
  return _then(_SyncState(
syncToken: freezed == syncToken ? _self.syncToken : syncToken // ignore: cast_nullable_to_non_nullable
as String?,windowStart: null == windowStart ? _self.windowStart : windowStart // ignore: cast_nullable_to_non_nullable
as DateTime,windowEnd: null == windowEnd ? _self.windowEnd : windowEnd // ignore: cast_nullable_to_non_nullable
as DateTime,lastFullSyncAt: null == lastFullSyncAt ? _self.lastFullSyncAt : lastFullSyncAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastSuccessAt: null == lastSuccessAt ? _self.lastSuccessAt : lastSuccessAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
