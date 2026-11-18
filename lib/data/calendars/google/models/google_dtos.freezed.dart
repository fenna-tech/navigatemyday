// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'google_dtos.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$GoogleEventTimeDto {

 String? get date; String? get dateTime;
/// Create a copy of GoogleEventTimeDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GoogleEventTimeDtoCopyWith<GoogleEventTimeDto> get copyWith => _$GoogleEventTimeDtoCopyWithImpl<GoogleEventTimeDto>(this as GoogleEventTimeDto, _$identity);

  /// Serializes this GoogleEventTimeDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GoogleEventTimeDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GoogleEventTimeDto&&(identical(other.date, _this.date) || other.date == _this.date)&&(identical(other.dateTime, _this.dateTime) || other.dateTime == _this.dateTime));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GoogleEventTimeDto;
  return Object.hash(runtimeType,_this.date,_this.dateTime);
}

@override
String toString() {
  final _this = this as GoogleEventTimeDto;
  return 'GoogleEventTimeDto(date: ${_this.date}, dateTime: ${_this.dateTime})';
}


}

/// @nodoc
abstract mixin class $GoogleEventTimeDtoCopyWith<$Res>  {
  factory $GoogleEventTimeDtoCopyWith(GoogleEventTimeDto value, $Res Function(GoogleEventTimeDto) _then) = _$GoogleEventTimeDtoCopyWithImpl;
@useResult
$Res call({
 String? date, String? dateTime
});




}
/// @nodoc
class _$GoogleEventTimeDtoCopyWithImpl<$Res>
    implements $GoogleEventTimeDtoCopyWith<$Res> {
  _$GoogleEventTimeDtoCopyWithImpl(this._self, this._then);

  final GoogleEventTimeDto _self;
  final $Res Function(GoogleEventTimeDto) _then;

/// Create a copy of GoogleEventTimeDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? date = freezed,Object? dateTime = freezed,}) {
  return _then(GoogleEventTimeDto(
date: freezed == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as String?,dateTime: freezed == dateTime ? _self.dateTime : dateTime // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [GoogleEventTimeDto].
extension GoogleEventTimeDtoPatterns on GoogleEventTimeDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GoogleEventTimeDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GoogleEventTimeDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GoogleEventTimeDto value)  $default,){
final _that = this;
switch (_that) {
case _GoogleEventTimeDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GoogleEventTimeDto value)?  $default,){
final _that = this;
switch (_that) {
case _GoogleEventTimeDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? date,  String? dateTime)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GoogleEventTimeDto() when $default != null:
return $default(_that.date,_that.dateTime);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? date,  String? dateTime)  $default,) {final _that = this;
switch (_that) {
case _GoogleEventTimeDto():
return $default(_that.date,_that.dateTime);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? date,  String? dateTime)?  $default,) {final _that = this;
switch (_that) {
case _GoogleEventTimeDto() when $default != null:
return $default(_that.date,_that.dateTime);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GoogleEventTimeDto implements GoogleEventTimeDto {
  const _GoogleEventTimeDto({this.date, this.dateTime});
  factory _GoogleEventTimeDto.fromJson(Map<String, dynamic> json) => _$GoogleEventTimeDtoFromJson(json);

@override final  String? date;
@override final  String? dateTime;

/// Create a copy of GoogleEventTimeDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GoogleEventTimeDtoCopyWith<_GoogleEventTimeDto> get copyWith => __$GoogleEventTimeDtoCopyWithImpl<_GoogleEventTimeDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GoogleEventTimeDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GoogleEventTimeDto&&(identical(other.date, date) || other.date == date)&&(identical(other.dateTime, dateTime) || other.dateTime == dateTime));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,date,dateTime);
}

@override
String toString() {
    return 'GoogleEventTimeDto(date: $date, dateTime: $dateTime)';
}


}

/// @nodoc
abstract mixin class _$GoogleEventTimeDtoCopyWith<$Res> implements $GoogleEventTimeDtoCopyWith<$Res> {
  factory _$GoogleEventTimeDtoCopyWith(_GoogleEventTimeDto value, $Res Function(_GoogleEventTimeDto) _then) = __$GoogleEventTimeDtoCopyWithImpl;
@override @useResult
$Res call({
 String? date, String? dateTime
});




}
/// @nodoc
class __$GoogleEventTimeDtoCopyWithImpl<$Res>
    implements _$GoogleEventTimeDtoCopyWith<$Res> {
  __$GoogleEventTimeDtoCopyWithImpl(this._self, this._then);

  final _GoogleEventTimeDto _self;
  final $Res Function(_GoogleEventTimeDto) _then;

/// Create a copy of GoogleEventTimeDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? date = freezed,Object? dateTime = freezed,}) {
  return _then(_GoogleEventTimeDto(
date: freezed == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as String?,dateTime: freezed == dateTime ? _self.dateTime : dateTime // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$GoogleEventDto {

 String? get id;/// `confirmed`, `tentative` or `cancelled`.
 String? get status; String? get summary; String? get location; GoogleEventTimeDto? get start; GoogleEventTimeDto? get end;
/// Create a copy of GoogleEventDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GoogleEventDtoCopyWith<GoogleEventDto> get copyWith => _$GoogleEventDtoCopyWithImpl<GoogleEventDto>(this as GoogleEventDto, _$identity);

  /// Serializes this GoogleEventDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GoogleEventDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GoogleEventDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.summary, _this.summary) || other.summary == _this.summary)&&(identical(other.location, _this.location) || other.location == _this.location)&&(identical(other.start, _this.start) || other.start == _this.start)&&(identical(other.end, _this.end) || other.end == _this.end));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GoogleEventDto;
  return Object.hash(runtimeType,_this.id,_this.status,_this.summary,_this.location,_this.start,_this.end);
}

@override
String toString() {
  final _this = this as GoogleEventDto;
  return 'GoogleEventDto(id: ${_this.id}, status: ${_this.status}, summary: ${_this.summary}, location: ${_this.location}, start: ${_this.start}, end: ${_this.end})';
}


}

/// @nodoc
abstract mixin class $GoogleEventDtoCopyWith<$Res>  {
  factory $GoogleEventDtoCopyWith(GoogleEventDto value, $Res Function(GoogleEventDto) _then) = _$GoogleEventDtoCopyWithImpl;
@useResult
$Res call({
 String? id, String? status, String? summary, String? location, GoogleEventTimeDto? start, GoogleEventTimeDto? end
});


$GoogleEventTimeDtoCopyWith<$Res>? get start;$GoogleEventTimeDtoCopyWith<$Res>? get end;

}
/// @nodoc
class _$GoogleEventDtoCopyWithImpl<$Res>
    implements $GoogleEventDtoCopyWith<$Res> {
  _$GoogleEventDtoCopyWithImpl(this._self, this._then);

  final GoogleEventDto _self;
  final $Res Function(GoogleEventDto) _then;

/// Create a copy of GoogleEventDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? status = freezed,Object? summary = freezed,Object? location = freezed,Object? start = freezed,Object? end = freezed,}) {
  return _then(GoogleEventDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String?,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String?,start: freezed == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as GoogleEventTimeDto?,end: freezed == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as GoogleEventTimeDto?,
  ));
}
/// Create a copy of GoogleEventDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GoogleEventTimeDtoCopyWith<$Res>? get start {
    if (_self.start == null) {
    return null;
  }

  return $GoogleEventTimeDtoCopyWith<$Res>(_self.start!, (value) {
    return _then(_self.copyWith(start: value));
  });
}/// Create a copy of GoogleEventDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GoogleEventTimeDtoCopyWith<$Res>? get end {
    if (_self.end == null) {
    return null;
  }

  return $GoogleEventTimeDtoCopyWith<$Res>(_self.end!, (value) {
    return _then(_self.copyWith(end: value));
  });
}
}


/// Adds pattern-matching-related methods to [GoogleEventDto].
extension GoogleEventDtoPatterns on GoogleEventDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GoogleEventDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GoogleEventDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GoogleEventDto value)  $default,){
final _that = this;
switch (_that) {
case _GoogleEventDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GoogleEventDto value)?  $default,){
final _that = this;
switch (_that) {
case _GoogleEventDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? id,  String? status,  String? summary,  String? location,  GoogleEventTimeDto? start,  GoogleEventTimeDto? end)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GoogleEventDto() when $default != null:
return $default(_that.id,_that.status,_that.summary,_that.location,_that.start,_that.end);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? id,  String? status,  String? summary,  String? location,  GoogleEventTimeDto? start,  GoogleEventTimeDto? end)  $default,) {final _that = this;
switch (_that) {
case _GoogleEventDto():
return $default(_that.id,_that.status,_that.summary,_that.location,_that.start,_that.end);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? id,  String? status,  String? summary,  String? location,  GoogleEventTimeDto? start,  GoogleEventTimeDto? end)?  $default,) {final _that = this;
switch (_that) {
case _GoogleEventDto() when $default != null:
return $default(_that.id,_that.status,_that.summary,_that.location,_that.start,_that.end);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GoogleEventDto implements GoogleEventDto {
  const _GoogleEventDto({this.id, this.status, this.summary, this.location, this.start, this.end});
  factory _GoogleEventDto.fromJson(Map<String, dynamic> json) => _$GoogleEventDtoFromJson(json);

@override final  String? id;
/// `confirmed`, `tentative` or `cancelled`.
@override final  String? status;
@override final  String? summary;
@override final  String? location;
@override final  GoogleEventTimeDto? start;
@override final  GoogleEventTimeDto? end;

/// Create a copy of GoogleEventDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GoogleEventDtoCopyWith<_GoogleEventDto> get copyWith => __$GoogleEventDtoCopyWithImpl<_GoogleEventDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GoogleEventDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GoogleEventDto&&(identical(other.id, id) || other.id == id)&&(identical(other.status, status) || other.status == status)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.location, location) || other.location == location)&&(identical(other.start, start) || other.start == start)&&(identical(other.end, end) || other.end == end));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,status,summary,location,start,end);
}

@override
String toString() {
    return 'GoogleEventDto(id: $id, status: $status, summary: $summary, location: $location, start: $start, end: $end)';
}


}

/// @nodoc
abstract mixin class _$GoogleEventDtoCopyWith<$Res> implements $GoogleEventDtoCopyWith<$Res> {
  factory _$GoogleEventDtoCopyWith(_GoogleEventDto value, $Res Function(_GoogleEventDto) _then) = __$GoogleEventDtoCopyWithImpl;
@override @useResult
$Res call({
 String? id, String? status, String? summary, String? location, GoogleEventTimeDto? start, GoogleEventTimeDto? end
});


@override $GoogleEventTimeDtoCopyWith<$Res>? get start;@override $GoogleEventTimeDtoCopyWith<$Res>? get end;

}
/// @nodoc
class __$GoogleEventDtoCopyWithImpl<$Res>
    implements _$GoogleEventDtoCopyWith<$Res> {
  __$GoogleEventDtoCopyWithImpl(this._self, this._then);

  final _GoogleEventDto _self;
  final $Res Function(_GoogleEventDto) _then;

/// Create a copy of GoogleEventDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? status = freezed,Object? summary = freezed,Object? location = freezed,Object? start = freezed,Object? end = freezed,}) {
  return _then(_GoogleEventDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String?,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String?,start: freezed == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as GoogleEventTimeDto?,end: freezed == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as GoogleEventTimeDto?,
  ));
}

/// Create a copy of GoogleEventDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GoogleEventTimeDtoCopyWith<$Res>? get start {
    if (_self.start == null) {
    return null;
  }

  return $GoogleEventTimeDtoCopyWith<$Res>(_self.start!, (value) {
    return _then(_self.copyWith(start: value));
  });
}/// Create a copy of GoogleEventDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GoogleEventTimeDtoCopyWith<$Res>? get end {
    if (_self.end == null) {
    return null;
  }

  return $GoogleEventTimeDtoCopyWith<$Res>(_self.end!, (value) {
    return _then(_self.copyWith(end: value));
  });
}
}


/// @nodoc
mixin _$GoogleCalendarListEntryDto {

 String? get id; String? get summary;/// The user's own name for the calendar; wins over [summary].
 String? get summaryOverride;/// `#rrggbb`.
 String? get backgroundColor;/// `freeBusyReader`, `reader`, `writer` or `owner`.
 String? get accessRole; bool? get primary; bool? get deleted; bool? get hidden;
/// Create a copy of GoogleCalendarListEntryDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GoogleCalendarListEntryDtoCopyWith<GoogleCalendarListEntryDto> get copyWith => _$GoogleCalendarListEntryDtoCopyWithImpl<GoogleCalendarListEntryDto>(this as GoogleCalendarListEntryDto, _$identity);

  /// Serializes this GoogleCalendarListEntryDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GoogleCalendarListEntryDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GoogleCalendarListEntryDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.summary, _this.summary) || other.summary == _this.summary)&&(identical(other.summaryOverride, _this.summaryOverride) || other.summaryOverride == _this.summaryOverride)&&(identical(other.backgroundColor, _this.backgroundColor) || other.backgroundColor == _this.backgroundColor)&&(identical(other.accessRole, _this.accessRole) || other.accessRole == _this.accessRole)&&(identical(other.primary, _this.primary) || other.primary == _this.primary)&&(identical(other.deleted, _this.deleted) || other.deleted == _this.deleted)&&(identical(other.hidden, _this.hidden) || other.hidden == _this.hidden));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GoogleCalendarListEntryDto;
  return Object.hash(runtimeType,_this.id,_this.summary,_this.summaryOverride,_this.backgroundColor,_this.accessRole,_this.primary,_this.deleted,_this.hidden);
}

@override
String toString() {
  final _this = this as GoogleCalendarListEntryDto;
  return 'GoogleCalendarListEntryDto(id: ${_this.id}, summary: ${_this.summary}, summaryOverride: ${_this.summaryOverride}, backgroundColor: ${_this.backgroundColor}, accessRole: ${_this.accessRole}, primary: ${_this.primary}, deleted: ${_this.deleted}, hidden: ${_this.hidden})';
}


}

/// @nodoc
abstract mixin class $GoogleCalendarListEntryDtoCopyWith<$Res>  {
  factory $GoogleCalendarListEntryDtoCopyWith(GoogleCalendarListEntryDto value, $Res Function(GoogleCalendarListEntryDto) _then) = _$GoogleCalendarListEntryDtoCopyWithImpl;
@useResult
$Res call({
 String? id, String? summary, String? summaryOverride, String? backgroundColor, String? accessRole, bool? primary, bool? deleted, bool? hidden
});




}
/// @nodoc
class _$GoogleCalendarListEntryDtoCopyWithImpl<$Res>
    implements $GoogleCalendarListEntryDtoCopyWith<$Res> {
  _$GoogleCalendarListEntryDtoCopyWithImpl(this._self, this._then);

  final GoogleCalendarListEntryDto _self;
  final $Res Function(GoogleCalendarListEntryDto) _then;

/// Create a copy of GoogleCalendarListEntryDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? summary = freezed,Object? summaryOverride = freezed,Object? backgroundColor = freezed,Object? accessRole = freezed,Object? primary = freezed,Object? deleted = freezed,Object? hidden = freezed,}) {
  return _then(GoogleCalendarListEntryDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,summaryOverride: freezed == summaryOverride ? _self.summaryOverride : summaryOverride // ignore: cast_nullable_to_non_nullable
as String?,backgroundColor: freezed == backgroundColor ? _self.backgroundColor : backgroundColor // ignore: cast_nullable_to_non_nullable
as String?,accessRole: freezed == accessRole ? _self.accessRole : accessRole // ignore: cast_nullable_to_non_nullable
as String?,primary: freezed == primary ? _self.primary : primary // ignore: cast_nullable_to_non_nullable
as bool?,deleted: freezed == deleted ? _self.deleted : deleted // ignore: cast_nullable_to_non_nullable
as bool?,hidden: freezed == hidden ? _self.hidden : hidden // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [GoogleCalendarListEntryDto].
extension GoogleCalendarListEntryDtoPatterns on GoogleCalendarListEntryDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GoogleCalendarListEntryDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GoogleCalendarListEntryDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GoogleCalendarListEntryDto value)  $default,){
final _that = this;
switch (_that) {
case _GoogleCalendarListEntryDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GoogleCalendarListEntryDto value)?  $default,){
final _that = this;
switch (_that) {
case _GoogleCalendarListEntryDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? id,  String? summary,  String? summaryOverride,  String? backgroundColor,  String? accessRole,  bool? primary,  bool? deleted,  bool? hidden)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GoogleCalendarListEntryDto() when $default != null:
return $default(_that.id,_that.summary,_that.summaryOverride,_that.backgroundColor,_that.accessRole,_that.primary,_that.deleted,_that.hidden);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? id,  String? summary,  String? summaryOverride,  String? backgroundColor,  String? accessRole,  bool? primary,  bool? deleted,  bool? hidden)  $default,) {final _that = this;
switch (_that) {
case _GoogleCalendarListEntryDto():
return $default(_that.id,_that.summary,_that.summaryOverride,_that.backgroundColor,_that.accessRole,_that.primary,_that.deleted,_that.hidden);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? id,  String? summary,  String? summaryOverride,  String? backgroundColor,  String? accessRole,  bool? primary,  bool? deleted,  bool? hidden)?  $default,) {final _that = this;
switch (_that) {
case _GoogleCalendarListEntryDto() when $default != null:
return $default(_that.id,_that.summary,_that.summaryOverride,_that.backgroundColor,_that.accessRole,_that.primary,_that.deleted,_that.hidden);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GoogleCalendarListEntryDto implements GoogleCalendarListEntryDto {
  const _GoogleCalendarListEntryDto({this.id, this.summary, this.summaryOverride, this.backgroundColor, this.accessRole, this.primary, this.deleted, this.hidden});
  factory _GoogleCalendarListEntryDto.fromJson(Map<String, dynamic> json) => _$GoogleCalendarListEntryDtoFromJson(json);

@override final  String? id;
@override final  String? summary;
/// The user's own name for the calendar; wins over [summary].
@override final  String? summaryOverride;
/// `#rrggbb`.
@override final  String? backgroundColor;
/// `freeBusyReader`, `reader`, `writer` or `owner`.
@override final  String? accessRole;
@override final  bool? primary;
@override final  bool? deleted;
@override final  bool? hidden;

/// Create a copy of GoogleCalendarListEntryDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GoogleCalendarListEntryDtoCopyWith<_GoogleCalendarListEntryDto> get copyWith => __$GoogleCalendarListEntryDtoCopyWithImpl<_GoogleCalendarListEntryDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GoogleCalendarListEntryDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GoogleCalendarListEntryDto&&(identical(other.id, id) || other.id == id)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.summaryOverride, summaryOverride) || other.summaryOverride == summaryOverride)&&(identical(other.backgroundColor, backgroundColor) || other.backgroundColor == backgroundColor)&&(identical(other.accessRole, accessRole) || other.accessRole == accessRole)&&(identical(other.primary, primary) || other.primary == primary)&&(identical(other.deleted, deleted) || other.deleted == deleted)&&(identical(other.hidden, hidden) || other.hidden == hidden));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,summary,summaryOverride,backgroundColor,accessRole,primary,deleted,hidden);
}

@override
String toString() {
    return 'GoogleCalendarListEntryDto(id: $id, summary: $summary, summaryOverride: $summaryOverride, backgroundColor: $backgroundColor, accessRole: $accessRole, primary: $primary, deleted: $deleted, hidden: $hidden)';
}


}

/// @nodoc
abstract mixin class _$GoogleCalendarListEntryDtoCopyWith<$Res> implements $GoogleCalendarListEntryDtoCopyWith<$Res> {
  factory _$GoogleCalendarListEntryDtoCopyWith(_GoogleCalendarListEntryDto value, $Res Function(_GoogleCalendarListEntryDto) _then) = __$GoogleCalendarListEntryDtoCopyWithImpl;
@override @useResult
$Res call({
 String? id, String? summary, String? summaryOverride, String? backgroundColor, String? accessRole, bool? primary, bool? deleted, bool? hidden
});




}
/// @nodoc
class __$GoogleCalendarListEntryDtoCopyWithImpl<$Res>
    implements _$GoogleCalendarListEntryDtoCopyWith<$Res> {
  __$GoogleCalendarListEntryDtoCopyWithImpl(this._self, this._then);

  final _GoogleCalendarListEntryDto _self;
  final $Res Function(_GoogleCalendarListEntryDto) _then;

/// Create a copy of GoogleCalendarListEntryDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? summary = freezed,Object? summaryOverride = freezed,Object? backgroundColor = freezed,Object? accessRole = freezed,Object? primary = freezed,Object? deleted = freezed,Object? hidden = freezed,}) {
  return _then(_GoogleCalendarListEntryDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,summaryOverride: freezed == summaryOverride ? _self.summaryOverride : summaryOverride // ignore: cast_nullable_to_non_nullable
as String?,backgroundColor: freezed == backgroundColor ? _self.backgroundColor : backgroundColor // ignore: cast_nullable_to_non_nullable
as String?,accessRole: freezed == accessRole ? _self.accessRole : accessRole // ignore: cast_nullable_to_non_nullable
as String?,primary: freezed == primary ? _self.primary : primary // ignore: cast_nullable_to_non_nullable
as bool?,deleted: freezed == deleted ? _self.deleted : deleted // ignore: cast_nullable_to_non_nullable
as bool?,hidden: freezed == hidden ? _self.hidden : hidden // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}


}

// dart format on
