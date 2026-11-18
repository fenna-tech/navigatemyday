// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sync_outcome.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SyncOutcome {

/// Calendar id -> why that calendar did not sync. Empty when all did.
 Map<String, AppFailure> get failures;/// True when at least one calendar synced.
 bool get anySucceeded;/// The latest successful sync of any calendar of the source (this refresh
/// or an earlier one), or null if none ever succeeded.
 DateTime? get lastSuccessAt;
/// Create a copy of SyncOutcome
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SyncOutcomeCopyWith<SyncOutcome> get copyWith => _$SyncOutcomeCopyWithImpl<SyncOutcome>(this as SyncOutcome, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SyncOutcome;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncOutcome&&const DeepCollectionEquality().equals(other.failures, _this.failures)&&(identical(other.anySucceeded, _this.anySucceeded) || other.anySucceeded == _this.anySucceeded)&&(identical(other.lastSuccessAt, _this.lastSuccessAt) || other.lastSuccessAt == _this.lastSuccessAt));
}


@override
int get hashCode {
  final _this = this as SyncOutcome;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.failures),_this.anySucceeded,_this.lastSuccessAt);
}

@override
String toString() {
  final _this = this as SyncOutcome;
  return 'SyncOutcome(failures: ${_this.failures}, anySucceeded: ${_this.anySucceeded}, lastSuccessAt: ${_this.lastSuccessAt})';
}


}

/// @nodoc
abstract mixin class $SyncOutcomeCopyWith<$Res>  {
  factory $SyncOutcomeCopyWith(SyncOutcome value, $Res Function(SyncOutcome) _then) = _$SyncOutcomeCopyWithImpl;
@useResult
$Res call({
 Map<String, AppFailure> failures, bool anySucceeded, DateTime? lastSuccessAt
});




}
/// @nodoc
class _$SyncOutcomeCopyWithImpl<$Res>
    implements $SyncOutcomeCopyWith<$Res> {
  _$SyncOutcomeCopyWithImpl(this._self, this._then);

  final SyncOutcome _self;
  final $Res Function(SyncOutcome) _then;

/// Create a copy of SyncOutcome
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? failures = null,Object? anySucceeded = null,Object? lastSuccessAt = freezed,}) {
  return _then(SyncOutcome(
failures: null == failures ? _self.failures : failures // ignore: cast_nullable_to_non_nullable
as Map<String, AppFailure>,anySucceeded: null == anySucceeded ? _self.anySucceeded : anySucceeded // ignore: cast_nullable_to_non_nullable
as bool,lastSuccessAt: freezed == lastSuccessAt ? _self.lastSuccessAt : lastSuccessAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [SyncOutcome].
extension SyncOutcomePatterns on SyncOutcome {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SyncOutcome value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SyncOutcome() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SyncOutcome value)  $default,){
final _that = this;
switch (_that) {
case _SyncOutcome():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SyncOutcome value)?  $default,){
final _that = this;
switch (_that) {
case _SyncOutcome() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Map<String, AppFailure> failures,  bool anySucceeded,  DateTime? lastSuccessAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SyncOutcome() when $default != null:
return $default(_that.failures,_that.anySucceeded,_that.lastSuccessAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Map<String, AppFailure> failures,  bool anySucceeded,  DateTime? lastSuccessAt)  $default,) {final _that = this;
switch (_that) {
case _SyncOutcome():
return $default(_that.failures,_that.anySucceeded,_that.lastSuccessAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Map<String, AppFailure> failures,  bool anySucceeded,  DateTime? lastSuccessAt)?  $default,) {final _that = this;
switch (_that) {
case _SyncOutcome() when $default != null:
return $default(_that.failures,_that.anySucceeded,_that.lastSuccessAt);case _:
  return null;

}
}

}

/// @nodoc


class _SyncOutcome extends SyncOutcome {
  const _SyncOutcome({required this.failures, required this.anySucceeded, required this.lastSuccessAt}): super._();
  

/// Calendar id -> why that calendar did not sync. Empty when all did.
@override final  Map<String, AppFailure> failures;
/// True when at least one calendar synced.
@override final  bool anySucceeded;
/// The latest successful sync of any calendar of the source (this refresh
/// or an earlier one), or null if none ever succeeded.
@override final  DateTime? lastSuccessAt;

/// Create a copy of SyncOutcome
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SyncOutcomeCopyWith<_SyncOutcome> get copyWith => __$SyncOutcomeCopyWithImpl<_SyncOutcome>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SyncOutcome&&const DeepCollectionEquality().equals(other.failures, failures)&&(identical(other.anySucceeded, anySucceeded) || other.anySucceeded == anySucceeded)&&(identical(other.lastSuccessAt, lastSuccessAt) || other.lastSuccessAt == lastSuccessAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(failures),anySucceeded,lastSuccessAt);
}

@override
String toString() {
    return 'SyncOutcome(failures: $failures, anySucceeded: $anySucceeded, lastSuccessAt: $lastSuccessAt)';
}


}

/// @nodoc
abstract mixin class _$SyncOutcomeCopyWith<$Res> implements $SyncOutcomeCopyWith<$Res> {
  factory _$SyncOutcomeCopyWith(_SyncOutcome value, $Res Function(_SyncOutcome) _then) = __$SyncOutcomeCopyWithImpl;
@override @useResult
$Res call({
 Map<String, AppFailure> failures, bool anySucceeded, DateTime? lastSuccessAt
});




}
/// @nodoc
class __$SyncOutcomeCopyWithImpl<$Res>
    implements _$SyncOutcomeCopyWith<$Res> {
  __$SyncOutcomeCopyWithImpl(this._self, this._then);

  final _SyncOutcome _self;
  final $Res Function(_SyncOutcome) _then;

/// Create a copy of SyncOutcome
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? failures = null,Object? anySucceeded = null,Object? lastSuccessAt = freezed,}) {
  return _then(_SyncOutcome(
failures: null == failures ? _self.failures : failures // ignore: cast_nullable_to_non_nullable
as Map<String, AppFailure>,anySucceeded: null == anySucceeded ? _self.anySucceeded : anySucceeded // ignore: cast_nullable_to_non_nullable
as bool,lastSuccessAt: freezed == lastSuccessAt ? _self.lastSuccessAt : lastSuccessAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
