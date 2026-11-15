// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'calendar_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CalendarEvent {

 String get id; String get title; String? get location; DateTime get startsAt; DateTime get endsAt; bool get isAllDay; String get calendarId; String get calendarName; int get colorValue; bool get isWritable; String? get groupName; int? get etaMinutes; TravelMode? get travelModeOverride;
/// Create a copy of CalendarEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CalendarEventCopyWith<CalendarEvent> get copyWith => _$CalendarEventCopyWithImpl<CalendarEvent>(this as CalendarEvent, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CalendarEvent&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.location, location) || other.location == location)&&(identical(other.startsAt, startsAt) || other.startsAt == startsAt)&&(identical(other.endsAt, endsAt) || other.endsAt == endsAt)&&(identical(other.isAllDay, isAllDay) || other.isAllDay == isAllDay)&&(identical(other.calendarId, calendarId) || other.calendarId == calendarId)&&(identical(other.calendarName, calendarName) || other.calendarName == calendarName)&&(identical(other.colorValue, colorValue) || other.colorValue == colorValue)&&(identical(other.isWritable, isWritable) || other.isWritable == isWritable)&&(identical(other.groupName, groupName) || other.groupName == groupName)&&(identical(other.etaMinutes, etaMinutes) || other.etaMinutes == etaMinutes)&&(identical(other.travelModeOverride, travelModeOverride) || other.travelModeOverride == travelModeOverride));
}


@override
int get hashCode => Object.hash(runtimeType,id,title,location,startsAt,endsAt,isAllDay,calendarId,calendarName,colorValue,isWritable,groupName,etaMinutes,travelModeOverride);

@override
String toString() {
  return 'CalendarEvent(id: $id, title: $title, location: $location, startsAt: $startsAt, endsAt: $endsAt, isAllDay: $isAllDay, calendarId: $calendarId, calendarName: $calendarName, colorValue: $colorValue, isWritable: $isWritable, groupName: $groupName, etaMinutes: $etaMinutes, travelModeOverride: $travelModeOverride)';
}


}

/// @nodoc
abstract mixin class $CalendarEventCopyWith<$Res>  {
  factory $CalendarEventCopyWith(CalendarEvent value, $Res Function(CalendarEvent) _then) = _$CalendarEventCopyWithImpl;
@useResult
$Res call({
 String id, String title, String? location, DateTime startsAt, DateTime endsAt, bool isAllDay, String calendarId, String calendarName, int colorValue, bool isWritable, String? groupName, int? etaMinutes, TravelMode? travelModeOverride
});




}
/// @nodoc
class _$CalendarEventCopyWithImpl<$Res>
    implements $CalendarEventCopyWith<$Res> {
  _$CalendarEventCopyWithImpl(this._self, this._then);

  final CalendarEvent _self;
  final $Res Function(CalendarEvent) _then;

/// Create a copy of CalendarEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? location = freezed,Object? startsAt = null,Object? endsAt = null,Object? isAllDay = null,Object? calendarId = null,Object? calendarName = null,Object? colorValue = null,Object? isWritable = null,Object? groupName = freezed,Object? etaMinutes = freezed,Object? travelModeOverride = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String?,startsAt: null == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime,isAllDay: null == isAllDay ? _self.isAllDay : isAllDay // ignore: cast_nullable_to_non_nullable
as bool,calendarId: null == calendarId ? _self.calendarId : calendarId // ignore: cast_nullable_to_non_nullable
as String,calendarName: null == calendarName ? _self.calendarName : calendarName // ignore: cast_nullable_to_non_nullable
as String,colorValue: null == colorValue ? _self.colorValue : colorValue // ignore: cast_nullable_to_non_nullable
as int,isWritable: null == isWritable ? _self.isWritable : isWritable // ignore: cast_nullable_to_non_nullable
as bool,groupName: freezed == groupName ? _self.groupName : groupName // ignore: cast_nullable_to_non_nullable
as String?,etaMinutes: freezed == etaMinutes ? _self.etaMinutes : etaMinutes // ignore: cast_nullable_to_non_nullable
as int?,travelModeOverride: freezed == travelModeOverride ? _self.travelModeOverride : travelModeOverride // ignore: cast_nullable_to_non_nullable
as TravelMode?,
  ));
}

}


/// Adds pattern-matching-related methods to [CalendarEvent].
extension CalendarEventPatterns on CalendarEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CalendarEvent value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CalendarEvent() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CalendarEvent value)  $default,){
final _that = this;
switch (_that) {
case _CalendarEvent():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CalendarEvent value)?  $default,){
final _that = this;
switch (_that) {
case _CalendarEvent() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  String? location,  DateTime startsAt,  DateTime endsAt,  bool isAllDay,  String calendarId,  String calendarName,  int colorValue,  bool isWritable,  String? groupName,  int? etaMinutes,  TravelMode? travelModeOverride)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CalendarEvent() when $default != null:
return $default(_that.id,_that.title,_that.location,_that.startsAt,_that.endsAt,_that.isAllDay,_that.calendarId,_that.calendarName,_that.colorValue,_that.isWritable,_that.groupName,_that.etaMinutes,_that.travelModeOverride);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  String? location,  DateTime startsAt,  DateTime endsAt,  bool isAllDay,  String calendarId,  String calendarName,  int colorValue,  bool isWritable,  String? groupName,  int? etaMinutes,  TravelMode? travelModeOverride)  $default,) {final _that = this;
switch (_that) {
case _CalendarEvent():
return $default(_that.id,_that.title,_that.location,_that.startsAt,_that.endsAt,_that.isAllDay,_that.calendarId,_that.calendarName,_that.colorValue,_that.isWritable,_that.groupName,_that.etaMinutes,_that.travelModeOverride);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  String? location,  DateTime startsAt,  DateTime endsAt,  bool isAllDay,  String calendarId,  String calendarName,  int colorValue,  bool isWritable,  String? groupName,  int? etaMinutes,  TravelMode? travelModeOverride)?  $default,) {final _that = this;
switch (_that) {
case _CalendarEvent() when $default != null:
return $default(_that.id,_that.title,_that.location,_that.startsAt,_that.endsAt,_that.isAllDay,_that.calendarId,_that.calendarName,_that.colorValue,_that.isWritable,_that.groupName,_that.etaMinutes,_that.travelModeOverride);case _:
  return null;

}
}

}

/// @nodoc


class _CalendarEvent implements CalendarEvent {
   _CalendarEvent({required this.id, required this.title, this.location, required this.startsAt, required this.endsAt, this.isAllDay = false, required this.calendarId, required this.calendarName, required this.colorValue, this.isWritable = true, this.groupName, this.etaMinutes, this.travelModeOverride}): assert(isAllDay || (startsAt.isUtc && endsAt.isUtc), 'Timed events must store startsAt and endsAt in UTC (R42).'),assert(!isAllDay || (!startsAt.isUtc && !endsAt.isUtc), 'All-day events must store local calendar dates, not UTC (R16).');
  

@override final  String id;
@override final  String title;
@override final  String? location;
@override final  DateTime startsAt;
@override final  DateTime endsAt;
@override@JsonKey() final  bool isAllDay;
@override final  String calendarId;
@override final  String calendarName;
@override final  int colorValue;
@override@JsonKey() final  bool isWritable;
@override final  String? groupName;
@override final  int? etaMinutes;
@override final  TravelMode? travelModeOverride;

/// Create a copy of CalendarEvent
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CalendarEventCopyWith<_CalendarEvent> get copyWith => __$CalendarEventCopyWithImpl<_CalendarEvent>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CalendarEvent&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.location, location) || other.location == location)&&(identical(other.startsAt, startsAt) || other.startsAt == startsAt)&&(identical(other.endsAt, endsAt) || other.endsAt == endsAt)&&(identical(other.isAllDay, isAllDay) || other.isAllDay == isAllDay)&&(identical(other.calendarId, calendarId) || other.calendarId == calendarId)&&(identical(other.calendarName, calendarName) || other.calendarName == calendarName)&&(identical(other.colorValue, colorValue) || other.colorValue == colorValue)&&(identical(other.isWritable, isWritable) || other.isWritable == isWritable)&&(identical(other.groupName, groupName) || other.groupName == groupName)&&(identical(other.etaMinutes, etaMinutes) || other.etaMinutes == etaMinutes)&&(identical(other.travelModeOverride, travelModeOverride) || other.travelModeOverride == travelModeOverride));
}


@override
int get hashCode => Object.hash(runtimeType,id,title,location,startsAt,endsAt,isAllDay,calendarId,calendarName,colorValue,isWritable,groupName,etaMinutes,travelModeOverride);

@override
String toString() {
  return 'CalendarEvent(id: $id, title: $title, location: $location, startsAt: $startsAt, endsAt: $endsAt, isAllDay: $isAllDay, calendarId: $calendarId, calendarName: $calendarName, colorValue: $colorValue, isWritable: $isWritable, groupName: $groupName, etaMinutes: $etaMinutes, travelModeOverride: $travelModeOverride)';
}


}

/// @nodoc
abstract mixin class _$CalendarEventCopyWith<$Res> implements $CalendarEventCopyWith<$Res> {
  factory _$CalendarEventCopyWith(_CalendarEvent value, $Res Function(_CalendarEvent) _then) = __$CalendarEventCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String? location, DateTime startsAt, DateTime endsAt, bool isAllDay, String calendarId, String calendarName, int colorValue, bool isWritable, String? groupName, int? etaMinutes, TravelMode? travelModeOverride
});




}
/// @nodoc
class __$CalendarEventCopyWithImpl<$Res>
    implements _$CalendarEventCopyWith<$Res> {
  __$CalendarEventCopyWithImpl(this._self, this._then);

  final _CalendarEvent _self;
  final $Res Function(_CalendarEvent) _then;

/// Create a copy of CalendarEvent
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? location = freezed,Object? startsAt = null,Object? endsAt = null,Object? isAllDay = null,Object? calendarId = null,Object? calendarName = null,Object? colorValue = null,Object? isWritable = null,Object? groupName = freezed,Object? etaMinutes = freezed,Object? travelModeOverride = freezed,}) {
  return _then(_CalendarEvent(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String?,startsAt: null == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime,isAllDay: null == isAllDay ? _self.isAllDay : isAllDay // ignore: cast_nullable_to_non_nullable
as bool,calendarId: null == calendarId ? _self.calendarId : calendarId // ignore: cast_nullable_to_non_nullable
as String,calendarName: null == calendarName ? _self.calendarName : calendarName // ignore: cast_nullable_to_non_nullable
as String,colorValue: null == colorValue ? _self.colorValue : colorValue // ignore: cast_nullable_to_non_nullable
as int,isWritable: null == isWritable ? _self.isWritable : isWritable // ignore: cast_nullable_to_non_nullable
as bool,groupName: freezed == groupName ? _self.groupName : groupName // ignore: cast_nullable_to_non_nullable
as String?,etaMinutes: freezed == etaMinutes ? _self.etaMinutes : etaMinutes // ignore: cast_nullable_to_non_nullable
as int?,travelModeOverride: freezed == travelModeOverride ? _self.travelModeOverride : travelModeOverride // ignore: cast_nullable_to_non_nullable
as TravelMode?,
  ));
}


}

// dart format on
