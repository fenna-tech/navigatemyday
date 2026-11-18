// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'saved_place.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SavedPlace {

/// UUID v4.
 String get id;/// Trimmed, 1..120 characters.
 String get name;/// Trimmed, 1..400 characters.
 String get address;/// WGS84 degrees from Place Details; null for typed text.
 double? get lat; double? get lng;/// Places API (New) place id; null for typed text.
 String? get googlePlaceId;/// UTC instant [lat] / [lng] were last fetched from Google Place Details.
/// Google's terms allow caching coordinates for 30 days, so the
/// `PlaceCoordinateRefresher` renews or clears them. Null when there are no
/// Google coordinates (typed text, or cleared after a failed refresh).
 DateTime? get coordinatesFetchedAt; PlaceCategory get category;/// One of `AppIcons.placeIconKeys`; null shows the default map pin
/// (V-PL-21).
 String? get icon;/// Position in the Home row (one sequence across private and shared pins,
/// V-PL-5); null when not pinned. Read from `place_pins`: the repository
/// fills it on reads and ignores it on writes (use `PlacePinsRepository`).
 int? get pinOrder;/// A stored, searchable label (no Siri integration); trimmed, never empty.
 String? get siriPhrase;/// UTC.
 DateTime get createdAt;/// UTC.
 DateTime get updatedAt;
/// Create a copy of SavedPlace
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SavedPlaceCopyWith<SavedPlace> get copyWith => _$SavedPlaceCopyWithImpl<SavedPlace>(this as SavedPlace, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SavedPlace;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SavedPlace&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.address, _this.address) || other.address == _this.address)&&(identical(other.lat, _this.lat) || other.lat == _this.lat)&&(identical(other.lng, _this.lng) || other.lng == _this.lng)&&(identical(other.googlePlaceId, _this.googlePlaceId) || other.googlePlaceId == _this.googlePlaceId)&&(identical(other.coordinatesFetchedAt, _this.coordinatesFetchedAt) || other.coordinatesFetchedAt == _this.coordinatesFetchedAt)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.icon, _this.icon) || other.icon == _this.icon)&&(identical(other.pinOrder, _this.pinOrder) || other.pinOrder == _this.pinOrder)&&(identical(other.siriPhrase, _this.siriPhrase) || other.siriPhrase == _this.siriPhrase)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}


@override
int get hashCode {
  final _this = this as SavedPlace;
  return Object.hash(runtimeType,_this.id,_this.name,_this.address,_this.lat,_this.lng,_this.googlePlaceId,_this.coordinatesFetchedAt,_this.category,_this.icon,_this.pinOrder,_this.siriPhrase,_this.createdAt,_this.updatedAt);
}

@override
String toString() {
  final _this = this as SavedPlace;
  return 'SavedPlace(id: ${_this.id}, name: ${_this.name}, address: ${_this.address}, lat: ${_this.lat}, lng: ${_this.lng}, googlePlaceId: ${_this.googlePlaceId}, coordinatesFetchedAt: ${_this.coordinatesFetchedAt}, category: ${_this.category}, icon: ${_this.icon}, pinOrder: ${_this.pinOrder}, siriPhrase: ${_this.siriPhrase}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $SavedPlaceCopyWith<$Res>  {
  factory $SavedPlaceCopyWith(SavedPlace value, $Res Function(SavedPlace) _then) = _$SavedPlaceCopyWithImpl;
@useResult
$Res call({
 String id, String name, String address, double? lat, double? lng, String? googlePlaceId, DateTime? coordinatesFetchedAt, PlaceCategory category, String? icon, int? pinOrder, String? siriPhrase, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class _$SavedPlaceCopyWithImpl<$Res>
    implements $SavedPlaceCopyWith<$Res> {
  _$SavedPlaceCopyWithImpl(this._self, this._then);

  final SavedPlace _self;
  final $Res Function(SavedPlace) _then;

/// Create a copy of SavedPlace
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? address = null,Object? lat = freezed,Object? lng = freezed,Object? googlePlaceId = freezed,Object? coordinatesFetchedAt = freezed,Object? category = null,Object? icon = freezed,Object? pinOrder = freezed,Object? siriPhrase = freezed,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(SavedPlace(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,googlePlaceId: freezed == googlePlaceId ? _self.googlePlaceId : googlePlaceId // ignore: cast_nullable_to_non_nullable
as String?,coordinatesFetchedAt: freezed == coordinatesFetchedAt ? _self.coordinatesFetchedAt : coordinatesFetchedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as PlaceCategory,icon: freezed == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as String?,pinOrder: freezed == pinOrder ? _self.pinOrder : pinOrder // ignore: cast_nullable_to_non_nullable
as int?,siriPhrase: freezed == siriPhrase ? _self.siriPhrase : siriPhrase // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [SavedPlace].
extension SavedPlacePatterns on SavedPlace {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SavedPlace value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SavedPlace() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SavedPlace value)  $default,){
final _that = this;
switch (_that) {
case _SavedPlace():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SavedPlace value)?  $default,){
final _that = this;
switch (_that) {
case _SavedPlace() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String address,  double? lat,  double? lng,  String? googlePlaceId,  DateTime? coordinatesFetchedAt,  PlaceCategory category,  String? icon,  int? pinOrder,  String? siriPhrase,  DateTime createdAt,  DateTime updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SavedPlace() when $default != null:
return $default(_that.id,_that.name,_that.address,_that.lat,_that.lng,_that.googlePlaceId,_that.coordinatesFetchedAt,_that.category,_that.icon,_that.pinOrder,_that.siriPhrase,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String address,  double? lat,  double? lng,  String? googlePlaceId,  DateTime? coordinatesFetchedAt,  PlaceCategory category,  String? icon,  int? pinOrder,  String? siriPhrase,  DateTime createdAt,  DateTime updatedAt)  $default,) {final _that = this;
switch (_that) {
case _SavedPlace():
return $default(_that.id,_that.name,_that.address,_that.lat,_that.lng,_that.googlePlaceId,_that.coordinatesFetchedAt,_that.category,_that.icon,_that.pinOrder,_that.siriPhrase,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String address,  double? lat,  double? lng,  String? googlePlaceId,  DateTime? coordinatesFetchedAt,  PlaceCategory category,  String? icon,  int? pinOrder,  String? siriPhrase,  DateTime createdAt,  DateTime updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _SavedPlace() when $default != null:
return $default(_that.id,_that.name,_that.address,_that.lat,_that.lng,_that.googlePlaceId,_that.coordinatesFetchedAt,_that.category,_that.icon,_that.pinOrder,_that.siriPhrase,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc


class _SavedPlace extends SavedPlace {
  const _SavedPlace({required this.id, required this.name, required this.address, this.lat, this.lng, this.googlePlaceId, this.coordinatesFetchedAt, this.category = PlaceCategory.other, this.icon, this.pinOrder, this.siriPhrase, required this.createdAt, required this.updatedAt}): super._();
  

/// UUID v4.
@override final  String id;
/// Trimmed, 1..120 characters.
@override final  String name;
/// Trimmed, 1..400 characters.
@override final  String address;
/// WGS84 degrees from Place Details; null for typed text.
@override final  double? lat;
@override final  double? lng;
/// Places API (New) place id; null for typed text.
@override final  String? googlePlaceId;
/// UTC instant [lat] / [lng] were last fetched from Google Place Details.
/// Google's terms allow caching coordinates for 30 days, so the
/// `PlaceCoordinateRefresher` renews or clears them. Null when there are no
/// Google coordinates (typed text, or cleared after a failed refresh).
@override final  DateTime? coordinatesFetchedAt;
@override@JsonKey() final  PlaceCategory category;
/// One of `AppIcons.placeIconKeys`; null shows the default map pin
/// (V-PL-21).
@override final  String? icon;
/// Position in the Home row (one sequence across private and shared pins,
/// V-PL-5); null when not pinned. Read from `place_pins`: the repository
/// fills it on reads and ignores it on writes (use `PlacePinsRepository`).
@override final  int? pinOrder;
/// A stored, searchable label (no Siri integration); trimmed, never empty.
@override final  String? siriPhrase;
/// UTC.
@override final  DateTime createdAt;
/// UTC.
@override final  DateTime updatedAt;

/// Create a copy of SavedPlace
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SavedPlaceCopyWith<_SavedPlace> get copyWith => __$SavedPlaceCopyWithImpl<_SavedPlace>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SavedPlace&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.address, address) || other.address == address)&&(identical(other.lat, lat) || other.lat == lat)&&(identical(other.lng, lng) || other.lng == lng)&&(identical(other.googlePlaceId, googlePlaceId) || other.googlePlaceId == googlePlaceId)&&(identical(other.coordinatesFetchedAt, coordinatesFetchedAt) || other.coordinatesFetchedAt == coordinatesFetchedAt)&&(identical(other.category, category) || other.category == category)&&(identical(other.icon, icon) || other.icon == icon)&&(identical(other.pinOrder, pinOrder) || other.pinOrder == pinOrder)&&(identical(other.siriPhrase, siriPhrase) || other.siriPhrase == siriPhrase)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,address,lat,lng,googlePlaceId,coordinatesFetchedAt,category,icon,pinOrder,siriPhrase,createdAt,updatedAt);
}

@override
String toString() {
    return 'SavedPlace(id: $id, name: $name, address: $address, lat: $lat, lng: $lng, googlePlaceId: $googlePlaceId, coordinatesFetchedAt: $coordinatesFetchedAt, category: $category, icon: $icon, pinOrder: $pinOrder, siriPhrase: $siriPhrase, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$SavedPlaceCopyWith<$Res> implements $SavedPlaceCopyWith<$Res> {
  factory _$SavedPlaceCopyWith(_SavedPlace value, $Res Function(_SavedPlace) _then) = __$SavedPlaceCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String address, double? lat, double? lng, String? googlePlaceId, DateTime? coordinatesFetchedAt, PlaceCategory category, String? icon, int? pinOrder, String? siriPhrase, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class __$SavedPlaceCopyWithImpl<$Res>
    implements _$SavedPlaceCopyWith<$Res> {
  __$SavedPlaceCopyWithImpl(this._self, this._then);

  final _SavedPlace _self;
  final $Res Function(_SavedPlace) _then;

/// Create a copy of SavedPlace
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? address = null,Object? lat = freezed,Object? lng = freezed,Object? googlePlaceId = freezed,Object? coordinatesFetchedAt = freezed,Object? category = null,Object? icon = freezed,Object? pinOrder = freezed,Object? siriPhrase = freezed,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_SavedPlace(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,googlePlaceId: freezed == googlePlaceId ? _self.googlePlaceId : googlePlaceId // ignore: cast_nullable_to_non_nullable
as String?,coordinatesFetchedAt: freezed == coordinatesFetchedAt ? _self.coordinatesFetchedAt : coordinatesFetchedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as PlaceCategory,icon: freezed == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as String?,pinOrder: freezed == pinOrder ? _self.pinOrder : pinOrder // ignore: cast_nullable_to_non_nullable
as int?,siriPhrase: freezed == siriPhrase ? _self.siriPhrase : siriPhrase // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
