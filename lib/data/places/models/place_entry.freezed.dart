// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'place_entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PlaceEntry {

 Object get place;



@override
bool operator ==(Object other) {
  final _this = this as PlaceEntry;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlaceEntry&&const DeepCollectionEquality().equals(other.place, _this.place));
}


@override
int get hashCode {
  final _this = this as PlaceEntry;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.place));
}

@override
String toString() {
  final _this = this as PlaceEntry;
  return 'PlaceEntry(place: ${_this.place})';
}


}

/// @nodoc
class $PlaceEntryCopyWith<$Res>  {
$PlaceEntryCopyWith(PlaceEntry _, $Res Function(PlaceEntry) __);
}


/// Adds pattern-matching-related methods to [PlaceEntry].
extension PlaceEntryPatterns on PlaceEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( PrivatePlaceEntry value)?  private,TResult Function( SharedPlaceEntry value)?  shared,required TResult orElse(),}){
final _that = this;
switch (_that) {
case PrivatePlaceEntry() when private != null:
return private(_that);case SharedPlaceEntry() when shared != null:
return shared(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( PrivatePlaceEntry value)  private,required TResult Function( SharedPlaceEntry value)  shared,}){
final _that = this;
switch (_that) {
case PrivatePlaceEntry():
return private(_that);case SharedPlaceEntry():
return shared(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( PrivatePlaceEntry value)?  private,TResult? Function( SharedPlaceEntry value)?  shared,}){
final _that = this;
switch (_that) {
case PrivatePlaceEntry() when private != null:
return private(_that);case SharedPlaceEntry() when shared != null:
return shared(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( SavedPlace place)?  private,TResult Function( GroupPlace place,  String groupName,  GroupRole role,  int? pinOrder)?  shared,required TResult orElse(),}) {final _that = this;
switch (_that) {
case PrivatePlaceEntry() when private != null:
return private(_that.place);case SharedPlaceEntry() when shared != null:
return shared(_that.place,_that.groupName,_that.role,_that.pinOrder);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( SavedPlace place)  private,required TResult Function( GroupPlace place,  String groupName,  GroupRole role,  int? pinOrder)  shared,}) {final _that = this;
switch (_that) {
case PrivatePlaceEntry():
return private(_that.place);case SharedPlaceEntry():
return shared(_that.place,_that.groupName,_that.role,_that.pinOrder);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( SavedPlace place)?  private,TResult? Function( GroupPlace place,  String groupName,  GroupRole role,  int? pinOrder)?  shared,}) {final _that = this;
switch (_that) {
case PrivatePlaceEntry() when private != null:
return private(_that.place);case SharedPlaceEntry() when shared != null:
return shared(_that.place,_that.groupName,_that.role,_that.pinOrder);case _:
  return null;

}
}

}

/// @nodoc


class PrivatePlaceEntry extends PlaceEntry {
  const PrivatePlaceEntry(this.place): super._();
  

@override final  SavedPlace place;

/// Create a copy of PlaceEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PrivatePlaceEntryCopyWith<PrivatePlaceEntry> get copyWith => _$PrivatePlaceEntryCopyWithImpl<PrivatePlaceEntry>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PrivatePlaceEntry&&(identical(other.place, place) || other.place == place));
}


@override
int get hashCode {
    return Object.hash(runtimeType,place);
}

@override
String toString() {
    return 'PlaceEntry.private(place: $place)';
}


}

/// @nodoc
abstract mixin class $PrivatePlaceEntryCopyWith<$Res> implements $PlaceEntryCopyWith<$Res> {
  factory $PrivatePlaceEntryCopyWith(PrivatePlaceEntry value, $Res Function(PrivatePlaceEntry) _then) = _$PrivatePlaceEntryCopyWithImpl;
@useResult
$Res call({
 SavedPlace place
});


$SavedPlaceCopyWith<$Res> get place;

}
/// @nodoc
class _$PrivatePlaceEntryCopyWithImpl<$Res>
    implements $PrivatePlaceEntryCopyWith<$Res> {
  _$PrivatePlaceEntryCopyWithImpl(this._self, this._then);

  final PrivatePlaceEntry _self;
  final $Res Function(PrivatePlaceEntry) _then;

/// Create a copy of PlaceEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? place = null,}) {
  return _then(PrivatePlaceEntry(
null == place ? _self.place : place // ignore: cast_nullable_to_non_nullable
as SavedPlace,
  ));
}

/// Create a copy of PlaceEntry
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SavedPlaceCopyWith<$Res> get place {
  
  return $SavedPlaceCopyWith<$Res>(_self.place, (value) {
    return _then(_self.copyWith(place: value));
  });
}
}

/// @nodoc


class SharedPlaceEntry extends PlaceEntry {
  const SharedPlaceEntry({required this.place, required this.groupName, required this.role, this.pinOrder}): super._();
  

@override final  GroupPlace place;
 final  String groupName;
/// Gates edit, delete and move (P-R36).
 final  GroupRole role;
/// The pin from `place_pins` (V-PL-4); null when not pinned.
 final  int? pinOrder;

/// Create a copy of PlaceEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SharedPlaceEntryCopyWith<SharedPlaceEntry> get copyWith => _$SharedPlaceEntryCopyWithImpl<SharedPlaceEntry>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SharedPlaceEntry&&(identical(other.place, place) || other.place == place)&&(identical(other.groupName, groupName) || other.groupName == groupName)&&(identical(other.role, role) || other.role == role)&&(identical(other.pinOrder, pinOrder) || other.pinOrder == pinOrder));
}


@override
int get hashCode {
    return Object.hash(runtimeType,place,groupName,role,pinOrder);
}

@override
String toString() {
    return 'PlaceEntry.shared(place: $place, groupName: $groupName, role: $role, pinOrder: $pinOrder)';
}


}

/// @nodoc
abstract mixin class $SharedPlaceEntryCopyWith<$Res> implements $PlaceEntryCopyWith<$Res> {
  factory $SharedPlaceEntryCopyWith(SharedPlaceEntry value, $Res Function(SharedPlaceEntry) _then) = _$SharedPlaceEntryCopyWithImpl;
@useResult
$Res call({
 GroupPlace place, String groupName, GroupRole role, int? pinOrder
});


$GroupPlaceCopyWith<$Res> get place;

}
/// @nodoc
class _$SharedPlaceEntryCopyWithImpl<$Res>
    implements $SharedPlaceEntryCopyWith<$Res> {
  _$SharedPlaceEntryCopyWithImpl(this._self, this._then);

  final SharedPlaceEntry _self;
  final $Res Function(SharedPlaceEntry) _then;

/// Create a copy of PlaceEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? place = null,Object? groupName = null,Object? role = null,Object? pinOrder = freezed,}) {
  return _then(SharedPlaceEntry(
place: null == place ? _self.place : place // ignore: cast_nullable_to_non_nullable
as GroupPlace,groupName: null == groupName ? _self.groupName : groupName // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as GroupRole,pinOrder: freezed == pinOrder ? _self.pinOrder : pinOrder // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

/// Create a copy of PlaceEntry
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GroupPlaceCopyWith<$Res> get place {
  
  return $GroupPlaceCopyWith<$Res>(_self.place, (value) {
    return _then(_self.copyWith(place: value));
  });
}
}

// dart format on
