// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'home_stop.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$HomeStop {

 String get eventId; String get title; String get address; DateTime get startsAt; DateTime get endsAt; TravelMode get travelMode; int? get etaMinutes;/// True while the first ETA lookup for the stop is in flight; [etaMinutes]
/// is then null (V-HOME-8).
 bool get etaPending;/// Name of the event's calendar; shown in the detail sheet when not empty
/// (H-R29).
 String get calendarName;
/// Create a copy of HomeStop
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HomeStopCopyWith<HomeStop> get copyWith => _$HomeStopCopyWithImpl<HomeStop>(this as HomeStop, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as HomeStop;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HomeStop&&(identical(other.eventId, _this.eventId) || other.eventId == _this.eventId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.address, _this.address) || other.address == _this.address)&&(identical(other.startsAt, _this.startsAt) || other.startsAt == _this.startsAt)&&(identical(other.endsAt, _this.endsAt) || other.endsAt == _this.endsAt)&&(identical(other.travelMode, _this.travelMode) || other.travelMode == _this.travelMode)&&(identical(other.etaMinutes, _this.etaMinutes) || other.etaMinutes == _this.etaMinutes)&&(identical(other.etaPending, _this.etaPending) || other.etaPending == _this.etaPending)&&(identical(other.calendarName, _this.calendarName) || other.calendarName == _this.calendarName));
}


@override
int get hashCode {
  final _this = this as HomeStop;
  return Object.hash(runtimeType,_this.eventId,_this.title,_this.address,_this.startsAt,_this.endsAt,_this.travelMode,_this.etaMinutes,_this.etaPending,_this.calendarName);
}

@override
String toString() {
  final _this = this as HomeStop;
  return 'HomeStop(eventId: ${_this.eventId}, title: ${_this.title}, address: ${_this.address}, startsAt: ${_this.startsAt}, endsAt: ${_this.endsAt}, travelMode: ${_this.travelMode}, etaMinutes: ${_this.etaMinutes}, etaPending: ${_this.etaPending}, calendarName: ${_this.calendarName})';
}


}

/// @nodoc
abstract mixin class $HomeStopCopyWith<$Res>  {
  factory $HomeStopCopyWith(HomeStop value, $Res Function(HomeStop) _then) = _$HomeStopCopyWithImpl;
@useResult
$Res call({
 String eventId, String title, String address, DateTime startsAt, DateTime endsAt, TravelMode travelMode, int? etaMinutes, bool etaPending, String calendarName
});




}
/// @nodoc
class _$HomeStopCopyWithImpl<$Res>
    implements $HomeStopCopyWith<$Res> {
  _$HomeStopCopyWithImpl(this._self, this._then);

  final HomeStop _self;
  final $Res Function(HomeStop) _then;

/// Create a copy of HomeStop
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? eventId = null,Object? title = null,Object? address = null,Object? startsAt = null,Object? endsAt = null,Object? travelMode = null,Object? etaMinutes = freezed,Object? etaPending = null,Object? calendarName = null,}) {
  return _then(HomeStop(
eventId: null == eventId ? _self.eventId : eventId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,startsAt: null == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime,travelMode: null == travelMode ? _self.travelMode : travelMode // ignore: cast_nullable_to_non_nullable
as TravelMode,etaMinutes: freezed == etaMinutes ? _self.etaMinutes : etaMinutes // ignore: cast_nullable_to_non_nullable
as int?,etaPending: null == etaPending ? _self.etaPending : etaPending // ignore: cast_nullable_to_non_nullable
as bool,calendarName: null == calendarName ? _self.calendarName : calendarName // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [HomeStop].
extension HomeStopPatterns on HomeStop {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HomeStop value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HomeStop() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HomeStop value)  $default,){
final _that = this;
switch (_that) {
case _HomeStop():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HomeStop value)?  $default,){
final _that = this;
switch (_that) {
case _HomeStop() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String eventId,  String title,  String address,  DateTime startsAt,  DateTime endsAt,  TravelMode travelMode,  int? etaMinutes,  bool etaPending,  String calendarName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HomeStop() when $default != null:
return $default(_that.eventId,_that.title,_that.address,_that.startsAt,_that.endsAt,_that.travelMode,_that.etaMinutes,_that.etaPending,_that.calendarName);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String eventId,  String title,  String address,  DateTime startsAt,  DateTime endsAt,  TravelMode travelMode,  int? etaMinutes,  bool etaPending,  String calendarName)  $default,) {final _that = this;
switch (_that) {
case _HomeStop():
return $default(_that.eventId,_that.title,_that.address,_that.startsAt,_that.endsAt,_that.travelMode,_that.etaMinutes,_that.etaPending,_that.calendarName);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String eventId,  String title,  String address,  DateTime startsAt,  DateTime endsAt,  TravelMode travelMode,  int? etaMinutes,  bool etaPending,  String calendarName)?  $default,) {final _that = this;
switch (_that) {
case _HomeStop() when $default != null:
return $default(_that.eventId,_that.title,_that.address,_that.startsAt,_that.endsAt,_that.travelMode,_that.etaMinutes,_that.etaPending,_that.calendarName);case _:
  return null;

}
}

}

/// @nodoc


class _HomeStop implements HomeStop {
  const _HomeStop({required this.eventId, required this.title, required this.address, required this.startsAt, required this.endsAt, required this.travelMode, this.etaMinutes, this.etaPending = false, this.calendarName = ''});
  

@override final  String eventId;
@override final  String title;
@override final  String address;
@override final  DateTime startsAt;
@override final  DateTime endsAt;
@override final  TravelMode travelMode;
@override final  int? etaMinutes;
/// True while the first ETA lookup for the stop is in flight; [etaMinutes]
/// is then null (V-HOME-8).
@override@JsonKey() final  bool etaPending;
/// Name of the event's calendar; shown in the detail sheet when not empty
/// (H-R29).
@override@JsonKey() final  String calendarName;

/// Create a copy of HomeStop
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HomeStopCopyWith<_HomeStop> get copyWith => __$HomeStopCopyWithImpl<_HomeStop>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HomeStop&&(identical(other.eventId, eventId) || other.eventId == eventId)&&(identical(other.title, title) || other.title == title)&&(identical(other.address, address) || other.address == address)&&(identical(other.startsAt, startsAt) || other.startsAt == startsAt)&&(identical(other.endsAt, endsAt) || other.endsAt == endsAt)&&(identical(other.travelMode, travelMode) || other.travelMode == travelMode)&&(identical(other.etaMinutes, etaMinutes) || other.etaMinutes == etaMinutes)&&(identical(other.etaPending, etaPending) || other.etaPending == etaPending)&&(identical(other.calendarName, calendarName) || other.calendarName == calendarName));
}


@override
int get hashCode {
    return Object.hash(runtimeType,eventId,title,address,startsAt,endsAt,travelMode,etaMinutes,etaPending,calendarName);
}

@override
String toString() {
    return 'HomeStop(eventId: $eventId, title: $title, address: $address, startsAt: $startsAt, endsAt: $endsAt, travelMode: $travelMode, etaMinutes: $etaMinutes, etaPending: $etaPending, calendarName: $calendarName)';
}


}

/// @nodoc
abstract mixin class _$HomeStopCopyWith<$Res> implements $HomeStopCopyWith<$Res> {
  factory _$HomeStopCopyWith(_HomeStop value, $Res Function(_HomeStop) _then) = __$HomeStopCopyWithImpl;
@override @useResult
$Res call({
 String eventId, String title, String address, DateTime startsAt, DateTime endsAt, TravelMode travelMode, int? etaMinutes, bool etaPending, String calendarName
});




}
/// @nodoc
class __$HomeStopCopyWithImpl<$Res>
    implements _$HomeStopCopyWith<$Res> {
  __$HomeStopCopyWithImpl(this._self, this._then);

  final _HomeStop _self;
  final $Res Function(_HomeStop) _then;

/// Create a copy of HomeStop
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? eventId = null,Object? title = null,Object? address = null,Object? startsAt = null,Object? endsAt = null,Object? travelMode = null,Object? etaMinutes = freezed,Object? etaPending = null,Object? calendarName = null,}) {
  return _then(_HomeStop(
eventId: null == eventId ? _self.eventId : eventId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,startsAt: null == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime,travelMode: null == travelMode ? _self.travelMode : travelMode // ignore: cast_nullable_to_non_nullable
as TravelMode,etaMinutes: freezed == etaMinutes ? _self.etaMinutes : etaMinutes // ignore: cast_nullable_to_non_nullable
as int?,etaPending: null == etaPending ? _self.etaPending : etaPending // ignore: cast_nullable_to_non_nullable
as bool,calendarName: null == calendarName ? _self.calendarName : calendarName // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
