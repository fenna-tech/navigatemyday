// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'address_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AddressSuggestion {

/// Google place id; pass it to `AddressSearch.details`.
 String get placeId;/// E.g. `742 Evergreen Ter`.
 String get primaryText;/// E.g. `Boston, MA, USA`.
 String? get secondaryText;/// What fills the address field when chosen (P-R29).
 String get fullText;/// Straight-line distance from the user, in metres; null when the search
/// had no position (P-R59).
 int? get distanceMeters;
/// Create a copy of AddressSuggestion
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AddressSuggestionCopyWith<AddressSuggestion> get copyWith => _$AddressSuggestionCopyWithImpl<AddressSuggestion>(this as AddressSuggestion, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AddressSuggestion;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AddressSuggestion&&(identical(other.placeId, _this.placeId) || other.placeId == _this.placeId)&&(identical(other.primaryText, _this.primaryText) || other.primaryText == _this.primaryText)&&(identical(other.secondaryText, _this.secondaryText) || other.secondaryText == _this.secondaryText)&&(identical(other.fullText, _this.fullText) || other.fullText == _this.fullText)&&(identical(other.distanceMeters, _this.distanceMeters) || other.distanceMeters == _this.distanceMeters));
}


@override
int get hashCode {
  final _this = this as AddressSuggestion;
  return Object.hash(runtimeType,_this.placeId,_this.primaryText,_this.secondaryText,_this.fullText,_this.distanceMeters);
}

@override
String toString() {
  final _this = this as AddressSuggestion;
  return 'AddressSuggestion(placeId: ${_this.placeId}, primaryText: ${_this.primaryText}, secondaryText: ${_this.secondaryText}, fullText: ${_this.fullText}, distanceMeters: ${_this.distanceMeters})';
}


}

/// @nodoc
abstract mixin class $AddressSuggestionCopyWith<$Res>  {
  factory $AddressSuggestionCopyWith(AddressSuggestion value, $Res Function(AddressSuggestion) _then) = _$AddressSuggestionCopyWithImpl;
@useResult
$Res call({
 String placeId, String primaryText, String? secondaryText, String fullText, int? distanceMeters
});




}
/// @nodoc
class _$AddressSuggestionCopyWithImpl<$Res>
    implements $AddressSuggestionCopyWith<$Res> {
  _$AddressSuggestionCopyWithImpl(this._self, this._then);

  final AddressSuggestion _self;
  final $Res Function(AddressSuggestion) _then;

/// Create a copy of AddressSuggestion
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? placeId = null,Object? primaryText = null,Object? secondaryText = freezed,Object? fullText = null,Object? distanceMeters = freezed,}) {
  return _then(AddressSuggestion(
placeId: null == placeId ? _self.placeId : placeId // ignore: cast_nullable_to_non_nullable
as String,primaryText: null == primaryText ? _self.primaryText : primaryText // ignore: cast_nullable_to_non_nullable
as String,secondaryText: freezed == secondaryText ? _self.secondaryText : secondaryText // ignore: cast_nullable_to_non_nullable
as String?,fullText: null == fullText ? _self.fullText : fullText // ignore: cast_nullable_to_non_nullable
as String,distanceMeters: freezed == distanceMeters ? _self.distanceMeters : distanceMeters // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [AddressSuggestion].
extension AddressSuggestionPatterns on AddressSuggestion {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AddressSuggestion value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AddressSuggestion() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AddressSuggestion value)  $default,){
final _that = this;
switch (_that) {
case _AddressSuggestion():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AddressSuggestion value)?  $default,){
final _that = this;
switch (_that) {
case _AddressSuggestion() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String placeId,  String primaryText,  String? secondaryText,  String fullText,  int? distanceMeters)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AddressSuggestion() when $default != null:
return $default(_that.placeId,_that.primaryText,_that.secondaryText,_that.fullText,_that.distanceMeters);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String placeId,  String primaryText,  String? secondaryText,  String fullText,  int? distanceMeters)  $default,) {final _that = this;
switch (_that) {
case _AddressSuggestion():
return $default(_that.placeId,_that.primaryText,_that.secondaryText,_that.fullText,_that.distanceMeters);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String placeId,  String primaryText,  String? secondaryText,  String fullText,  int? distanceMeters)?  $default,) {final _that = this;
switch (_that) {
case _AddressSuggestion() when $default != null:
return $default(_that.placeId,_that.primaryText,_that.secondaryText,_that.fullText,_that.distanceMeters);case _:
  return null;

}
}

}

/// @nodoc


class _AddressSuggestion implements AddressSuggestion {
  const _AddressSuggestion({required this.placeId, required this.primaryText, this.secondaryText, required this.fullText, this.distanceMeters});
  

/// Google place id; pass it to `AddressSearch.details`.
@override final  String placeId;
/// E.g. `742 Evergreen Ter`.
@override final  String primaryText;
/// E.g. `Boston, MA, USA`.
@override final  String? secondaryText;
/// What fills the address field when chosen (P-R29).
@override final  String fullText;
/// Straight-line distance from the user, in metres; null when the search
/// had no position (P-R59).
@override final  int? distanceMeters;

/// Create a copy of AddressSuggestion
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AddressSuggestionCopyWith<_AddressSuggestion> get copyWith => __$AddressSuggestionCopyWithImpl<_AddressSuggestion>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AddressSuggestion&&(identical(other.placeId, placeId) || other.placeId == placeId)&&(identical(other.primaryText, primaryText) || other.primaryText == primaryText)&&(identical(other.secondaryText, secondaryText) || other.secondaryText == secondaryText)&&(identical(other.fullText, fullText) || other.fullText == fullText)&&(identical(other.distanceMeters, distanceMeters) || other.distanceMeters == distanceMeters));
}


@override
int get hashCode {
    return Object.hash(runtimeType,placeId,primaryText,secondaryText,fullText,distanceMeters);
}

@override
String toString() {
    return 'AddressSuggestion(placeId: $placeId, primaryText: $primaryText, secondaryText: $secondaryText, fullText: $fullText, distanceMeters: $distanceMeters)';
}


}

/// @nodoc
abstract mixin class _$AddressSuggestionCopyWith<$Res> implements $AddressSuggestionCopyWith<$Res> {
  factory _$AddressSuggestionCopyWith(_AddressSuggestion value, $Res Function(_AddressSuggestion) _then) = __$AddressSuggestionCopyWithImpl;
@override @useResult
$Res call({
 String placeId, String primaryText, String? secondaryText, String fullText, int? distanceMeters
});




}
/// @nodoc
class __$AddressSuggestionCopyWithImpl<$Res>
    implements _$AddressSuggestionCopyWith<$Res> {
  __$AddressSuggestionCopyWithImpl(this._self, this._then);

  final _AddressSuggestion _self;
  final $Res Function(_AddressSuggestion) _then;

/// Create a copy of AddressSuggestion
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? placeId = null,Object? primaryText = null,Object? secondaryText = freezed,Object? fullText = null,Object? distanceMeters = freezed,}) {
  return _then(_AddressSuggestion(
placeId: null == placeId ? _self.placeId : placeId // ignore: cast_nullable_to_non_nullable
as String,primaryText: null == primaryText ? _self.primaryText : primaryText // ignore: cast_nullable_to_non_nullable
as String,secondaryText: freezed == secondaryText ? _self.secondaryText : secondaryText // ignore: cast_nullable_to_non_nullable
as String?,fullText: null == fullText ? _self.fullText : fullText // ignore: cast_nullable_to_non_nullable
as String,distanceMeters: freezed == distanceMeters ? _self.distanceMeters : distanceMeters // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

/// @nodoc
mixin _$AddressDetails {

 String get placeId; String get formattedAddress; double get lat; double get lng;
/// Create a copy of AddressDetails
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AddressDetailsCopyWith<AddressDetails> get copyWith => _$AddressDetailsCopyWithImpl<AddressDetails>(this as AddressDetails, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AddressDetails;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AddressDetails&&(identical(other.placeId, _this.placeId) || other.placeId == _this.placeId)&&(identical(other.formattedAddress, _this.formattedAddress) || other.formattedAddress == _this.formattedAddress)&&(identical(other.lat, _this.lat) || other.lat == _this.lat)&&(identical(other.lng, _this.lng) || other.lng == _this.lng));
}


@override
int get hashCode {
  final _this = this as AddressDetails;
  return Object.hash(runtimeType,_this.placeId,_this.formattedAddress,_this.lat,_this.lng);
}

@override
String toString() {
  final _this = this as AddressDetails;
  return 'AddressDetails(placeId: ${_this.placeId}, formattedAddress: ${_this.formattedAddress}, lat: ${_this.lat}, lng: ${_this.lng})';
}


}

/// @nodoc
abstract mixin class $AddressDetailsCopyWith<$Res>  {
  factory $AddressDetailsCopyWith(AddressDetails value, $Res Function(AddressDetails) _then) = _$AddressDetailsCopyWithImpl;
@useResult
$Res call({
 String placeId, String formattedAddress, double lat, double lng
});




}
/// @nodoc
class _$AddressDetailsCopyWithImpl<$Res>
    implements $AddressDetailsCopyWith<$Res> {
  _$AddressDetailsCopyWithImpl(this._self, this._then);

  final AddressDetails _self;
  final $Res Function(AddressDetails) _then;

/// Create a copy of AddressDetails
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? placeId = null,Object? formattedAddress = null,Object? lat = null,Object? lng = null,}) {
  return _then(AddressDetails(
placeId: null == placeId ? _self.placeId : placeId // ignore: cast_nullable_to_non_nullable
as String,formattedAddress: null == formattedAddress ? _self.formattedAddress : formattedAddress // ignore: cast_nullable_to_non_nullable
as String,lat: null == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double,lng: null == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [AddressDetails].
extension AddressDetailsPatterns on AddressDetails {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AddressDetails value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AddressDetails() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AddressDetails value)  $default,){
final _that = this;
switch (_that) {
case _AddressDetails():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AddressDetails value)?  $default,){
final _that = this;
switch (_that) {
case _AddressDetails() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String placeId,  String formattedAddress,  double lat,  double lng)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AddressDetails() when $default != null:
return $default(_that.placeId,_that.formattedAddress,_that.lat,_that.lng);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String placeId,  String formattedAddress,  double lat,  double lng)  $default,) {final _that = this;
switch (_that) {
case _AddressDetails():
return $default(_that.placeId,_that.formattedAddress,_that.lat,_that.lng);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String placeId,  String formattedAddress,  double lat,  double lng)?  $default,) {final _that = this;
switch (_that) {
case _AddressDetails() when $default != null:
return $default(_that.placeId,_that.formattedAddress,_that.lat,_that.lng);case _:
  return null;

}
}

}

/// @nodoc


class _AddressDetails implements AddressDetails {
  const _AddressDetails({required this.placeId, required this.formattedAddress, required this.lat, required this.lng});
  

@override final  String placeId;
@override final  String formattedAddress;
@override final  double lat;
@override final  double lng;

/// Create a copy of AddressDetails
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AddressDetailsCopyWith<_AddressDetails> get copyWith => __$AddressDetailsCopyWithImpl<_AddressDetails>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AddressDetails&&(identical(other.placeId, placeId) || other.placeId == placeId)&&(identical(other.formattedAddress, formattedAddress) || other.formattedAddress == formattedAddress)&&(identical(other.lat, lat) || other.lat == lat)&&(identical(other.lng, lng) || other.lng == lng));
}


@override
int get hashCode {
    return Object.hash(runtimeType,placeId,formattedAddress,lat,lng);
}

@override
String toString() {
    return 'AddressDetails(placeId: $placeId, formattedAddress: $formattedAddress, lat: $lat, lng: $lng)';
}


}

/// @nodoc
abstract mixin class _$AddressDetailsCopyWith<$Res> implements $AddressDetailsCopyWith<$Res> {
  factory _$AddressDetailsCopyWith(_AddressDetails value, $Res Function(_AddressDetails) _then) = __$AddressDetailsCopyWithImpl;
@override @useResult
$Res call({
 String placeId, String formattedAddress, double lat, double lng
});




}
/// @nodoc
class __$AddressDetailsCopyWithImpl<$Res>
    implements _$AddressDetailsCopyWith<$Res> {
  __$AddressDetailsCopyWithImpl(this._self, this._then);

  final _AddressDetails _self;
  final $Res Function(_AddressDetails) _then;

/// Create a copy of AddressDetails
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? placeId = null,Object? formattedAddress = null,Object? lat = null,Object? lng = null,}) {
  return _then(_AddressDetails(
placeId: null == placeId ? _self.placeId : placeId // ignore: cast_nullable_to_non_nullable
as String,formattedAddress: null == formattedAddress ? _self.formattedAddress : formattedAddress // ignore: cast_nullable_to_non_nullable
as String,lat: null == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double,lng: null == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

// dart format on
