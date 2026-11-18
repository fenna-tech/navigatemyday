// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'calendar_info.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CalendarInfo {

/// Provider calendar id; stable across launches.
 String get id; String get name;/// The account the calendar belongs to (e-mail or a provider label).
 String get accountLabel;/// ARGB color from the provider (data, not a theme token).
 int get colorValue;/// False for subscribed or holiday calendars.
 bool get isWritable;
/// Create a copy of CalendarInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CalendarInfoCopyWith<CalendarInfo> get copyWith => _$CalendarInfoCopyWithImpl<CalendarInfo>(this as CalendarInfo, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CalendarInfo;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CalendarInfo&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.accountLabel, _this.accountLabel) || other.accountLabel == _this.accountLabel)&&(identical(other.colorValue, _this.colorValue) || other.colorValue == _this.colorValue)&&(identical(other.isWritable, _this.isWritable) || other.isWritable == _this.isWritable));
}


@override
int get hashCode {
  final _this = this as CalendarInfo;
  return Object.hash(runtimeType,_this.id,_this.name,_this.accountLabel,_this.colorValue,_this.isWritable);
}

@override
String toString() {
  final _this = this as CalendarInfo;
  return 'CalendarInfo(id: ${_this.id}, name: ${_this.name}, accountLabel: ${_this.accountLabel}, colorValue: ${_this.colorValue}, isWritable: ${_this.isWritable})';
}


}

/// @nodoc
abstract mixin class $CalendarInfoCopyWith<$Res>  {
  factory $CalendarInfoCopyWith(CalendarInfo value, $Res Function(CalendarInfo) _then) = _$CalendarInfoCopyWithImpl;
@useResult
$Res call({
 String id, String name, String accountLabel, int colorValue, bool isWritable
});




}
/// @nodoc
class _$CalendarInfoCopyWithImpl<$Res>
    implements $CalendarInfoCopyWith<$Res> {
  _$CalendarInfoCopyWithImpl(this._self, this._then);

  final CalendarInfo _self;
  final $Res Function(CalendarInfo) _then;

/// Create a copy of CalendarInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? accountLabel = null,Object? colorValue = null,Object? isWritable = null,}) {
  return _then(CalendarInfo(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,accountLabel: null == accountLabel ? _self.accountLabel : accountLabel // ignore: cast_nullable_to_non_nullable
as String,colorValue: null == colorValue ? _self.colorValue : colorValue // ignore: cast_nullable_to_non_nullable
as int,isWritable: null == isWritable ? _self.isWritable : isWritable // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [CalendarInfo].
extension CalendarInfoPatterns on CalendarInfo {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CalendarInfo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CalendarInfo() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CalendarInfo value)  $default,){
final _that = this;
switch (_that) {
case _CalendarInfo():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CalendarInfo value)?  $default,){
final _that = this;
switch (_that) {
case _CalendarInfo() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String accountLabel,  int colorValue,  bool isWritable)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CalendarInfo() when $default != null:
return $default(_that.id,_that.name,_that.accountLabel,_that.colorValue,_that.isWritable);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String accountLabel,  int colorValue,  bool isWritable)  $default,) {final _that = this;
switch (_that) {
case _CalendarInfo():
return $default(_that.id,_that.name,_that.accountLabel,_that.colorValue,_that.isWritable);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String accountLabel,  int colorValue,  bool isWritable)?  $default,) {final _that = this;
switch (_that) {
case _CalendarInfo() when $default != null:
return $default(_that.id,_that.name,_that.accountLabel,_that.colorValue,_that.isWritable);case _:
  return null;

}
}

}

/// @nodoc


class _CalendarInfo implements CalendarInfo {
  const _CalendarInfo({required this.id, required this.name, required this.accountLabel, required this.colorValue, this.isWritable = true});
  

/// Provider calendar id; stable across launches.
@override final  String id;
@override final  String name;
/// The account the calendar belongs to (e-mail or a provider label).
@override final  String accountLabel;
/// ARGB color from the provider (data, not a theme token).
@override final  int colorValue;
/// False for subscribed or holiday calendars.
@override@JsonKey() final  bool isWritable;

/// Create a copy of CalendarInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CalendarInfoCopyWith<_CalendarInfo> get copyWith => __$CalendarInfoCopyWithImpl<_CalendarInfo>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CalendarInfo&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.accountLabel, accountLabel) || other.accountLabel == accountLabel)&&(identical(other.colorValue, colorValue) || other.colorValue == colorValue)&&(identical(other.isWritable, isWritable) || other.isWritable == isWritable));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,accountLabel,colorValue,isWritable);
}

@override
String toString() {
    return 'CalendarInfo(id: $id, name: $name, accountLabel: $accountLabel, colorValue: $colorValue, isWritable: $isWritable)';
}


}

/// @nodoc
abstract mixin class _$CalendarInfoCopyWith<$Res> implements $CalendarInfoCopyWith<$Res> {
  factory _$CalendarInfoCopyWith(_CalendarInfo value, $Res Function(_CalendarInfo) _then) = __$CalendarInfoCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String accountLabel, int colorValue, bool isWritable
});




}
/// @nodoc
class __$CalendarInfoCopyWithImpl<$Res>
    implements _$CalendarInfoCopyWith<$Res> {
  __$CalendarInfoCopyWithImpl(this._self, this._then);

  final _CalendarInfo _self;
  final $Res Function(_CalendarInfo) _then;

/// Create a copy of CalendarInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? accountLabel = null,Object? colorValue = null,Object? isWritable = null,}) {
  return _then(_CalendarInfo(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,accountLabel: null == accountLabel ? _self.accountLabel : accountLabel // ignore: cast_nullable_to_non_nullable
as String,colorValue: null == colorValue ? _self.colorValue : colorValue // ignore: cast_nullable_to_non_nullable
as int,isWritable: null == isWritable ? _self.isWritable : isWritable // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
