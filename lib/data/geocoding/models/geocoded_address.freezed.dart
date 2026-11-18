// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'geocoded_address.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$GeocodedAddress {

 String? get unit; String? get streetNumber; String? get street; String? get city; String? get province; String? get postalCode; String? get country; String? get isoCountryCode;
/// Create a copy of GeocodedAddress
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GeocodedAddressCopyWith<GeocodedAddress> get copyWith => _$GeocodedAddressCopyWithImpl<GeocodedAddress>(this as GeocodedAddress, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GeocodedAddress;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GeocodedAddress&&(identical(other.unit, _this.unit) || other.unit == _this.unit)&&(identical(other.streetNumber, _this.streetNumber) || other.streetNumber == _this.streetNumber)&&(identical(other.street, _this.street) || other.street == _this.street)&&(identical(other.city, _this.city) || other.city == _this.city)&&(identical(other.province, _this.province) || other.province == _this.province)&&(identical(other.postalCode, _this.postalCode) || other.postalCode == _this.postalCode)&&(identical(other.country, _this.country) || other.country == _this.country)&&(identical(other.isoCountryCode, _this.isoCountryCode) || other.isoCountryCode == _this.isoCountryCode));
}


@override
int get hashCode {
  final _this = this as GeocodedAddress;
  return Object.hash(runtimeType,_this.unit,_this.streetNumber,_this.street,_this.city,_this.province,_this.postalCode,_this.country,_this.isoCountryCode);
}

@override
String toString() {
  final _this = this as GeocodedAddress;
  return 'GeocodedAddress(unit: ${_this.unit}, streetNumber: ${_this.streetNumber}, street: ${_this.street}, city: ${_this.city}, province: ${_this.province}, postalCode: ${_this.postalCode}, country: ${_this.country}, isoCountryCode: ${_this.isoCountryCode})';
}


}

/// @nodoc
abstract mixin class $GeocodedAddressCopyWith<$Res>  {
  factory $GeocodedAddressCopyWith(GeocodedAddress value, $Res Function(GeocodedAddress) _then) = _$GeocodedAddressCopyWithImpl;
@useResult
$Res call({
 String? unit, String? streetNumber, String? street, String? city, String? province, String? postalCode, String? country, String? isoCountryCode
});




}
/// @nodoc
class _$GeocodedAddressCopyWithImpl<$Res>
    implements $GeocodedAddressCopyWith<$Res> {
  _$GeocodedAddressCopyWithImpl(this._self, this._then);

  final GeocodedAddress _self;
  final $Res Function(GeocodedAddress) _then;

/// Create a copy of GeocodedAddress
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? unit = freezed,Object? streetNumber = freezed,Object? street = freezed,Object? city = freezed,Object? province = freezed,Object? postalCode = freezed,Object? country = freezed,Object? isoCountryCode = freezed,}) {
  return _then(GeocodedAddress(
unit: freezed == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as String?,streetNumber: freezed == streetNumber ? _self.streetNumber : streetNumber // ignore: cast_nullable_to_non_nullable
as String?,street: freezed == street ? _self.street : street // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,province: freezed == province ? _self.province : province // ignore: cast_nullable_to_non_nullable
as String?,postalCode: freezed == postalCode ? _self.postalCode : postalCode // ignore: cast_nullable_to_non_nullable
as String?,country: freezed == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String?,isoCountryCode: freezed == isoCountryCode ? _self.isoCountryCode : isoCountryCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [GeocodedAddress].
extension GeocodedAddressPatterns on GeocodedAddress {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GeocodedAddress value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GeocodedAddress() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GeocodedAddress value)  $default,){
final _that = this;
switch (_that) {
case _GeocodedAddress():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GeocodedAddress value)?  $default,){
final _that = this;
switch (_that) {
case _GeocodedAddress() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? unit,  String? streetNumber,  String? street,  String? city,  String? province,  String? postalCode,  String? country,  String? isoCountryCode)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GeocodedAddress() when $default != null:
return $default(_that.unit,_that.streetNumber,_that.street,_that.city,_that.province,_that.postalCode,_that.country,_that.isoCountryCode);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? unit,  String? streetNumber,  String? street,  String? city,  String? province,  String? postalCode,  String? country,  String? isoCountryCode)  $default,) {final _that = this;
switch (_that) {
case _GeocodedAddress():
return $default(_that.unit,_that.streetNumber,_that.street,_that.city,_that.province,_that.postalCode,_that.country,_that.isoCountryCode);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? unit,  String? streetNumber,  String? street,  String? city,  String? province,  String? postalCode,  String? country,  String? isoCountryCode)?  $default,) {final _that = this;
switch (_that) {
case _GeocodedAddress() when $default != null:
return $default(_that.unit,_that.streetNumber,_that.street,_that.city,_that.province,_that.postalCode,_that.country,_that.isoCountryCode);case _:
  return null;

}
}

}

/// @nodoc


class _GeocodedAddress implements GeocodedAddress {
  const _GeocodedAddress({this.unit, this.streetNumber, this.street, this.city, this.province, this.postalCode, this.country, this.isoCountryCode});
  

@override final  String? unit;
@override final  String? streetNumber;
@override final  String? street;
@override final  String? city;
@override final  String? province;
@override final  String? postalCode;
@override final  String? country;
@override final  String? isoCountryCode;

/// Create a copy of GeocodedAddress
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GeocodedAddressCopyWith<_GeocodedAddress> get copyWith => __$GeocodedAddressCopyWithImpl<_GeocodedAddress>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GeocodedAddress&&(identical(other.unit, unit) || other.unit == unit)&&(identical(other.streetNumber, streetNumber) || other.streetNumber == streetNumber)&&(identical(other.street, street) || other.street == street)&&(identical(other.city, city) || other.city == city)&&(identical(other.province, province) || other.province == province)&&(identical(other.postalCode, postalCode) || other.postalCode == postalCode)&&(identical(other.country, country) || other.country == country)&&(identical(other.isoCountryCode, isoCountryCode) || other.isoCountryCode == isoCountryCode));
}


@override
int get hashCode {
    return Object.hash(runtimeType,unit,streetNumber,street,city,province,postalCode,country,isoCountryCode);
}

@override
String toString() {
    return 'GeocodedAddress(unit: $unit, streetNumber: $streetNumber, street: $street, city: $city, province: $province, postalCode: $postalCode, country: $country, isoCountryCode: $isoCountryCode)';
}


}

/// @nodoc
abstract mixin class _$GeocodedAddressCopyWith<$Res> implements $GeocodedAddressCopyWith<$Res> {
  factory _$GeocodedAddressCopyWith(_GeocodedAddress value, $Res Function(_GeocodedAddress) _then) = __$GeocodedAddressCopyWithImpl;
@override @useResult
$Res call({
 String? unit, String? streetNumber, String? street, String? city, String? province, String? postalCode, String? country, String? isoCountryCode
});




}
/// @nodoc
class __$GeocodedAddressCopyWithImpl<$Res>
    implements _$GeocodedAddressCopyWith<$Res> {
  __$GeocodedAddressCopyWithImpl(this._self, this._then);

  final _GeocodedAddress _self;
  final $Res Function(_GeocodedAddress) _then;

/// Create a copy of GeocodedAddress
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? unit = freezed,Object? streetNumber = freezed,Object? street = freezed,Object? city = freezed,Object? province = freezed,Object? postalCode = freezed,Object? country = freezed,Object? isoCountryCode = freezed,}) {
  return _then(_GeocodedAddress(
unit: freezed == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as String?,streetNumber: freezed == streetNumber ? _self.streetNumber : streetNumber // ignore: cast_nullable_to_non_nullable
as String?,street: freezed == street ? _self.street : street // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,province: freezed == province ? _self.province : province // ignore: cast_nullable_to_non_nullable
as String?,postalCode: freezed == postalCode ? _self.postalCode : postalCode // ignore: cast_nullable_to_non_nullable
as String?,country: freezed == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String?,isoCountryCode: freezed == isoCountryCode ? _self.isoCountryCode : isoCountryCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
