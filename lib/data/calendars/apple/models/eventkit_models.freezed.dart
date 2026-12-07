// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'eventkit_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$EventKitCalendarDto {

/// `EKCalendar.calendarIdentifier`.
 String get id; String get title;/// `EKCalendar.source.title` (iCloud, Gmail, On My iPhone, ...).
 String get accountLabel; bool get allowsContentModifications;/// ARGB from the calendar's `cgColor`.
 int get colorValue;
/// Create a copy of EventKitCalendarDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EventKitCalendarDtoCopyWith<EventKitCalendarDto> get copyWith => _$EventKitCalendarDtoCopyWithImpl<EventKitCalendarDto>(this as EventKitCalendarDto, _$identity);

  /// Serializes this EventKitCalendarDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as EventKitCalendarDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EventKitCalendarDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.accountLabel, _this.accountLabel) || other.accountLabel == _this.accountLabel)&&(identical(other.allowsContentModifications, _this.allowsContentModifications) || other.allowsContentModifications == _this.allowsContentModifications)&&(identical(other.colorValue, _this.colorValue) || other.colorValue == _this.colorValue));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as EventKitCalendarDto;
  return Object.hash(runtimeType,_this.id,_this.title,_this.accountLabel,_this.allowsContentModifications,_this.colorValue);
}

@override
String toString() {
  final _this = this as EventKitCalendarDto;
  return 'EventKitCalendarDto(id: ${_this.id}, title: ${_this.title}, accountLabel: ${_this.accountLabel}, allowsContentModifications: ${_this.allowsContentModifications}, colorValue: ${_this.colorValue})';
}


}

/// @nodoc
abstract mixin class $EventKitCalendarDtoCopyWith<$Res>  {
  factory $EventKitCalendarDtoCopyWith(EventKitCalendarDto value, $Res Function(EventKitCalendarDto) _then) = _$EventKitCalendarDtoCopyWithImpl;
@useResult
$Res call({
 String id, String title, String accountLabel, bool allowsContentModifications, int colorValue
});




}
/// @nodoc
class _$EventKitCalendarDtoCopyWithImpl<$Res>
    implements $EventKitCalendarDtoCopyWith<$Res> {
  _$EventKitCalendarDtoCopyWithImpl(this._self, this._then);

  final EventKitCalendarDto _self;
  final $Res Function(EventKitCalendarDto) _then;

/// Create a copy of EventKitCalendarDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? accountLabel = null,Object? allowsContentModifications = null,Object? colorValue = null,}) {
  return _then(EventKitCalendarDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,accountLabel: null == accountLabel ? _self.accountLabel : accountLabel // ignore: cast_nullable_to_non_nullable
as String,allowsContentModifications: null == allowsContentModifications ? _self.allowsContentModifications : allowsContentModifications // ignore: cast_nullable_to_non_nullable
as bool,colorValue: null == colorValue ? _self.colorValue : colorValue // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [EventKitCalendarDto].
extension EventKitCalendarDtoPatterns on EventKitCalendarDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EventKitCalendarDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EventKitCalendarDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EventKitCalendarDto value)  $default,){
final _that = this;
switch (_that) {
case _EventKitCalendarDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EventKitCalendarDto value)?  $default,){
final _that = this;
switch (_that) {
case _EventKitCalendarDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  String accountLabel,  bool allowsContentModifications,  int colorValue)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EventKitCalendarDto() when $default != null:
return $default(_that.id,_that.title,_that.accountLabel,_that.allowsContentModifications,_that.colorValue);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  String accountLabel,  bool allowsContentModifications,  int colorValue)  $default,) {final _that = this;
switch (_that) {
case _EventKitCalendarDto():
return $default(_that.id,_that.title,_that.accountLabel,_that.allowsContentModifications,_that.colorValue);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  String accountLabel,  bool allowsContentModifications,  int colorValue)?  $default,) {final _that = this;
switch (_that) {
case _EventKitCalendarDto() when $default != null:
return $default(_that.id,_that.title,_that.accountLabel,_that.allowsContentModifications,_that.colorValue);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EventKitCalendarDto implements EventKitCalendarDto {
  const _EventKitCalendarDto({required this.id, required this.title, this.accountLabel = '', required this.allowsContentModifications, required this.colorValue});
  factory _EventKitCalendarDto.fromJson(Map<String, dynamic> json) => _$EventKitCalendarDtoFromJson(json);

/// `EKCalendar.calendarIdentifier`.
@override final  String id;
@override final  String title;
/// `EKCalendar.source.title` (iCloud, Gmail, On My iPhone, ...).
@override@JsonKey() final  String accountLabel;
@override final  bool allowsContentModifications;
/// ARGB from the calendar's `cgColor`.
@override final  int colorValue;

/// Create a copy of EventKitCalendarDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EventKitCalendarDtoCopyWith<_EventKitCalendarDto> get copyWith => __$EventKitCalendarDtoCopyWithImpl<_EventKitCalendarDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EventKitCalendarDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _EventKitCalendarDto&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.accountLabel, accountLabel) || other.accountLabel == accountLabel)&&(identical(other.allowsContentModifications, allowsContentModifications) || other.allowsContentModifications == allowsContentModifications)&&(identical(other.colorValue, colorValue) || other.colorValue == colorValue));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title,accountLabel,allowsContentModifications,colorValue);
}

@override
String toString() {
    return 'EventKitCalendarDto(id: $id, title: $title, accountLabel: $accountLabel, allowsContentModifications: $allowsContentModifications, colorValue: $colorValue)';
}


}

/// @nodoc
abstract mixin class _$EventKitCalendarDtoCopyWith<$Res> implements $EventKitCalendarDtoCopyWith<$Res> {
  factory _$EventKitCalendarDtoCopyWith(_EventKitCalendarDto value, $Res Function(_EventKitCalendarDto) _then) = __$EventKitCalendarDtoCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String accountLabel, bool allowsContentModifications, int colorValue
});




}
/// @nodoc
class __$EventKitCalendarDtoCopyWithImpl<$Res>
    implements _$EventKitCalendarDtoCopyWith<$Res> {
  __$EventKitCalendarDtoCopyWithImpl(this._self, this._then);

  final _EventKitCalendarDto _self;
  final $Res Function(_EventKitCalendarDto) _then;

/// Create a copy of EventKitCalendarDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? accountLabel = null,Object? allowsContentModifications = null,Object? colorValue = null,}) {
  return _then(_EventKitCalendarDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,accountLabel: null == accountLabel ? _self.accountLabel : accountLabel // ignore: cast_nullable_to_non_nullable
as String,allowsContentModifications: null == allowsContentModifications ? _self.allowsContentModifications : allowsContentModifications // ignore: cast_nullable_to_non_nullable
as bool,colorValue: null == colorValue ? _self.colorValue : colorValue // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$EventKitEventDto {

/// `EKEvent.eventIdentifier`. Shared by every occurrence of a series.
 String get eventIdentifier; String get calendarId; String get title; String? get location;/// `EKStructuredLocation.geoLocation` of a Maps-picked place; the channel
/// sends both or neither, and only when valid.
 double? get latitude; double? get longitude; bool get isAllDay;/// True for a series occurrence or a detached one, so the id must carry
/// the occurrence start to stay unique.
 bool get isRecurring;/// This occurrence's `startDate` (UTC epoch ms).
 int get occurrenceStartMs; int? get startMs; int? get endMs; int? get startY; int? get startM; int? get startD; int? get endY; int? get endM; int? get endD;
/// Create a copy of EventKitEventDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EventKitEventDtoCopyWith<EventKitEventDto> get copyWith => _$EventKitEventDtoCopyWithImpl<EventKitEventDto>(this as EventKitEventDto, _$identity);

  /// Serializes this EventKitEventDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as EventKitEventDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EventKitEventDto&&(identical(other.eventIdentifier, _this.eventIdentifier) || other.eventIdentifier == _this.eventIdentifier)&&(identical(other.calendarId, _this.calendarId) || other.calendarId == _this.calendarId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.location, _this.location) || other.location == _this.location)&&(identical(other.latitude, _this.latitude) || other.latitude == _this.latitude)&&(identical(other.longitude, _this.longitude) || other.longitude == _this.longitude)&&(identical(other.isAllDay, _this.isAllDay) || other.isAllDay == _this.isAllDay)&&(identical(other.isRecurring, _this.isRecurring) || other.isRecurring == _this.isRecurring)&&(identical(other.occurrenceStartMs, _this.occurrenceStartMs) || other.occurrenceStartMs == _this.occurrenceStartMs)&&(identical(other.startMs, _this.startMs) || other.startMs == _this.startMs)&&(identical(other.endMs, _this.endMs) || other.endMs == _this.endMs)&&(identical(other.startY, _this.startY) || other.startY == _this.startY)&&(identical(other.startM, _this.startM) || other.startM == _this.startM)&&(identical(other.startD, _this.startD) || other.startD == _this.startD)&&(identical(other.endY, _this.endY) || other.endY == _this.endY)&&(identical(other.endM, _this.endM) || other.endM == _this.endM)&&(identical(other.endD, _this.endD) || other.endD == _this.endD));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as EventKitEventDto;
  return Object.hash(runtimeType,_this.eventIdentifier,_this.calendarId,_this.title,_this.location,_this.latitude,_this.longitude,_this.isAllDay,_this.isRecurring,_this.occurrenceStartMs,_this.startMs,_this.endMs,_this.startY,_this.startM,_this.startD,_this.endY,_this.endM,_this.endD);
}

@override
String toString() {
  final _this = this as EventKitEventDto;
  return 'EventKitEventDto(eventIdentifier: ${_this.eventIdentifier}, calendarId: ${_this.calendarId}, title: ${_this.title}, location: ${_this.location}, latitude: ${_this.latitude}, longitude: ${_this.longitude}, isAllDay: ${_this.isAllDay}, isRecurring: ${_this.isRecurring}, occurrenceStartMs: ${_this.occurrenceStartMs}, startMs: ${_this.startMs}, endMs: ${_this.endMs}, startY: ${_this.startY}, startM: ${_this.startM}, startD: ${_this.startD}, endY: ${_this.endY}, endM: ${_this.endM}, endD: ${_this.endD})';
}


}

/// @nodoc
abstract mixin class $EventKitEventDtoCopyWith<$Res>  {
  factory $EventKitEventDtoCopyWith(EventKitEventDto value, $Res Function(EventKitEventDto) _then) = _$EventKitEventDtoCopyWithImpl;
@useResult
$Res call({
 String eventIdentifier, String calendarId, String title, String? location, double? latitude, double? longitude, bool isAllDay, bool isRecurring, int occurrenceStartMs, int? startMs, int? endMs, int? startY, int? startM, int? startD, int? endY, int? endM, int? endD
});




}
/// @nodoc
class _$EventKitEventDtoCopyWithImpl<$Res>
    implements $EventKitEventDtoCopyWith<$Res> {
  _$EventKitEventDtoCopyWithImpl(this._self, this._then);

  final EventKitEventDto _self;
  final $Res Function(EventKitEventDto) _then;

/// Create a copy of EventKitEventDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? eventIdentifier = null,Object? calendarId = null,Object? title = null,Object? location = freezed,Object? latitude = freezed,Object? longitude = freezed,Object? isAllDay = null,Object? isRecurring = null,Object? occurrenceStartMs = null,Object? startMs = freezed,Object? endMs = freezed,Object? startY = freezed,Object? startM = freezed,Object? startD = freezed,Object? endY = freezed,Object? endM = freezed,Object? endD = freezed,}) {
  return _then(EventKitEventDto(
eventIdentifier: null == eventIdentifier ? _self.eventIdentifier : eventIdentifier // ignore: cast_nullable_to_non_nullable
as String,calendarId: null == calendarId ? _self.calendarId : calendarId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String?,latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double?,isAllDay: null == isAllDay ? _self.isAllDay : isAllDay // ignore: cast_nullable_to_non_nullable
as bool,isRecurring: null == isRecurring ? _self.isRecurring : isRecurring // ignore: cast_nullable_to_non_nullable
as bool,occurrenceStartMs: null == occurrenceStartMs ? _self.occurrenceStartMs : occurrenceStartMs // ignore: cast_nullable_to_non_nullable
as int,startMs: freezed == startMs ? _self.startMs : startMs // ignore: cast_nullable_to_non_nullable
as int?,endMs: freezed == endMs ? _self.endMs : endMs // ignore: cast_nullable_to_non_nullable
as int?,startY: freezed == startY ? _self.startY : startY // ignore: cast_nullable_to_non_nullable
as int?,startM: freezed == startM ? _self.startM : startM // ignore: cast_nullable_to_non_nullable
as int?,startD: freezed == startD ? _self.startD : startD // ignore: cast_nullable_to_non_nullable
as int?,endY: freezed == endY ? _self.endY : endY // ignore: cast_nullable_to_non_nullable
as int?,endM: freezed == endM ? _self.endM : endM // ignore: cast_nullable_to_non_nullable
as int?,endD: freezed == endD ? _self.endD : endD // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [EventKitEventDto].
extension EventKitEventDtoPatterns on EventKitEventDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EventKitEventDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EventKitEventDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EventKitEventDto value)  $default,){
final _that = this;
switch (_that) {
case _EventKitEventDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EventKitEventDto value)?  $default,){
final _that = this;
switch (_that) {
case _EventKitEventDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String eventIdentifier,  String calendarId,  String title,  String? location,  double? latitude,  double? longitude,  bool isAllDay,  bool isRecurring,  int occurrenceStartMs,  int? startMs,  int? endMs,  int? startY,  int? startM,  int? startD,  int? endY,  int? endM,  int? endD)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EventKitEventDto() when $default != null:
return $default(_that.eventIdentifier,_that.calendarId,_that.title,_that.location,_that.latitude,_that.longitude,_that.isAllDay,_that.isRecurring,_that.occurrenceStartMs,_that.startMs,_that.endMs,_that.startY,_that.startM,_that.startD,_that.endY,_that.endM,_that.endD);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String eventIdentifier,  String calendarId,  String title,  String? location,  double? latitude,  double? longitude,  bool isAllDay,  bool isRecurring,  int occurrenceStartMs,  int? startMs,  int? endMs,  int? startY,  int? startM,  int? startD,  int? endY,  int? endM,  int? endD)  $default,) {final _that = this;
switch (_that) {
case _EventKitEventDto():
return $default(_that.eventIdentifier,_that.calendarId,_that.title,_that.location,_that.latitude,_that.longitude,_that.isAllDay,_that.isRecurring,_that.occurrenceStartMs,_that.startMs,_that.endMs,_that.startY,_that.startM,_that.startD,_that.endY,_that.endM,_that.endD);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String eventIdentifier,  String calendarId,  String title,  String? location,  double? latitude,  double? longitude,  bool isAllDay,  bool isRecurring,  int occurrenceStartMs,  int? startMs,  int? endMs,  int? startY,  int? startM,  int? startD,  int? endY,  int? endM,  int? endD)?  $default,) {final _that = this;
switch (_that) {
case _EventKitEventDto() when $default != null:
return $default(_that.eventIdentifier,_that.calendarId,_that.title,_that.location,_that.latitude,_that.longitude,_that.isAllDay,_that.isRecurring,_that.occurrenceStartMs,_that.startMs,_that.endMs,_that.startY,_that.startM,_that.startD,_that.endY,_that.endM,_that.endD);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EventKitEventDto implements EventKitEventDto {
  const _EventKitEventDto({required this.eventIdentifier, required this.calendarId, this.title = '', this.location, this.latitude, this.longitude, required this.isAllDay, this.isRecurring = false, required this.occurrenceStartMs, this.startMs, this.endMs, this.startY, this.startM, this.startD, this.endY, this.endM, this.endD});
  factory _EventKitEventDto.fromJson(Map<String, dynamic> json) => _$EventKitEventDtoFromJson(json);

/// `EKEvent.eventIdentifier`. Shared by every occurrence of a series.
@override final  String eventIdentifier;
@override final  String calendarId;
@override@JsonKey() final  String title;
@override final  String? location;
/// `EKStructuredLocation.geoLocation` of a Maps-picked place; the channel
/// sends both or neither, and only when valid.
@override final  double? latitude;
@override final  double? longitude;
@override final  bool isAllDay;
/// True for a series occurrence or a detached one, so the id must carry
/// the occurrence start to stay unique.
@override@JsonKey() final  bool isRecurring;
/// This occurrence's `startDate` (UTC epoch ms).
@override final  int occurrenceStartMs;
@override final  int? startMs;
@override final  int? endMs;
@override final  int? startY;
@override final  int? startM;
@override final  int? startD;
@override final  int? endY;
@override final  int? endM;
@override final  int? endD;

/// Create a copy of EventKitEventDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EventKitEventDtoCopyWith<_EventKitEventDto> get copyWith => __$EventKitEventDtoCopyWithImpl<_EventKitEventDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EventKitEventDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _EventKitEventDto&&(identical(other.eventIdentifier, eventIdentifier) || other.eventIdentifier == eventIdentifier)&&(identical(other.calendarId, calendarId) || other.calendarId == calendarId)&&(identical(other.title, title) || other.title == title)&&(identical(other.location, location) || other.location == location)&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude)&&(identical(other.isAllDay, isAllDay) || other.isAllDay == isAllDay)&&(identical(other.isRecurring, isRecurring) || other.isRecurring == isRecurring)&&(identical(other.occurrenceStartMs, occurrenceStartMs) || other.occurrenceStartMs == occurrenceStartMs)&&(identical(other.startMs, startMs) || other.startMs == startMs)&&(identical(other.endMs, endMs) || other.endMs == endMs)&&(identical(other.startY, startY) || other.startY == startY)&&(identical(other.startM, startM) || other.startM == startM)&&(identical(other.startD, startD) || other.startD == startD)&&(identical(other.endY, endY) || other.endY == endY)&&(identical(other.endM, endM) || other.endM == endM)&&(identical(other.endD, endD) || other.endD == endD));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,eventIdentifier,calendarId,title,location,latitude,longitude,isAllDay,isRecurring,occurrenceStartMs,startMs,endMs,startY,startM,startD,endY,endM,endD);
}

@override
String toString() {
    return 'EventKitEventDto(eventIdentifier: $eventIdentifier, calendarId: $calendarId, title: $title, location: $location, latitude: $latitude, longitude: $longitude, isAllDay: $isAllDay, isRecurring: $isRecurring, occurrenceStartMs: $occurrenceStartMs, startMs: $startMs, endMs: $endMs, startY: $startY, startM: $startM, startD: $startD, endY: $endY, endM: $endM, endD: $endD)';
}


}

/// @nodoc
abstract mixin class _$EventKitEventDtoCopyWith<$Res> implements $EventKitEventDtoCopyWith<$Res> {
  factory _$EventKitEventDtoCopyWith(_EventKitEventDto value, $Res Function(_EventKitEventDto) _then) = __$EventKitEventDtoCopyWithImpl;
@override @useResult
$Res call({
 String eventIdentifier, String calendarId, String title, String? location, double? latitude, double? longitude, bool isAllDay, bool isRecurring, int occurrenceStartMs, int? startMs, int? endMs, int? startY, int? startM, int? startD, int? endY, int? endM, int? endD
});




}
/// @nodoc
class __$EventKitEventDtoCopyWithImpl<$Res>
    implements _$EventKitEventDtoCopyWith<$Res> {
  __$EventKitEventDtoCopyWithImpl(this._self, this._then);

  final _EventKitEventDto _self;
  final $Res Function(_EventKitEventDto) _then;

/// Create a copy of EventKitEventDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? eventIdentifier = null,Object? calendarId = null,Object? title = null,Object? location = freezed,Object? latitude = freezed,Object? longitude = freezed,Object? isAllDay = null,Object? isRecurring = null,Object? occurrenceStartMs = null,Object? startMs = freezed,Object? endMs = freezed,Object? startY = freezed,Object? startM = freezed,Object? startD = freezed,Object? endY = freezed,Object? endM = freezed,Object? endD = freezed,}) {
  return _then(_EventKitEventDto(
eventIdentifier: null == eventIdentifier ? _self.eventIdentifier : eventIdentifier // ignore: cast_nullable_to_non_nullable
as String,calendarId: null == calendarId ? _self.calendarId : calendarId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String?,latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double?,isAllDay: null == isAllDay ? _self.isAllDay : isAllDay // ignore: cast_nullable_to_non_nullable
as bool,isRecurring: null == isRecurring ? _self.isRecurring : isRecurring // ignore: cast_nullable_to_non_nullable
as bool,occurrenceStartMs: null == occurrenceStartMs ? _self.occurrenceStartMs : occurrenceStartMs // ignore: cast_nullable_to_non_nullable
as int,startMs: freezed == startMs ? _self.startMs : startMs // ignore: cast_nullable_to_non_nullable
as int?,endMs: freezed == endMs ? _self.endMs : endMs // ignore: cast_nullable_to_non_nullable
as int?,startY: freezed == startY ? _self.startY : startY // ignore: cast_nullable_to_non_nullable
as int?,startM: freezed == startM ? _self.startM : startM // ignore: cast_nullable_to_non_nullable
as int?,startD: freezed == startD ? _self.startD : startD // ignore: cast_nullable_to_non_nullable
as int?,endY: freezed == endY ? _self.endY : endY // ignore: cast_nullable_to_non_nullable
as int?,endM: freezed == endM ? _self.endM : endM // ignore: cast_nullable_to_non_nullable
as int?,endD: freezed == endD ? _self.endD : endD // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$EventKitEventInput {

 String? get eventIdentifier;/// The occurrence being edited (UTC epoch ms), for recurring events.
 int? get occurrenceStartMs; String get calendarId; String get title; String? get location; bool get isAllDay; int? get startMs; int? get endMs; int? get startY; int? get startM; int? get startD; int? get endY; int? get endM; int? get endD;
/// Create a copy of EventKitEventInput
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EventKitEventInputCopyWith<EventKitEventInput> get copyWith => _$EventKitEventInputCopyWithImpl<EventKitEventInput>(this as EventKitEventInput, _$identity);

  /// Serializes this EventKitEventInput to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as EventKitEventInput;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EventKitEventInput&&(identical(other.eventIdentifier, _this.eventIdentifier) || other.eventIdentifier == _this.eventIdentifier)&&(identical(other.occurrenceStartMs, _this.occurrenceStartMs) || other.occurrenceStartMs == _this.occurrenceStartMs)&&(identical(other.calendarId, _this.calendarId) || other.calendarId == _this.calendarId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.location, _this.location) || other.location == _this.location)&&(identical(other.isAllDay, _this.isAllDay) || other.isAllDay == _this.isAllDay)&&(identical(other.startMs, _this.startMs) || other.startMs == _this.startMs)&&(identical(other.endMs, _this.endMs) || other.endMs == _this.endMs)&&(identical(other.startY, _this.startY) || other.startY == _this.startY)&&(identical(other.startM, _this.startM) || other.startM == _this.startM)&&(identical(other.startD, _this.startD) || other.startD == _this.startD)&&(identical(other.endY, _this.endY) || other.endY == _this.endY)&&(identical(other.endM, _this.endM) || other.endM == _this.endM)&&(identical(other.endD, _this.endD) || other.endD == _this.endD));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as EventKitEventInput;
  return Object.hash(runtimeType,_this.eventIdentifier,_this.occurrenceStartMs,_this.calendarId,_this.title,_this.location,_this.isAllDay,_this.startMs,_this.endMs,_this.startY,_this.startM,_this.startD,_this.endY,_this.endM,_this.endD);
}

@override
String toString() {
  final _this = this as EventKitEventInput;
  return 'EventKitEventInput(eventIdentifier: ${_this.eventIdentifier}, occurrenceStartMs: ${_this.occurrenceStartMs}, calendarId: ${_this.calendarId}, title: ${_this.title}, location: ${_this.location}, isAllDay: ${_this.isAllDay}, startMs: ${_this.startMs}, endMs: ${_this.endMs}, startY: ${_this.startY}, startM: ${_this.startM}, startD: ${_this.startD}, endY: ${_this.endY}, endM: ${_this.endM}, endD: ${_this.endD})';
}


}

/// @nodoc
abstract mixin class $EventKitEventInputCopyWith<$Res>  {
  factory $EventKitEventInputCopyWith(EventKitEventInput value, $Res Function(EventKitEventInput) _then) = _$EventKitEventInputCopyWithImpl;
@useResult
$Res call({
 String? eventIdentifier, int? occurrenceStartMs, String calendarId, String title, String? location, bool isAllDay, int? startMs, int? endMs, int? startY, int? startM, int? startD, int? endY, int? endM, int? endD
});




}
/// @nodoc
class _$EventKitEventInputCopyWithImpl<$Res>
    implements $EventKitEventInputCopyWith<$Res> {
  _$EventKitEventInputCopyWithImpl(this._self, this._then);

  final EventKitEventInput _self;
  final $Res Function(EventKitEventInput) _then;

/// Create a copy of EventKitEventInput
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? eventIdentifier = freezed,Object? occurrenceStartMs = freezed,Object? calendarId = null,Object? title = null,Object? location = freezed,Object? isAllDay = null,Object? startMs = freezed,Object? endMs = freezed,Object? startY = freezed,Object? startM = freezed,Object? startD = freezed,Object? endY = freezed,Object? endM = freezed,Object? endD = freezed,}) {
  return _then(EventKitEventInput(
eventIdentifier: freezed == eventIdentifier ? _self.eventIdentifier : eventIdentifier // ignore: cast_nullable_to_non_nullable
as String?,occurrenceStartMs: freezed == occurrenceStartMs ? _self.occurrenceStartMs : occurrenceStartMs // ignore: cast_nullable_to_non_nullable
as int?,calendarId: null == calendarId ? _self.calendarId : calendarId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String?,isAllDay: null == isAllDay ? _self.isAllDay : isAllDay // ignore: cast_nullable_to_non_nullable
as bool,startMs: freezed == startMs ? _self.startMs : startMs // ignore: cast_nullable_to_non_nullable
as int?,endMs: freezed == endMs ? _self.endMs : endMs // ignore: cast_nullable_to_non_nullable
as int?,startY: freezed == startY ? _self.startY : startY // ignore: cast_nullable_to_non_nullable
as int?,startM: freezed == startM ? _self.startM : startM // ignore: cast_nullable_to_non_nullable
as int?,startD: freezed == startD ? _self.startD : startD // ignore: cast_nullable_to_non_nullable
as int?,endY: freezed == endY ? _self.endY : endY // ignore: cast_nullable_to_non_nullable
as int?,endM: freezed == endM ? _self.endM : endM // ignore: cast_nullable_to_non_nullable
as int?,endD: freezed == endD ? _self.endD : endD // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [EventKitEventInput].
extension EventKitEventInputPatterns on EventKitEventInput {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EventKitEventInput value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EventKitEventInput() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EventKitEventInput value)  $default,){
final _that = this;
switch (_that) {
case _EventKitEventInput():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EventKitEventInput value)?  $default,){
final _that = this;
switch (_that) {
case _EventKitEventInput() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? eventIdentifier,  int? occurrenceStartMs,  String calendarId,  String title,  String? location,  bool isAllDay,  int? startMs,  int? endMs,  int? startY,  int? startM,  int? startD,  int? endY,  int? endM,  int? endD)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EventKitEventInput() when $default != null:
return $default(_that.eventIdentifier,_that.occurrenceStartMs,_that.calendarId,_that.title,_that.location,_that.isAllDay,_that.startMs,_that.endMs,_that.startY,_that.startM,_that.startD,_that.endY,_that.endM,_that.endD);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? eventIdentifier,  int? occurrenceStartMs,  String calendarId,  String title,  String? location,  bool isAllDay,  int? startMs,  int? endMs,  int? startY,  int? startM,  int? startD,  int? endY,  int? endM,  int? endD)  $default,) {final _that = this;
switch (_that) {
case _EventKitEventInput():
return $default(_that.eventIdentifier,_that.occurrenceStartMs,_that.calendarId,_that.title,_that.location,_that.isAllDay,_that.startMs,_that.endMs,_that.startY,_that.startM,_that.startD,_that.endY,_that.endM,_that.endD);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? eventIdentifier,  int? occurrenceStartMs,  String calendarId,  String title,  String? location,  bool isAllDay,  int? startMs,  int? endMs,  int? startY,  int? startM,  int? startD,  int? endY,  int? endM,  int? endD)?  $default,) {final _that = this;
switch (_that) {
case _EventKitEventInput() when $default != null:
return $default(_that.eventIdentifier,_that.occurrenceStartMs,_that.calendarId,_that.title,_that.location,_that.isAllDay,_that.startMs,_that.endMs,_that.startY,_that.startM,_that.startD,_that.endY,_that.endM,_that.endD);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EventKitEventInput implements EventKitEventInput {
  const _EventKitEventInput({this.eventIdentifier, this.occurrenceStartMs, required this.calendarId, required this.title, this.location, required this.isAllDay, this.startMs, this.endMs, this.startY, this.startM, this.startD, this.endY, this.endM, this.endD});
  factory _EventKitEventInput.fromJson(Map<String, dynamic> json) => _$EventKitEventInputFromJson(json);

@override final  String? eventIdentifier;
/// The occurrence being edited (UTC epoch ms), for recurring events.
@override final  int? occurrenceStartMs;
@override final  String calendarId;
@override final  String title;
@override final  String? location;
@override final  bool isAllDay;
@override final  int? startMs;
@override final  int? endMs;
@override final  int? startY;
@override final  int? startM;
@override final  int? startD;
@override final  int? endY;
@override final  int? endM;
@override final  int? endD;

/// Create a copy of EventKitEventInput
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EventKitEventInputCopyWith<_EventKitEventInput> get copyWith => __$EventKitEventInputCopyWithImpl<_EventKitEventInput>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EventKitEventInputToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _EventKitEventInput&&(identical(other.eventIdentifier, eventIdentifier) || other.eventIdentifier == eventIdentifier)&&(identical(other.occurrenceStartMs, occurrenceStartMs) || other.occurrenceStartMs == occurrenceStartMs)&&(identical(other.calendarId, calendarId) || other.calendarId == calendarId)&&(identical(other.title, title) || other.title == title)&&(identical(other.location, location) || other.location == location)&&(identical(other.isAllDay, isAllDay) || other.isAllDay == isAllDay)&&(identical(other.startMs, startMs) || other.startMs == startMs)&&(identical(other.endMs, endMs) || other.endMs == endMs)&&(identical(other.startY, startY) || other.startY == startY)&&(identical(other.startM, startM) || other.startM == startM)&&(identical(other.startD, startD) || other.startD == startD)&&(identical(other.endY, endY) || other.endY == endY)&&(identical(other.endM, endM) || other.endM == endM)&&(identical(other.endD, endD) || other.endD == endD));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,eventIdentifier,occurrenceStartMs,calendarId,title,location,isAllDay,startMs,endMs,startY,startM,startD,endY,endM,endD);
}

@override
String toString() {
    return 'EventKitEventInput(eventIdentifier: $eventIdentifier, occurrenceStartMs: $occurrenceStartMs, calendarId: $calendarId, title: $title, location: $location, isAllDay: $isAllDay, startMs: $startMs, endMs: $endMs, startY: $startY, startM: $startM, startD: $startD, endY: $endY, endM: $endM, endD: $endD)';
}


}

/// @nodoc
abstract mixin class _$EventKitEventInputCopyWith<$Res> implements $EventKitEventInputCopyWith<$Res> {
  factory _$EventKitEventInputCopyWith(_EventKitEventInput value, $Res Function(_EventKitEventInput) _then) = __$EventKitEventInputCopyWithImpl;
@override @useResult
$Res call({
 String? eventIdentifier, int? occurrenceStartMs, String calendarId, String title, String? location, bool isAllDay, int? startMs, int? endMs, int? startY, int? startM, int? startD, int? endY, int? endM, int? endD
});




}
/// @nodoc
class __$EventKitEventInputCopyWithImpl<$Res>
    implements _$EventKitEventInputCopyWith<$Res> {
  __$EventKitEventInputCopyWithImpl(this._self, this._then);

  final _EventKitEventInput _self;
  final $Res Function(_EventKitEventInput) _then;

/// Create a copy of EventKitEventInput
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? eventIdentifier = freezed,Object? occurrenceStartMs = freezed,Object? calendarId = null,Object? title = null,Object? location = freezed,Object? isAllDay = null,Object? startMs = freezed,Object? endMs = freezed,Object? startY = freezed,Object? startM = freezed,Object? startD = freezed,Object? endY = freezed,Object? endM = freezed,Object? endD = freezed,}) {
  return _then(_EventKitEventInput(
eventIdentifier: freezed == eventIdentifier ? _self.eventIdentifier : eventIdentifier // ignore: cast_nullable_to_non_nullable
as String?,occurrenceStartMs: freezed == occurrenceStartMs ? _self.occurrenceStartMs : occurrenceStartMs // ignore: cast_nullable_to_non_nullable
as int?,calendarId: null == calendarId ? _self.calendarId : calendarId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String?,isAllDay: null == isAllDay ? _self.isAllDay : isAllDay // ignore: cast_nullable_to_non_nullable
as bool,startMs: freezed == startMs ? _self.startMs : startMs // ignore: cast_nullable_to_non_nullable
as int?,endMs: freezed == endMs ? _self.endMs : endMs // ignore: cast_nullable_to_non_nullable
as int?,startY: freezed == startY ? _self.startY : startY // ignore: cast_nullable_to_non_nullable
as int?,startM: freezed == startM ? _self.startM : startM // ignore: cast_nullable_to_non_nullable
as int?,startD: freezed == startD ? _self.startD : startD // ignore: cast_nullable_to_non_nullable
as int?,endY: freezed == endY ? _self.endY : endY // ignore: cast_nullable_to_non_nullable
as int?,endM: freezed == endM ? _self.endM : endM // ignore: cast_nullable_to_non_nullable
as int?,endD: freezed == endD ? _self.endD : endD // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
