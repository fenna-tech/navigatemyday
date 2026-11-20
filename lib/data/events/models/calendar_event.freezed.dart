// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'calendar_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CalendarEvent {

 String get id; String get title; String? get location; double? get latitude; double? get longitude; DateTime get startsAt; DateTime get endsAt; bool get isAllDay; String get calendarId; String get calendarName; int get colorValue; bool get isWritable; String? get groupName; TravelMode? get travelModeOverride;
/// Create a copy of CalendarEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CalendarEventCopyWith<CalendarEvent> get copyWith => _$CalendarEventCopyWithImpl<CalendarEvent>(this as CalendarEvent, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CalendarEvent;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CalendarEvent&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.location, _this.location) || other.location == _this.location)&&(identical(other.latitude, _this.latitude) || other.latitude == _this.latitude)&&(identical(other.longitude, _this.longitude) || other.longitude == _this.longitude)&&(identical(other.startsAt, _this.startsAt) || other.startsAt == _this.startsAt)&&(identical(other.endsAt, _this.endsAt) || other.endsAt == _this.endsAt)&&(identical(other.isAllDay, _this.isAllDay) || other.isAllDay == _this.isAllDay)&&(identical(other.calendarId, _this.calendarId) || other.calendarId == _this.calendarId)&&(identical(other.calendarName, _this.calendarName) || other.calendarName == _this.calendarName)&&(identical(other.colorValue, _this.colorValue) || other.colorValue == _this.colorValue)&&(identical(other.isWritable, _this.isWritable) || other.isWritable == _this.isWritable)&&(identical(other.groupName, _this.groupName) || other.groupName == _this.groupName)&&(identical(other.travelModeOverride, _this.travelModeOverride) || other.travelModeOverride == _this.travelModeOverride));
}


@override
int get hashCode {
  final _this = this as CalendarEvent;
  return Object.hash(runtimeType,_this.id,_this.title,_this.location,_this.latitude,_this.longitude,_this.startsAt,_this.endsAt,_this.isAllDay,_this.calendarId,_this.calendarName,_this.colorValue,_this.isWritable,_this.groupName,_this.travelModeOverride);
}

@override
String toString() {
  final _this = this as CalendarEvent;
  return 'CalendarEvent(id: ${_this.id}, title: ${_this.title}, location: ${_this.location}, latitude: ${_this.latitude}, longitude: ${_this.longitude}, startsAt: ${_this.startsAt}, endsAt: ${_this.endsAt}, isAllDay: ${_this.isAllDay}, calendarId: ${_this.calendarId}, calendarName: ${_this.calendarName}, colorValue: ${_this.colorValue}, isWritable: ${_this.isWritable}, groupName: ${_this.groupName}, travelModeOverride: ${_this.travelModeOverride})';
}


}

/// @nodoc
abstract mixin class $CalendarEventCopyWith<$Res>  {
  factory $CalendarEventCopyWith(CalendarEvent value, $Res Function(CalendarEvent) _then) = _$CalendarEventCopyWithImpl;
@useResult
$Res call({
 String id, String title, String? location, double? latitude, double? longitude, DateTime startsAt, DateTime endsAt, bool isAllDay, String calendarId, String calendarName, int colorValue, bool isWritable, String? groupName, TravelMode? travelModeOverride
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
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? location = freezed,Object? latitude = freezed,Object? longitude = freezed,Object? startsAt = null,Object? endsAt = null,Object? isAllDay = null,Object? calendarId = null,Object? calendarName = null,Object? colorValue = null,Object? isWritable = null,Object? groupName = freezed,Object? travelModeOverride = freezed,}) {
  return _then(CalendarEvent(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String?,latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double?,startsAt: null == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime,isAllDay: null == isAllDay ? _self.isAllDay : isAllDay // ignore: cast_nullable_to_non_nullable
as bool,calendarId: null == calendarId ? _self.calendarId : calendarId // ignore: cast_nullable_to_non_nullable
as String,calendarName: null == calendarName ? _self.calendarName : calendarName // ignore: cast_nullable_to_non_nullable
as String,colorValue: null == colorValue ? _self.colorValue : colorValue // ignore: cast_nullable_to_non_nullable
as int,isWritable: null == isWritable ? _self.isWritable : isWritable // ignore: cast_nullable_to_non_nullable
as bool,groupName: freezed == groupName ? _self.groupName : groupName // ignore: cast_nullable_to_non_nullable
as String?,travelModeOverride: freezed == travelModeOverride ? _self.travelModeOverride : travelModeOverride // ignore: cast_nullable_to_non_nullable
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  String? location,  double? latitude,  double? longitude,  DateTime startsAt,  DateTime endsAt,  bool isAllDay,  String calendarId,  String calendarName,  int colorValue,  bool isWritable,  String? groupName,  TravelMode? travelModeOverride)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CalendarEvent() when $default != null:
return $default(_that.id,_that.title,_that.location,_that.latitude,_that.longitude,_that.startsAt,_that.endsAt,_that.isAllDay,_that.calendarId,_that.calendarName,_that.colorValue,_that.isWritable,_that.groupName,_that.travelModeOverride);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  String? location,  double? latitude,  double? longitude,  DateTime startsAt,  DateTime endsAt,  bool isAllDay,  String calendarId,  String calendarName,  int colorValue,  bool isWritable,  String? groupName,  TravelMode? travelModeOverride)  $default,) {final _that = this;
switch (_that) {
case _CalendarEvent():
return $default(_that.id,_that.title,_that.location,_that.latitude,_that.longitude,_that.startsAt,_that.endsAt,_that.isAllDay,_that.calendarId,_that.calendarName,_that.colorValue,_that.isWritable,_that.groupName,_that.travelModeOverride);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  String? location,  double? latitude,  double? longitude,  DateTime startsAt,  DateTime endsAt,  bool isAllDay,  String calendarId,  String calendarName,  int colorValue,  bool isWritable,  String? groupName,  TravelMode? travelModeOverride)?  $default,) {final _that = this;
switch (_that) {
case _CalendarEvent() when $default != null:
return $default(_that.id,_that.title,_that.location,_that.latitude,_that.longitude,_that.startsAt,_that.endsAt,_that.isAllDay,_that.calendarId,_that.calendarName,_that.colorValue,_that.isWritable,_that.groupName,_that.travelModeOverride);case _:
  return null;

}
}

}

/// @nodoc


class _CalendarEvent extends CalendarEvent {
   _CalendarEvent({required this.id, required this.title, this.location, this.latitude, this.longitude, required this.startsAt, required this.endsAt, this.isAllDay = false, required this.calendarId, required this.calendarName, required this.colorValue, this.isWritable = true, this.groupName, this.travelModeOverride}): assert(isAllDay || (startsAt.isUtc && endsAt.isUtc), 'Timed events must store startsAt and endsAt in UTC (R42).'),assert(!isAllDay || (!startsAt.isUtc && !endsAt.isUtc), 'All-day events must store local calendar dates, not UTC (R16).'),super._();
  

@override final  String id;
@override final  String title;
@override final  String? location;
@override final  double? latitude;
@override final  double? longitude;
@override final  DateTime startsAt;
@override final  DateTime endsAt;
@override@JsonKey() final  bool isAllDay;
@override final  String calendarId;
@override final  String calendarName;
@override final  int colorValue;
@override@JsonKey() final  bool isWritable;
@override final  String? groupName;
@override final  TravelMode? travelModeOverride;

/// Create a copy of CalendarEvent
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CalendarEventCopyWith<_CalendarEvent> get copyWith => __$CalendarEventCopyWithImpl<_CalendarEvent>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CalendarEvent&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.location, location) || other.location == location)&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude)&&(identical(other.startsAt, startsAt) || other.startsAt == startsAt)&&(identical(other.endsAt, endsAt) || other.endsAt == endsAt)&&(identical(other.isAllDay, isAllDay) || other.isAllDay == isAllDay)&&(identical(other.calendarId, calendarId) || other.calendarId == calendarId)&&(identical(other.calendarName, calendarName) || other.calendarName == calendarName)&&(identical(other.colorValue, colorValue) || other.colorValue == colorValue)&&(identical(other.isWritable, isWritable) || other.isWritable == isWritable)&&(identical(other.groupName, groupName) || other.groupName == groupName)&&(identical(other.travelModeOverride, travelModeOverride) || other.travelModeOverride == travelModeOverride));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,title,location,latitude,longitude,startsAt,endsAt,isAllDay,calendarId,calendarName,colorValue,isWritable,groupName,travelModeOverride);
}

@override
String toString() {
    return 'CalendarEvent(id: $id, title: $title, location: $location, latitude: $latitude, longitude: $longitude, startsAt: $startsAt, endsAt: $endsAt, isAllDay: $isAllDay, calendarId: $calendarId, calendarName: $calendarName, colorValue: $colorValue, isWritable: $isWritable, groupName: $groupName, travelModeOverride: $travelModeOverride)';
}


}

/// @nodoc
abstract mixin class _$CalendarEventCopyWith<$Res> implements $CalendarEventCopyWith<$Res> {
  factory _$CalendarEventCopyWith(_CalendarEvent value, $Res Function(_CalendarEvent) _then) = __$CalendarEventCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String? location, double? latitude, double? longitude, DateTime startsAt, DateTime endsAt, bool isAllDay, String calendarId, String calendarName, int colorValue, bool isWritable, String? groupName, TravelMode? travelModeOverride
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
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? location = freezed,Object? latitude = freezed,Object? longitude = freezed,Object? startsAt = null,Object? endsAt = null,Object? isAllDay = null,Object? calendarId = null,Object? calendarName = null,Object? colorValue = null,Object? isWritable = null,Object? groupName = freezed,Object? travelModeOverride = freezed,}) {
  return _then(_CalendarEvent(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String?,latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double?,startsAt: null == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime,isAllDay: null == isAllDay ? _self.isAllDay : isAllDay // ignore: cast_nullable_to_non_nullable
as bool,calendarId: null == calendarId ? _self.calendarId : calendarId // ignore: cast_nullable_to_non_nullable
as String,calendarName: null == calendarName ? _self.calendarName : calendarName // ignore: cast_nullable_to_non_nullable
as String,colorValue: null == colorValue ? _self.colorValue : colorValue // ignore: cast_nullable_to_non_nullable
as int,isWritable: null == isWritable ? _self.isWritable : isWritable // ignore: cast_nullable_to_non_nullable
as bool,groupName: freezed == groupName ? _self.groupName : groupName // ignore: cast_nullable_to_non_nullable
as String?,travelModeOverride: freezed == travelModeOverride ? _self.travelModeOverride : travelModeOverride // ignore: cast_nullable_to_non_nullable
as TravelMode?,
  ));
}


}

// dart format on
