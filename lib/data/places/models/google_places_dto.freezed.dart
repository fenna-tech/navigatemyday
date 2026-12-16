// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'google_places_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PlacesTextDto {

 String? get text;
/// Create a copy of PlacesTextDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlacesTextDtoCopyWith<PlacesTextDto> get copyWith => _$PlacesTextDtoCopyWithImpl<PlacesTextDto>(this as PlacesTextDto, _$identity);

  /// Serializes this PlacesTextDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PlacesTextDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlacesTextDto&&(identical(other.text, _this.text) || other.text == _this.text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PlacesTextDto;
  return Object.hash(runtimeType,_this.text);
}

@override
String toString() {
  final _this = this as PlacesTextDto;
  return 'PlacesTextDto(text: ${_this.text})';
}


}

/// @nodoc
abstract mixin class $PlacesTextDtoCopyWith<$Res>  {
  factory $PlacesTextDtoCopyWith(PlacesTextDto value, $Res Function(PlacesTextDto) _then) = _$PlacesTextDtoCopyWithImpl;
@useResult
$Res call({
 String? text
});




}
/// @nodoc
class _$PlacesTextDtoCopyWithImpl<$Res>
    implements $PlacesTextDtoCopyWith<$Res> {
  _$PlacesTextDtoCopyWithImpl(this._self, this._then);

  final PlacesTextDto _self;
  final $Res Function(PlacesTextDto) _then;

/// Create a copy of PlacesTextDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? text = freezed,}) {
  return _then(PlacesTextDto(
text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PlacesTextDto].
extension PlacesTextDtoPatterns on PlacesTextDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlacesTextDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlacesTextDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlacesTextDto value)  $default,){
final _that = this;
switch (_that) {
case _PlacesTextDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlacesTextDto value)?  $default,){
final _that = this;
switch (_that) {
case _PlacesTextDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? text)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlacesTextDto() when $default != null:
return $default(_that.text);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? text)  $default,) {final _that = this;
switch (_that) {
case _PlacesTextDto():
return $default(_that.text);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? text)?  $default,) {final _that = this;
switch (_that) {
case _PlacesTextDto() when $default != null:
return $default(_that.text);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PlacesTextDto implements PlacesTextDto {
  const _PlacesTextDto({this.text});
  factory _PlacesTextDto.fromJson(Map<String, dynamic> json) => _$PlacesTextDtoFromJson(json);

@override final  String? text;

/// Create a copy of PlacesTextDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlacesTextDtoCopyWith<_PlacesTextDto> get copyWith => __$PlacesTextDtoCopyWithImpl<_PlacesTextDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlacesTextDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlacesTextDto&&(identical(other.text, text) || other.text == text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,text);
}

@override
String toString() {
    return 'PlacesTextDto(text: $text)';
}


}

/// @nodoc
abstract mixin class _$PlacesTextDtoCopyWith<$Res> implements $PlacesTextDtoCopyWith<$Res> {
  factory _$PlacesTextDtoCopyWith(_PlacesTextDto value, $Res Function(_PlacesTextDto) _then) = __$PlacesTextDtoCopyWithImpl;
@override @useResult
$Res call({
 String? text
});




}
/// @nodoc
class __$PlacesTextDtoCopyWithImpl<$Res>
    implements _$PlacesTextDtoCopyWith<$Res> {
  __$PlacesTextDtoCopyWithImpl(this._self, this._then);

  final _PlacesTextDto _self;
  final $Res Function(_PlacesTextDto) _then;

/// Create a copy of PlacesTextDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? text = freezed,}) {
  return _then(_PlacesTextDto(
text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$PlacesStructuredFormatDto {

 PlacesTextDto? get mainText; PlacesTextDto? get secondaryText;
/// Create a copy of PlacesStructuredFormatDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlacesStructuredFormatDtoCopyWith<PlacesStructuredFormatDto> get copyWith => _$PlacesStructuredFormatDtoCopyWithImpl<PlacesStructuredFormatDto>(this as PlacesStructuredFormatDto, _$identity);

  /// Serializes this PlacesStructuredFormatDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PlacesStructuredFormatDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlacesStructuredFormatDto&&(identical(other.mainText, _this.mainText) || other.mainText == _this.mainText)&&(identical(other.secondaryText, _this.secondaryText) || other.secondaryText == _this.secondaryText));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PlacesStructuredFormatDto;
  return Object.hash(runtimeType,_this.mainText,_this.secondaryText);
}

@override
String toString() {
  final _this = this as PlacesStructuredFormatDto;
  return 'PlacesStructuredFormatDto(mainText: ${_this.mainText}, secondaryText: ${_this.secondaryText})';
}


}

/// @nodoc
abstract mixin class $PlacesStructuredFormatDtoCopyWith<$Res>  {
  factory $PlacesStructuredFormatDtoCopyWith(PlacesStructuredFormatDto value, $Res Function(PlacesStructuredFormatDto) _then) = _$PlacesStructuredFormatDtoCopyWithImpl;
@useResult
$Res call({
 PlacesTextDto? mainText, PlacesTextDto? secondaryText
});


$PlacesTextDtoCopyWith<$Res>? get mainText;$PlacesTextDtoCopyWith<$Res>? get secondaryText;

}
/// @nodoc
class _$PlacesStructuredFormatDtoCopyWithImpl<$Res>
    implements $PlacesStructuredFormatDtoCopyWith<$Res> {
  _$PlacesStructuredFormatDtoCopyWithImpl(this._self, this._then);

  final PlacesStructuredFormatDto _self;
  final $Res Function(PlacesStructuredFormatDto) _then;

/// Create a copy of PlacesStructuredFormatDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mainText = freezed,Object? secondaryText = freezed,}) {
  return _then(PlacesStructuredFormatDto(
mainText: freezed == mainText ? _self.mainText : mainText // ignore: cast_nullable_to_non_nullable
as PlacesTextDto?,secondaryText: freezed == secondaryText ? _self.secondaryText : secondaryText // ignore: cast_nullable_to_non_nullable
as PlacesTextDto?,
  ));
}
/// Create a copy of PlacesStructuredFormatDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlacesTextDtoCopyWith<$Res>? get mainText {
    if (_self.mainText == null) {
    return null;
  }

  return $PlacesTextDtoCopyWith<$Res>(_self.mainText!, (value) {
    return _then(_self.copyWith(mainText: value));
  });
}/// Create a copy of PlacesStructuredFormatDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlacesTextDtoCopyWith<$Res>? get secondaryText {
    if (_self.secondaryText == null) {
    return null;
  }

  return $PlacesTextDtoCopyWith<$Res>(_self.secondaryText!, (value) {
    return _then(_self.copyWith(secondaryText: value));
  });
}
}


/// Adds pattern-matching-related methods to [PlacesStructuredFormatDto].
extension PlacesStructuredFormatDtoPatterns on PlacesStructuredFormatDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlacesStructuredFormatDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlacesStructuredFormatDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlacesStructuredFormatDto value)  $default,){
final _that = this;
switch (_that) {
case _PlacesStructuredFormatDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlacesStructuredFormatDto value)?  $default,){
final _that = this;
switch (_that) {
case _PlacesStructuredFormatDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( PlacesTextDto? mainText,  PlacesTextDto? secondaryText)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlacesStructuredFormatDto() when $default != null:
return $default(_that.mainText,_that.secondaryText);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( PlacesTextDto? mainText,  PlacesTextDto? secondaryText)  $default,) {final _that = this;
switch (_that) {
case _PlacesStructuredFormatDto():
return $default(_that.mainText,_that.secondaryText);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( PlacesTextDto? mainText,  PlacesTextDto? secondaryText)?  $default,) {final _that = this;
switch (_that) {
case _PlacesStructuredFormatDto() when $default != null:
return $default(_that.mainText,_that.secondaryText);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PlacesStructuredFormatDto implements PlacesStructuredFormatDto {
  const _PlacesStructuredFormatDto({this.mainText, this.secondaryText});
  factory _PlacesStructuredFormatDto.fromJson(Map<String, dynamic> json) => _$PlacesStructuredFormatDtoFromJson(json);

@override final  PlacesTextDto? mainText;
@override final  PlacesTextDto? secondaryText;

/// Create a copy of PlacesStructuredFormatDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlacesStructuredFormatDtoCopyWith<_PlacesStructuredFormatDto> get copyWith => __$PlacesStructuredFormatDtoCopyWithImpl<_PlacesStructuredFormatDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlacesStructuredFormatDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlacesStructuredFormatDto&&(identical(other.mainText, mainText) || other.mainText == mainText)&&(identical(other.secondaryText, secondaryText) || other.secondaryText == secondaryText));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,mainText,secondaryText);
}

@override
String toString() {
    return 'PlacesStructuredFormatDto(mainText: $mainText, secondaryText: $secondaryText)';
}


}

/// @nodoc
abstract mixin class _$PlacesStructuredFormatDtoCopyWith<$Res> implements $PlacesStructuredFormatDtoCopyWith<$Res> {
  factory _$PlacesStructuredFormatDtoCopyWith(_PlacesStructuredFormatDto value, $Res Function(_PlacesStructuredFormatDto) _then) = __$PlacesStructuredFormatDtoCopyWithImpl;
@override @useResult
$Res call({
 PlacesTextDto? mainText, PlacesTextDto? secondaryText
});


@override $PlacesTextDtoCopyWith<$Res>? get mainText;@override $PlacesTextDtoCopyWith<$Res>? get secondaryText;

}
/// @nodoc
class __$PlacesStructuredFormatDtoCopyWithImpl<$Res>
    implements _$PlacesStructuredFormatDtoCopyWith<$Res> {
  __$PlacesStructuredFormatDtoCopyWithImpl(this._self, this._then);

  final _PlacesStructuredFormatDto _self;
  final $Res Function(_PlacesStructuredFormatDto) _then;

/// Create a copy of PlacesStructuredFormatDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mainText = freezed,Object? secondaryText = freezed,}) {
  return _then(_PlacesStructuredFormatDto(
mainText: freezed == mainText ? _self.mainText : mainText // ignore: cast_nullable_to_non_nullable
as PlacesTextDto?,secondaryText: freezed == secondaryText ? _self.secondaryText : secondaryText // ignore: cast_nullable_to_non_nullable
as PlacesTextDto?,
  ));
}

/// Create a copy of PlacesStructuredFormatDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlacesTextDtoCopyWith<$Res>? get mainText {
    if (_self.mainText == null) {
    return null;
  }

  return $PlacesTextDtoCopyWith<$Res>(_self.mainText!, (value) {
    return _then(_self.copyWith(mainText: value));
  });
}/// Create a copy of PlacesStructuredFormatDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlacesTextDtoCopyWith<$Res>? get secondaryText {
    if (_self.secondaryText == null) {
    return null;
  }

  return $PlacesTextDtoCopyWith<$Res>(_self.secondaryText!, (value) {
    return _then(_self.copyWith(secondaryText: value));
  });
}
}


/// @nodoc
mixin _$PlacePredictionDto {

 String? get placeId; PlacesTextDto? get text; PlacesStructuredFormatDto? get structuredFormat;/// Metres from the request's `origin`; absent without one.
 int? get distanceMeters;
/// Create a copy of PlacePredictionDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlacePredictionDtoCopyWith<PlacePredictionDto> get copyWith => _$PlacePredictionDtoCopyWithImpl<PlacePredictionDto>(this as PlacePredictionDto, _$identity);

  /// Serializes this PlacePredictionDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PlacePredictionDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlacePredictionDto&&(identical(other.placeId, _this.placeId) || other.placeId == _this.placeId)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.structuredFormat, _this.structuredFormat) || other.structuredFormat == _this.structuredFormat)&&(identical(other.distanceMeters, _this.distanceMeters) || other.distanceMeters == _this.distanceMeters));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PlacePredictionDto;
  return Object.hash(runtimeType,_this.placeId,_this.text,_this.structuredFormat,_this.distanceMeters);
}

@override
String toString() {
  final _this = this as PlacePredictionDto;
  return 'PlacePredictionDto(placeId: ${_this.placeId}, text: ${_this.text}, structuredFormat: ${_this.structuredFormat}, distanceMeters: ${_this.distanceMeters})';
}


}

/// @nodoc
abstract mixin class $PlacePredictionDtoCopyWith<$Res>  {
  factory $PlacePredictionDtoCopyWith(PlacePredictionDto value, $Res Function(PlacePredictionDto) _then) = _$PlacePredictionDtoCopyWithImpl;
@useResult
$Res call({
 String? placeId, PlacesTextDto? text, PlacesStructuredFormatDto? structuredFormat, int? distanceMeters
});


$PlacesTextDtoCopyWith<$Res>? get text;$PlacesStructuredFormatDtoCopyWith<$Res>? get structuredFormat;

}
/// @nodoc
class _$PlacePredictionDtoCopyWithImpl<$Res>
    implements $PlacePredictionDtoCopyWith<$Res> {
  _$PlacePredictionDtoCopyWithImpl(this._self, this._then);

  final PlacePredictionDto _self;
  final $Res Function(PlacePredictionDto) _then;

/// Create a copy of PlacePredictionDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? placeId = freezed,Object? text = freezed,Object? structuredFormat = freezed,Object? distanceMeters = freezed,}) {
  return _then(PlacePredictionDto(
placeId: freezed == placeId ? _self.placeId : placeId // ignore: cast_nullable_to_non_nullable
as String?,text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as PlacesTextDto?,structuredFormat: freezed == structuredFormat ? _self.structuredFormat : structuredFormat // ignore: cast_nullable_to_non_nullable
as PlacesStructuredFormatDto?,distanceMeters: freezed == distanceMeters ? _self.distanceMeters : distanceMeters // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}
/// Create a copy of PlacePredictionDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlacesTextDtoCopyWith<$Res>? get text {
    if (_self.text == null) {
    return null;
  }

  return $PlacesTextDtoCopyWith<$Res>(_self.text!, (value) {
    return _then(_self.copyWith(text: value));
  });
}/// Create a copy of PlacePredictionDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlacesStructuredFormatDtoCopyWith<$Res>? get structuredFormat {
    if (_self.structuredFormat == null) {
    return null;
  }

  return $PlacesStructuredFormatDtoCopyWith<$Res>(_self.structuredFormat!, (value) {
    return _then(_self.copyWith(structuredFormat: value));
  });
}
}


/// Adds pattern-matching-related methods to [PlacePredictionDto].
extension PlacePredictionDtoPatterns on PlacePredictionDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlacePredictionDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlacePredictionDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlacePredictionDto value)  $default,){
final _that = this;
switch (_that) {
case _PlacePredictionDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlacePredictionDto value)?  $default,){
final _that = this;
switch (_that) {
case _PlacePredictionDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? placeId,  PlacesTextDto? text,  PlacesStructuredFormatDto? structuredFormat,  int? distanceMeters)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlacePredictionDto() when $default != null:
return $default(_that.placeId,_that.text,_that.structuredFormat,_that.distanceMeters);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? placeId,  PlacesTextDto? text,  PlacesStructuredFormatDto? structuredFormat,  int? distanceMeters)  $default,) {final _that = this;
switch (_that) {
case _PlacePredictionDto():
return $default(_that.placeId,_that.text,_that.structuredFormat,_that.distanceMeters);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? placeId,  PlacesTextDto? text,  PlacesStructuredFormatDto? structuredFormat,  int? distanceMeters)?  $default,) {final _that = this;
switch (_that) {
case _PlacePredictionDto() when $default != null:
return $default(_that.placeId,_that.text,_that.structuredFormat,_that.distanceMeters);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PlacePredictionDto implements PlacePredictionDto {
  const _PlacePredictionDto({this.placeId, this.text, this.structuredFormat, this.distanceMeters});
  factory _PlacePredictionDto.fromJson(Map<String, dynamic> json) => _$PlacePredictionDtoFromJson(json);

@override final  String? placeId;
@override final  PlacesTextDto? text;
@override final  PlacesStructuredFormatDto? structuredFormat;
/// Metres from the request's `origin`; absent without one.
@override final  int? distanceMeters;

/// Create a copy of PlacePredictionDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlacePredictionDtoCopyWith<_PlacePredictionDto> get copyWith => __$PlacePredictionDtoCopyWithImpl<_PlacePredictionDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlacePredictionDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlacePredictionDto&&(identical(other.placeId, placeId) || other.placeId == placeId)&&(identical(other.text, text) || other.text == text)&&(identical(other.structuredFormat, structuredFormat) || other.structuredFormat == structuredFormat)&&(identical(other.distanceMeters, distanceMeters) || other.distanceMeters == distanceMeters));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,placeId,text,structuredFormat,distanceMeters);
}

@override
String toString() {
    return 'PlacePredictionDto(placeId: $placeId, text: $text, structuredFormat: $structuredFormat, distanceMeters: $distanceMeters)';
}


}

/// @nodoc
abstract mixin class _$PlacePredictionDtoCopyWith<$Res> implements $PlacePredictionDtoCopyWith<$Res> {
  factory _$PlacePredictionDtoCopyWith(_PlacePredictionDto value, $Res Function(_PlacePredictionDto) _then) = __$PlacePredictionDtoCopyWithImpl;
@override @useResult
$Res call({
 String? placeId, PlacesTextDto? text, PlacesStructuredFormatDto? structuredFormat, int? distanceMeters
});


@override $PlacesTextDtoCopyWith<$Res>? get text;@override $PlacesStructuredFormatDtoCopyWith<$Res>? get structuredFormat;

}
/// @nodoc
class __$PlacePredictionDtoCopyWithImpl<$Res>
    implements _$PlacePredictionDtoCopyWith<$Res> {
  __$PlacePredictionDtoCopyWithImpl(this._self, this._then);

  final _PlacePredictionDto _self;
  final $Res Function(_PlacePredictionDto) _then;

/// Create a copy of PlacePredictionDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? placeId = freezed,Object? text = freezed,Object? structuredFormat = freezed,Object? distanceMeters = freezed,}) {
  return _then(_PlacePredictionDto(
placeId: freezed == placeId ? _self.placeId : placeId // ignore: cast_nullable_to_non_nullable
as String?,text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as PlacesTextDto?,structuredFormat: freezed == structuredFormat ? _self.structuredFormat : structuredFormat // ignore: cast_nullable_to_non_nullable
as PlacesStructuredFormatDto?,distanceMeters: freezed == distanceMeters ? _self.distanceMeters : distanceMeters // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

/// Create a copy of PlacePredictionDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlacesTextDtoCopyWith<$Res>? get text {
    if (_self.text == null) {
    return null;
  }

  return $PlacesTextDtoCopyWith<$Res>(_self.text!, (value) {
    return _then(_self.copyWith(text: value));
  });
}/// Create a copy of PlacePredictionDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlacesStructuredFormatDtoCopyWith<$Res>? get structuredFormat {
    if (_self.structuredFormat == null) {
    return null;
  }

  return $PlacesStructuredFormatDtoCopyWith<$Res>(_self.structuredFormat!, (value) {
    return _then(_self.copyWith(structuredFormat: value));
  });
}
}


/// @nodoc
mixin _$PlacesSuggestionDto {

 PlacePredictionDto? get placePrediction;
/// Create a copy of PlacesSuggestionDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlacesSuggestionDtoCopyWith<PlacesSuggestionDto> get copyWith => _$PlacesSuggestionDtoCopyWithImpl<PlacesSuggestionDto>(this as PlacesSuggestionDto, _$identity);

  /// Serializes this PlacesSuggestionDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PlacesSuggestionDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlacesSuggestionDto&&(identical(other.placePrediction, _this.placePrediction) || other.placePrediction == _this.placePrediction));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PlacesSuggestionDto;
  return Object.hash(runtimeType,_this.placePrediction);
}

@override
String toString() {
  final _this = this as PlacesSuggestionDto;
  return 'PlacesSuggestionDto(placePrediction: ${_this.placePrediction})';
}


}

/// @nodoc
abstract mixin class $PlacesSuggestionDtoCopyWith<$Res>  {
  factory $PlacesSuggestionDtoCopyWith(PlacesSuggestionDto value, $Res Function(PlacesSuggestionDto) _then) = _$PlacesSuggestionDtoCopyWithImpl;
@useResult
$Res call({
 PlacePredictionDto? placePrediction
});


$PlacePredictionDtoCopyWith<$Res>? get placePrediction;

}
/// @nodoc
class _$PlacesSuggestionDtoCopyWithImpl<$Res>
    implements $PlacesSuggestionDtoCopyWith<$Res> {
  _$PlacesSuggestionDtoCopyWithImpl(this._self, this._then);

  final PlacesSuggestionDto _self;
  final $Res Function(PlacesSuggestionDto) _then;

/// Create a copy of PlacesSuggestionDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? placePrediction = freezed,}) {
  return _then(PlacesSuggestionDto(
placePrediction: freezed == placePrediction ? _self.placePrediction : placePrediction // ignore: cast_nullable_to_non_nullable
as PlacePredictionDto?,
  ));
}
/// Create a copy of PlacesSuggestionDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlacePredictionDtoCopyWith<$Res>? get placePrediction {
    if (_self.placePrediction == null) {
    return null;
  }

  return $PlacePredictionDtoCopyWith<$Res>(_self.placePrediction!, (value) {
    return _then(_self.copyWith(placePrediction: value));
  });
}
}


/// Adds pattern-matching-related methods to [PlacesSuggestionDto].
extension PlacesSuggestionDtoPatterns on PlacesSuggestionDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlacesSuggestionDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlacesSuggestionDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlacesSuggestionDto value)  $default,){
final _that = this;
switch (_that) {
case _PlacesSuggestionDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlacesSuggestionDto value)?  $default,){
final _that = this;
switch (_that) {
case _PlacesSuggestionDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( PlacePredictionDto? placePrediction)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlacesSuggestionDto() when $default != null:
return $default(_that.placePrediction);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( PlacePredictionDto? placePrediction)  $default,) {final _that = this;
switch (_that) {
case _PlacesSuggestionDto():
return $default(_that.placePrediction);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( PlacePredictionDto? placePrediction)?  $default,) {final _that = this;
switch (_that) {
case _PlacesSuggestionDto() when $default != null:
return $default(_that.placePrediction);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PlacesSuggestionDto implements PlacesSuggestionDto {
  const _PlacesSuggestionDto({this.placePrediction});
  factory _PlacesSuggestionDto.fromJson(Map<String, dynamic> json) => _$PlacesSuggestionDtoFromJson(json);

@override final  PlacePredictionDto? placePrediction;

/// Create a copy of PlacesSuggestionDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlacesSuggestionDtoCopyWith<_PlacesSuggestionDto> get copyWith => __$PlacesSuggestionDtoCopyWithImpl<_PlacesSuggestionDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlacesSuggestionDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlacesSuggestionDto&&(identical(other.placePrediction, placePrediction) || other.placePrediction == placePrediction));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,placePrediction);
}

@override
String toString() {
    return 'PlacesSuggestionDto(placePrediction: $placePrediction)';
}


}

/// @nodoc
abstract mixin class _$PlacesSuggestionDtoCopyWith<$Res> implements $PlacesSuggestionDtoCopyWith<$Res> {
  factory _$PlacesSuggestionDtoCopyWith(_PlacesSuggestionDto value, $Res Function(_PlacesSuggestionDto) _then) = __$PlacesSuggestionDtoCopyWithImpl;
@override @useResult
$Res call({
 PlacePredictionDto? placePrediction
});


@override $PlacePredictionDtoCopyWith<$Res>? get placePrediction;

}
/// @nodoc
class __$PlacesSuggestionDtoCopyWithImpl<$Res>
    implements _$PlacesSuggestionDtoCopyWith<$Res> {
  __$PlacesSuggestionDtoCopyWithImpl(this._self, this._then);

  final _PlacesSuggestionDto _self;
  final $Res Function(_PlacesSuggestionDto) _then;

/// Create a copy of PlacesSuggestionDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? placePrediction = freezed,}) {
  return _then(_PlacesSuggestionDto(
placePrediction: freezed == placePrediction ? _self.placePrediction : placePrediction // ignore: cast_nullable_to_non_nullable
as PlacePredictionDto?,
  ));
}

/// Create a copy of PlacesSuggestionDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlacePredictionDtoCopyWith<$Res>? get placePrediction {
    if (_self.placePrediction == null) {
    return null;
  }

  return $PlacePredictionDtoCopyWith<$Res>(_self.placePrediction!, (value) {
    return _then(_self.copyWith(placePrediction: value));
  });
}
}


/// @nodoc
mixin _$PlacesAutocompleteResponseDto {

 List<PlacesSuggestionDto> get suggestions;
/// Create a copy of PlacesAutocompleteResponseDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlacesAutocompleteResponseDtoCopyWith<PlacesAutocompleteResponseDto> get copyWith => _$PlacesAutocompleteResponseDtoCopyWithImpl<PlacesAutocompleteResponseDto>(this as PlacesAutocompleteResponseDto, _$identity);

  /// Serializes this PlacesAutocompleteResponseDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PlacesAutocompleteResponseDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlacesAutocompleteResponseDto&&const DeepCollectionEquality().equals(other.suggestions, _this.suggestions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PlacesAutocompleteResponseDto;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.suggestions));
}

@override
String toString() {
  final _this = this as PlacesAutocompleteResponseDto;
  return 'PlacesAutocompleteResponseDto(suggestions: ${_this.suggestions})';
}


}

/// @nodoc
abstract mixin class $PlacesAutocompleteResponseDtoCopyWith<$Res>  {
  factory $PlacesAutocompleteResponseDtoCopyWith(PlacesAutocompleteResponseDto value, $Res Function(PlacesAutocompleteResponseDto) _then) = _$PlacesAutocompleteResponseDtoCopyWithImpl;
@useResult
$Res call({
 List<PlacesSuggestionDto> suggestions
});




}
/// @nodoc
class _$PlacesAutocompleteResponseDtoCopyWithImpl<$Res>
    implements $PlacesAutocompleteResponseDtoCopyWith<$Res> {
  _$PlacesAutocompleteResponseDtoCopyWithImpl(this._self, this._then);

  final PlacesAutocompleteResponseDto _self;
  final $Res Function(PlacesAutocompleteResponseDto) _then;

/// Create a copy of PlacesAutocompleteResponseDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? suggestions = null,}) {
  return _then(PlacesAutocompleteResponseDto(
suggestions: null == suggestions ? _self.suggestions : suggestions // ignore: cast_nullable_to_non_nullable
as List<PlacesSuggestionDto>,
  ));
}

}


/// Adds pattern-matching-related methods to [PlacesAutocompleteResponseDto].
extension PlacesAutocompleteResponseDtoPatterns on PlacesAutocompleteResponseDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlacesAutocompleteResponseDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlacesAutocompleteResponseDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlacesAutocompleteResponseDto value)  $default,){
final _that = this;
switch (_that) {
case _PlacesAutocompleteResponseDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlacesAutocompleteResponseDto value)?  $default,){
final _that = this;
switch (_that) {
case _PlacesAutocompleteResponseDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<PlacesSuggestionDto> suggestions)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlacesAutocompleteResponseDto() when $default != null:
return $default(_that.suggestions);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<PlacesSuggestionDto> suggestions)  $default,) {final _that = this;
switch (_that) {
case _PlacesAutocompleteResponseDto():
return $default(_that.suggestions);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<PlacesSuggestionDto> suggestions)?  $default,) {final _that = this;
switch (_that) {
case _PlacesAutocompleteResponseDto() when $default != null:
return $default(_that.suggestions);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PlacesAutocompleteResponseDto implements PlacesAutocompleteResponseDto {
  const _PlacesAutocompleteResponseDto({this.suggestions = const <PlacesSuggestionDto>[]});
  factory _PlacesAutocompleteResponseDto.fromJson(Map<String, dynamic> json) => _$PlacesAutocompleteResponseDtoFromJson(json);

@override@JsonKey() final  List<PlacesSuggestionDto> suggestions;

/// Create a copy of PlacesAutocompleteResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlacesAutocompleteResponseDtoCopyWith<_PlacesAutocompleteResponseDto> get copyWith => __$PlacesAutocompleteResponseDtoCopyWithImpl<_PlacesAutocompleteResponseDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlacesAutocompleteResponseDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlacesAutocompleteResponseDto&&const DeepCollectionEquality().equals(other.suggestions, suggestions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(suggestions));
}

@override
String toString() {
    return 'PlacesAutocompleteResponseDto(suggestions: $suggestions)';
}


}

/// @nodoc
abstract mixin class _$PlacesAutocompleteResponseDtoCopyWith<$Res> implements $PlacesAutocompleteResponseDtoCopyWith<$Res> {
  factory _$PlacesAutocompleteResponseDtoCopyWith(_PlacesAutocompleteResponseDto value, $Res Function(_PlacesAutocompleteResponseDto) _then) = __$PlacesAutocompleteResponseDtoCopyWithImpl;
@override @useResult
$Res call({
 List<PlacesSuggestionDto> suggestions
});




}
/// @nodoc
class __$PlacesAutocompleteResponseDtoCopyWithImpl<$Res>
    implements _$PlacesAutocompleteResponseDtoCopyWith<$Res> {
  __$PlacesAutocompleteResponseDtoCopyWithImpl(this._self, this._then);

  final _PlacesAutocompleteResponseDto _self;
  final $Res Function(_PlacesAutocompleteResponseDto) _then;

/// Create a copy of PlacesAutocompleteResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? suggestions = null,}) {
  return _then(_PlacesAutocompleteResponseDto(
suggestions: null == suggestions ? _self.suggestions : suggestions // ignore: cast_nullable_to_non_nullable
as List<PlacesSuggestionDto>,
  ));
}


}


/// @nodoc
mixin _$PlacesLatLngDto {

 double? get latitude; double? get longitude;
/// Create a copy of PlacesLatLngDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlacesLatLngDtoCopyWith<PlacesLatLngDto> get copyWith => _$PlacesLatLngDtoCopyWithImpl<PlacesLatLngDto>(this as PlacesLatLngDto, _$identity);

  /// Serializes this PlacesLatLngDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PlacesLatLngDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlacesLatLngDto&&(identical(other.latitude, _this.latitude) || other.latitude == _this.latitude)&&(identical(other.longitude, _this.longitude) || other.longitude == _this.longitude));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PlacesLatLngDto;
  return Object.hash(runtimeType,_this.latitude,_this.longitude);
}

@override
String toString() {
  final _this = this as PlacesLatLngDto;
  return 'PlacesLatLngDto(latitude: ${_this.latitude}, longitude: ${_this.longitude})';
}


}

/// @nodoc
abstract mixin class $PlacesLatLngDtoCopyWith<$Res>  {
  factory $PlacesLatLngDtoCopyWith(PlacesLatLngDto value, $Res Function(PlacesLatLngDto) _then) = _$PlacesLatLngDtoCopyWithImpl;
@useResult
$Res call({
 double? latitude, double? longitude
});




}
/// @nodoc
class _$PlacesLatLngDtoCopyWithImpl<$Res>
    implements $PlacesLatLngDtoCopyWith<$Res> {
  _$PlacesLatLngDtoCopyWithImpl(this._self, this._then);

  final PlacesLatLngDto _self;
  final $Res Function(PlacesLatLngDto) _then;

/// Create a copy of PlacesLatLngDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? latitude = freezed,Object? longitude = freezed,}) {
  return _then(PlacesLatLngDto(
latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}

}


/// Adds pattern-matching-related methods to [PlacesLatLngDto].
extension PlacesLatLngDtoPatterns on PlacesLatLngDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlacesLatLngDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlacesLatLngDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlacesLatLngDto value)  $default,){
final _that = this;
switch (_that) {
case _PlacesLatLngDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlacesLatLngDto value)?  $default,){
final _that = this;
switch (_that) {
case _PlacesLatLngDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double? latitude,  double? longitude)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlacesLatLngDto() when $default != null:
return $default(_that.latitude,_that.longitude);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double? latitude,  double? longitude)  $default,) {final _that = this;
switch (_that) {
case _PlacesLatLngDto():
return $default(_that.latitude,_that.longitude);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double? latitude,  double? longitude)?  $default,) {final _that = this;
switch (_that) {
case _PlacesLatLngDto() when $default != null:
return $default(_that.latitude,_that.longitude);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PlacesLatLngDto implements PlacesLatLngDto {
  const _PlacesLatLngDto({this.latitude, this.longitude});
  factory _PlacesLatLngDto.fromJson(Map<String, dynamic> json) => _$PlacesLatLngDtoFromJson(json);

@override final  double? latitude;
@override final  double? longitude;

/// Create a copy of PlacesLatLngDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlacesLatLngDtoCopyWith<_PlacesLatLngDto> get copyWith => __$PlacesLatLngDtoCopyWithImpl<_PlacesLatLngDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlacesLatLngDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlacesLatLngDto&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,latitude,longitude);
}

@override
String toString() {
    return 'PlacesLatLngDto(latitude: $latitude, longitude: $longitude)';
}


}

/// @nodoc
abstract mixin class _$PlacesLatLngDtoCopyWith<$Res> implements $PlacesLatLngDtoCopyWith<$Res> {
  factory _$PlacesLatLngDtoCopyWith(_PlacesLatLngDto value, $Res Function(_PlacesLatLngDto) _then) = __$PlacesLatLngDtoCopyWithImpl;
@override @useResult
$Res call({
 double? latitude, double? longitude
});




}
/// @nodoc
class __$PlacesLatLngDtoCopyWithImpl<$Res>
    implements _$PlacesLatLngDtoCopyWith<$Res> {
  __$PlacesLatLngDtoCopyWithImpl(this._self, this._then);

  final _PlacesLatLngDto _self;
  final $Res Function(_PlacesLatLngDto) _then;

/// Create a copy of PlacesLatLngDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? latitude = freezed,Object? longitude = freezed,}) {
  return _then(_PlacesLatLngDto(
latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}


}


/// @nodoc
mixin _$PlacesDetailsResponseDto {

 String? get id; String? get formattedAddress; PlacesLatLngDto? get location;
/// Create a copy of PlacesDetailsResponseDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlacesDetailsResponseDtoCopyWith<PlacesDetailsResponseDto> get copyWith => _$PlacesDetailsResponseDtoCopyWithImpl<PlacesDetailsResponseDto>(this as PlacesDetailsResponseDto, _$identity);

  /// Serializes this PlacesDetailsResponseDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PlacesDetailsResponseDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlacesDetailsResponseDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.formattedAddress, _this.formattedAddress) || other.formattedAddress == _this.formattedAddress)&&(identical(other.location, _this.location) || other.location == _this.location));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PlacesDetailsResponseDto;
  return Object.hash(runtimeType,_this.id,_this.formattedAddress,_this.location);
}

@override
String toString() {
  final _this = this as PlacesDetailsResponseDto;
  return 'PlacesDetailsResponseDto(id: ${_this.id}, formattedAddress: ${_this.formattedAddress}, location: ${_this.location})';
}


}

/// @nodoc
abstract mixin class $PlacesDetailsResponseDtoCopyWith<$Res>  {
  factory $PlacesDetailsResponseDtoCopyWith(PlacesDetailsResponseDto value, $Res Function(PlacesDetailsResponseDto) _then) = _$PlacesDetailsResponseDtoCopyWithImpl;
@useResult
$Res call({
 String? id, String? formattedAddress, PlacesLatLngDto? location
});


$PlacesLatLngDtoCopyWith<$Res>? get location;

}
/// @nodoc
class _$PlacesDetailsResponseDtoCopyWithImpl<$Res>
    implements $PlacesDetailsResponseDtoCopyWith<$Res> {
  _$PlacesDetailsResponseDtoCopyWithImpl(this._self, this._then);

  final PlacesDetailsResponseDto _self;
  final $Res Function(PlacesDetailsResponseDto) _then;

/// Create a copy of PlacesDetailsResponseDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? formattedAddress = freezed,Object? location = freezed,}) {
  return _then(PlacesDetailsResponseDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,formattedAddress: freezed == formattedAddress ? _self.formattedAddress : formattedAddress // ignore: cast_nullable_to_non_nullable
as String?,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as PlacesLatLngDto?,
  ));
}
/// Create a copy of PlacesDetailsResponseDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlacesLatLngDtoCopyWith<$Res>? get location {
    if (_self.location == null) {
    return null;
  }

  return $PlacesLatLngDtoCopyWith<$Res>(_self.location!, (value) {
    return _then(_self.copyWith(location: value));
  });
}
}


/// Adds pattern-matching-related methods to [PlacesDetailsResponseDto].
extension PlacesDetailsResponseDtoPatterns on PlacesDetailsResponseDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlacesDetailsResponseDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlacesDetailsResponseDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlacesDetailsResponseDto value)  $default,){
final _that = this;
switch (_that) {
case _PlacesDetailsResponseDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlacesDetailsResponseDto value)?  $default,){
final _that = this;
switch (_that) {
case _PlacesDetailsResponseDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? id,  String? formattedAddress,  PlacesLatLngDto? location)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlacesDetailsResponseDto() when $default != null:
return $default(_that.id,_that.formattedAddress,_that.location);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? id,  String? formattedAddress,  PlacesLatLngDto? location)  $default,) {final _that = this;
switch (_that) {
case _PlacesDetailsResponseDto():
return $default(_that.id,_that.formattedAddress,_that.location);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? id,  String? formattedAddress,  PlacesLatLngDto? location)?  $default,) {final _that = this;
switch (_that) {
case _PlacesDetailsResponseDto() when $default != null:
return $default(_that.id,_that.formattedAddress,_that.location);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PlacesDetailsResponseDto implements PlacesDetailsResponseDto {
  const _PlacesDetailsResponseDto({this.id, this.formattedAddress, this.location});
  factory _PlacesDetailsResponseDto.fromJson(Map<String, dynamic> json) => _$PlacesDetailsResponseDtoFromJson(json);

@override final  String? id;
@override final  String? formattedAddress;
@override final  PlacesLatLngDto? location;

/// Create a copy of PlacesDetailsResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlacesDetailsResponseDtoCopyWith<_PlacesDetailsResponseDto> get copyWith => __$PlacesDetailsResponseDtoCopyWithImpl<_PlacesDetailsResponseDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlacesDetailsResponseDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlacesDetailsResponseDto&&(identical(other.id, id) || other.id == id)&&(identical(other.formattedAddress, formattedAddress) || other.formattedAddress == formattedAddress)&&(identical(other.location, location) || other.location == location));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,formattedAddress,location);
}

@override
String toString() {
    return 'PlacesDetailsResponseDto(id: $id, formattedAddress: $formattedAddress, location: $location)';
}


}

/// @nodoc
abstract mixin class _$PlacesDetailsResponseDtoCopyWith<$Res> implements $PlacesDetailsResponseDtoCopyWith<$Res> {
  factory _$PlacesDetailsResponseDtoCopyWith(_PlacesDetailsResponseDto value, $Res Function(_PlacesDetailsResponseDto) _then) = __$PlacesDetailsResponseDtoCopyWithImpl;
@override @useResult
$Res call({
 String? id, String? formattedAddress, PlacesLatLngDto? location
});


@override $PlacesLatLngDtoCopyWith<$Res>? get location;

}
/// @nodoc
class __$PlacesDetailsResponseDtoCopyWithImpl<$Res>
    implements _$PlacesDetailsResponseDtoCopyWith<$Res> {
  __$PlacesDetailsResponseDtoCopyWithImpl(this._self, this._then);

  final _PlacesDetailsResponseDto _self;
  final $Res Function(_PlacesDetailsResponseDto) _then;

/// Create a copy of PlacesDetailsResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? formattedAddress = freezed,Object? location = freezed,}) {
  return _then(_PlacesDetailsResponseDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,formattedAddress: freezed == formattedAddress ? _self.formattedAddress : formattedAddress // ignore: cast_nullable_to_non_nullable
as String?,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as PlacesLatLngDto?,
  ));
}

/// Create a copy of PlacesDetailsResponseDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlacesLatLngDtoCopyWith<$Res>? get location {
    if (_self.location == null) {
    return null;
  }

  return $PlacesLatLngDtoCopyWith<$Res>(_self.location!, (value) {
    return _then(_self.copyWith(location: value));
  });
}
}

// dart format on
