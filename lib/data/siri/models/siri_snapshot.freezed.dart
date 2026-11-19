// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'siri_snapshot.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SiriSnapshot {

 int get version;/// UTC; serialized as ISO-8601 with `Z`.
 DateTime get updatedAt;/// A `MapsAppPreference` enum name (`appleMaps`, `googleMaps`).
 String get mapsApp;/// Settings > Announce destination (M12). Always written. When true, Siri
/// replies with, and CarPlay speaks, the entries' [SiriStop.announcement]
/// (built by Dart; Swift only speaks it).
 bool get announce;/// Written as an explicit `null` when there is none.
 SiriStop? get nextStop;/// Siri's stops: the first 3 of the chosen stop list that have a `url`
/// (B12). `nextStop` is `stops.first`, or `null`. Always written, `[]`
/// when none.
 List<SiriStop> get stops; List<SiriPlace> get places;/// CarPlay's "Upcoming" section: at most 3 stops (M10). Always written,
/// empty when none.
 List<SiriCarStop> get upcomingStops;/// CarPlay's "Places" section (M10). Always written, empty when none.
 List<SiriCarPlace> get carPlaces;
/// Create a copy of SiriSnapshot
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SiriSnapshotCopyWith<SiriSnapshot> get copyWith => _$SiriSnapshotCopyWithImpl<SiriSnapshot>(this as SiriSnapshot, _$identity);

  /// Serializes this SiriSnapshot to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SiriSnapshot;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SiriSnapshot&&(identical(other.version, _this.version) || other.version == _this.version)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.mapsApp, _this.mapsApp) || other.mapsApp == _this.mapsApp)&&(identical(other.announce, _this.announce) || other.announce == _this.announce)&&(identical(other.nextStop, _this.nextStop) || other.nextStop == _this.nextStop)&&const DeepCollectionEquality().equals(other.stops, _this.stops)&&const DeepCollectionEquality().equals(other.places, _this.places)&&const DeepCollectionEquality().equals(other.upcomingStops, _this.upcomingStops)&&const DeepCollectionEquality().equals(other.carPlaces, _this.carPlaces));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SiriSnapshot;
  return Object.hash(runtimeType,_this.version,_this.updatedAt,_this.mapsApp,_this.announce,_this.nextStop,const DeepCollectionEquality().hash(_this.stops),const DeepCollectionEquality().hash(_this.places),const DeepCollectionEquality().hash(_this.upcomingStops),const DeepCollectionEquality().hash(_this.carPlaces));
}

@override
String toString() {
  final _this = this as SiriSnapshot;
  return 'SiriSnapshot(version: ${_this.version}, updatedAt: ${_this.updatedAt}, mapsApp: ${_this.mapsApp}, announce: ${_this.announce}, nextStop: ${_this.nextStop}, stops: ${_this.stops}, places: ${_this.places}, upcomingStops: ${_this.upcomingStops}, carPlaces: ${_this.carPlaces})';
}


}

/// @nodoc
abstract mixin class $SiriSnapshotCopyWith<$Res>  {
  factory $SiriSnapshotCopyWith(SiriSnapshot value, $Res Function(SiriSnapshot) _then) = _$SiriSnapshotCopyWithImpl;
@useResult
$Res call({
 int version, DateTime updatedAt, String mapsApp, bool announce, SiriStop? nextStop, List<SiriStop> stops, List<SiriPlace> places, List<SiriCarStop> upcomingStops, List<SiriCarPlace> carPlaces
});


$SiriStopCopyWith<$Res>? get nextStop;

}
/// @nodoc
class _$SiriSnapshotCopyWithImpl<$Res>
    implements $SiriSnapshotCopyWith<$Res> {
  _$SiriSnapshotCopyWithImpl(this._self, this._then);

  final SiriSnapshot _self;
  final $Res Function(SiriSnapshot) _then;

/// Create a copy of SiriSnapshot
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? version = null,Object? updatedAt = null,Object? mapsApp = null,Object? announce = null,Object? nextStop = freezed,Object? stops = null,Object? places = null,Object? upcomingStops = null,Object? carPlaces = null,}) {
  return _then(SiriSnapshot(
version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,mapsApp: null == mapsApp ? _self.mapsApp : mapsApp // ignore: cast_nullable_to_non_nullable
as String,announce: null == announce ? _self.announce : announce // ignore: cast_nullable_to_non_nullable
as bool,nextStop: freezed == nextStop ? _self.nextStop : nextStop // ignore: cast_nullable_to_non_nullable
as SiriStop?,stops: null == stops ? _self.stops : stops // ignore: cast_nullable_to_non_nullable
as List<SiriStop>,places: null == places ? _self.places : places // ignore: cast_nullable_to_non_nullable
as List<SiriPlace>,upcomingStops: null == upcomingStops ? _self.upcomingStops : upcomingStops // ignore: cast_nullable_to_non_nullable
as List<SiriCarStop>,carPlaces: null == carPlaces ? _self.carPlaces : carPlaces // ignore: cast_nullable_to_non_nullable
as List<SiriCarPlace>,
  ));
}
/// Create a copy of SiriSnapshot
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SiriStopCopyWith<$Res>? get nextStop {
    if (_self.nextStop == null) {
    return null;
  }

  return $SiriStopCopyWith<$Res>(_self.nextStop!, (value) {
    return _then(_self.copyWith(nextStop: value));
  });
}
}


/// Adds pattern-matching-related methods to [SiriSnapshot].
extension SiriSnapshotPatterns on SiriSnapshot {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SiriSnapshot value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SiriSnapshot() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SiriSnapshot value)  $default,){
final _that = this;
switch (_that) {
case _SiriSnapshot():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SiriSnapshot value)?  $default,){
final _that = this;
switch (_that) {
case _SiriSnapshot() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int version,  DateTime updatedAt,  String mapsApp,  bool announce,  SiriStop? nextStop,  List<SiriStop> stops,  List<SiriPlace> places,  List<SiriCarStop> upcomingStops,  List<SiriCarPlace> carPlaces)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SiriSnapshot() when $default != null:
return $default(_that.version,_that.updatedAt,_that.mapsApp,_that.announce,_that.nextStop,_that.stops,_that.places,_that.upcomingStops,_that.carPlaces);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int version,  DateTime updatedAt,  String mapsApp,  bool announce,  SiriStop? nextStop,  List<SiriStop> stops,  List<SiriPlace> places,  List<SiriCarStop> upcomingStops,  List<SiriCarPlace> carPlaces)  $default,) {final _that = this;
switch (_that) {
case _SiriSnapshot():
return $default(_that.version,_that.updatedAt,_that.mapsApp,_that.announce,_that.nextStop,_that.stops,_that.places,_that.upcomingStops,_that.carPlaces);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int version,  DateTime updatedAt,  String mapsApp,  bool announce,  SiriStop? nextStop,  List<SiriStop> stops,  List<SiriPlace> places,  List<SiriCarStop> upcomingStops,  List<SiriCarPlace> carPlaces)?  $default,) {final _that = this;
switch (_that) {
case _SiriSnapshot() when $default != null:
return $default(_that.version,_that.updatedAt,_that.mapsApp,_that.announce,_that.nextStop,_that.stops,_that.places,_that.upcomingStops,_that.carPlaces);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(explicitToJson: true)
class _SiriSnapshot extends SiriSnapshot {
  const _SiriSnapshot({this.version = SiriSnapshot.currentVersion, required this.updatedAt, required this.mapsApp, this.announce = false, required this.nextStop, this.stops = const <SiriStop>[], required this.places, this.upcomingStops = const <SiriCarStop>[], this.carPlaces = const <SiriCarPlace>[]}): super._();
  factory _SiriSnapshot.fromJson(Map<String, dynamic> json) => _$SiriSnapshotFromJson(json);

@override@JsonKey() final  int version;
/// UTC; serialized as ISO-8601 with `Z`.
@override final  DateTime updatedAt;
/// A `MapsAppPreference` enum name (`appleMaps`, `googleMaps`).
@override final  String mapsApp;
/// Settings > Announce destination (M12). Always written. When true, Siri
/// replies with, and CarPlay speaks, the entries' [SiriStop.announcement]
/// (built by Dart; Swift only speaks it).
@override@JsonKey() final  bool announce;
/// Written as an explicit `null` when there is none.
@override final  SiriStop? nextStop;
/// Siri's stops: the first 3 of the chosen stop list that have a `url`
/// (B12). `nextStop` is `stops.first`, or `null`. Always written, `[]`
/// when none.
@override@JsonKey() final  List<SiriStop> stops;
@override final  List<SiriPlace> places;
/// CarPlay's "Upcoming" section: at most 3 stops (M10). Always written,
/// empty when none.
@override@JsonKey() final  List<SiriCarStop> upcomingStops;
/// CarPlay's "Places" section (M10). Always written, empty when none.
@override@JsonKey() final  List<SiriCarPlace> carPlaces;

/// Create a copy of SiriSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SiriSnapshotCopyWith<_SiriSnapshot> get copyWith => __$SiriSnapshotCopyWithImpl<_SiriSnapshot>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SiriSnapshotToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SiriSnapshot&&(identical(other.version, version) || other.version == version)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.mapsApp, mapsApp) || other.mapsApp == mapsApp)&&(identical(other.announce, announce) || other.announce == announce)&&(identical(other.nextStop, nextStop) || other.nextStop == nextStop)&&const DeepCollectionEquality().equals(other.stops, stops)&&const DeepCollectionEquality().equals(other.places, places)&&const DeepCollectionEquality().equals(other.upcomingStops, upcomingStops)&&const DeepCollectionEquality().equals(other.carPlaces, carPlaces));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,version,updatedAt,mapsApp,announce,nextStop,const DeepCollectionEquality().hash(stops),const DeepCollectionEquality().hash(places),const DeepCollectionEquality().hash(upcomingStops),const DeepCollectionEquality().hash(carPlaces));
}

@override
String toString() {
    return 'SiriSnapshot(version: $version, updatedAt: $updatedAt, mapsApp: $mapsApp, announce: $announce, nextStop: $nextStop, stops: $stops, places: $places, upcomingStops: $upcomingStops, carPlaces: $carPlaces)';
}


}

/// @nodoc
abstract mixin class _$SiriSnapshotCopyWith<$Res> implements $SiriSnapshotCopyWith<$Res> {
  factory _$SiriSnapshotCopyWith(_SiriSnapshot value, $Res Function(_SiriSnapshot) _then) = __$SiriSnapshotCopyWithImpl;
@override @useResult
$Res call({
 int version, DateTime updatedAt, String mapsApp, bool announce, SiriStop? nextStop, List<SiriStop> stops, List<SiriPlace> places, List<SiriCarStop> upcomingStops, List<SiriCarPlace> carPlaces
});


@override $SiriStopCopyWith<$Res>? get nextStop;

}
/// @nodoc
class __$SiriSnapshotCopyWithImpl<$Res>
    implements _$SiriSnapshotCopyWith<$Res> {
  __$SiriSnapshotCopyWithImpl(this._self, this._then);

  final _SiriSnapshot _self;
  final $Res Function(_SiriSnapshot) _then;

/// Create a copy of SiriSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? version = null,Object? updatedAt = null,Object? mapsApp = null,Object? announce = null,Object? nextStop = freezed,Object? stops = null,Object? places = null,Object? upcomingStops = null,Object? carPlaces = null,}) {
  return _then(_SiriSnapshot(
version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,mapsApp: null == mapsApp ? _self.mapsApp : mapsApp // ignore: cast_nullable_to_non_nullable
as String,announce: null == announce ? _self.announce : announce // ignore: cast_nullable_to_non_nullable
as bool,nextStop: freezed == nextStop ? _self.nextStop : nextStop // ignore: cast_nullable_to_non_nullable
as SiriStop?,stops: null == stops ? _self.stops : stops // ignore: cast_nullable_to_non_nullable
as List<SiriStop>,places: null == places ? _self.places : places // ignore: cast_nullable_to_non_nullable
as List<SiriPlace>,upcomingStops: null == upcomingStops ? _self.upcomingStops : upcomingStops // ignore: cast_nullable_to_non_nullable
as List<SiriCarStop>,carPlaces: null == carPlaces ? _self.carPlaces : carPlaces // ignore: cast_nullable_to_non_nullable
as List<SiriCarPlace>,
  ));
}

/// Create a copy of SiriSnapshot
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SiriStopCopyWith<$Res>? get nextStop {
    if (_self.nextStop == null) {
    return null;
  }

  return $SiriStopCopyWith<$Res>(_self.nextStop!, (value) {
    return _then(_self.copyWith(nextStop: value));
  });
}
}


/// @nodoc
mixin _$SiriStopsUpdate {

 int get version;/// UTC; serialized as ISO-8601 with `Z`.
 DateTime get updatedAt;/// Written as an explicit `null` when there is none.
 SiriStop? get nextStop; List<SiriStop> get stops; List<SiriCarStop> get upcomingStops;
/// Create a copy of SiriStopsUpdate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SiriStopsUpdateCopyWith<SiriStopsUpdate> get copyWith => _$SiriStopsUpdateCopyWithImpl<SiriStopsUpdate>(this as SiriStopsUpdate, _$identity);

  /// Serializes this SiriStopsUpdate to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SiriStopsUpdate;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SiriStopsUpdate&&(identical(other.version, _this.version) || other.version == _this.version)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.nextStop, _this.nextStop) || other.nextStop == _this.nextStop)&&const DeepCollectionEquality().equals(other.stops, _this.stops)&&const DeepCollectionEquality().equals(other.upcomingStops, _this.upcomingStops));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SiriStopsUpdate;
  return Object.hash(runtimeType,_this.version,_this.updatedAt,_this.nextStop,const DeepCollectionEquality().hash(_this.stops),const DeepCollectionEquality().hash(_this.upcomingStops));
}

@override
String toString() {
  final _this = this as SiriStopsUpdate;
  return 'SiriStopsUpdate(version: ${_this.version}, updatedAt: ${_this.updatedAt}, nextStop: ${_this.nextStop}, stops: ${_this.stops}, upcomingStops: ${_this.upcomingStops})';
}


}

/// @nodoc
abstract mixin class $SiriStopsUpdateCopyWith<$Res>  {
  factory $SiriStopsUpdateCopyWith(SiriStopsUpdate value, $Res Function(SiriStopsUpdate) _then) = _$SiriStopsUpdateCopyWithImpl;
@useResult
$Res call({
 int version, DateTime updatedAt, SiriStop? nextStop, List<SiriStop> stops, List<SiriCarStop> upcomingStops
});


$SiriStopCopyWith<$Res>? get nextStop;

}
/// @nodoc
class _$SiriStopsUpdateCopyWithImpl<$Res>
    implements $SiriStopsUpdateCopyWith<$Res> {
  _$SiriStopsUpdateCopyWithImpl(this._self, this._then);

  final SiriStopsUpdate _self;
  final $Res Function(SiriStopsUpdate) _then;

/// Create a copy of SiriStopsUpdate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? version = null,Object? updatedAt = null,Object? nextStop = freezed,Object? stops = null,Object? upcomingStops = null,}) {
  return _then(SiriStopsUpdate(
version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,nextStop: freezed == nextStop ? _self.nextStop : nextStop // ignore: cast_nullable_to_non_nullable
as SiriStop?,stops: null == stops ? _self.stops : stops // ignore: cast_nullable_to_non_nullable
as List<SiriStop>,upcomingStops: null == upcomingStops ? _self.upcomingStops : upcomingStops // ignore: cast_nullable_to_non_nullable
as List<SiriCarStop>,
  ));
}
/// Create a copy of SiriStopsUpdate
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SiriStopCopyWith<$Res>? get nextStop {
    if (_self.nextStop == null) {
    return null;
  }

  return $SiriStopCopyWith<$Res>(_self.nextStop!, (value) {
    return _then(_self.copyWith(nextStop: value));
  });
}
}


/// Adds pattern-matching-related methods to [SiriStopsUpdate].
extension SiriStopsUpdatePatterns on SiriStopsUpdate {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SiriStopsUpdate value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SiriStopsUpdate() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SiriStopsUpdate value)  $default,){
final _that = this;
switch (_that) {
case _SiriStopsUpdate():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SiriStopsUpdate value)?  $default,){
final _that = this;
switch (_that) {
case _SiriStopsUpdate() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int version,  DateTime updatedAt,  SiriStop? nextStop,  List<SiriStop> stops,  List<SiriCarStop> upcomingStops)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SiriStopsUpdate() when $default != null:
return $default(_that.version,_that.updatedAt,_that.nextStop,_that.stops,_that.upcomingStops);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int version,  DateTime updatedAt,  SiriStop? nextStop,  List<SiriStop> stops,  List<SiriCarStop> upcomingStops)  $default,) {final _that = this;
switch (_that) {
case _SiriStopsUpdate():
return $default(_that.version,_that.updatedAt,_that.nextStop,_that.stops,_that.upcomingStops);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int version,  DateTime updatedAt,  SiriStop? nextStop,  List<SiriStop> stops,  List<SiriCarStop> upcomingStops)?  $default,) {final _that = this;
switch (_that) {
case _SiriStopsUpdate() when $default != null:
return $default(_that.version,_that.updatedAt,_that.nextStop,_that.stops,_that.upcomingStops);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(explicitToJson: true)
class _SiriStopsUpdate extends SiriStopsUpdate {
  const _SiriStopsUpdate({this.version = SiriSnapshot.currentVersion, required this.updatedAt, required this.nextStop, this.stops = const <SiriStop>[], this.upcomingStops = const <SiriCarStop>[]}): super._();
  factory _SiriStopsUpdate.fromJson(Map<String, dynamic> json) => _$SiriStopsUpdateFromJson(json);

@override@JsonKey() final  int version;
/// UTC; serialized as ISO-8601 with `Z`.
@override final  DateTime updatedAt;
/// Written as an explicit `null` when there is none.
@override final  SiriStop? nextStop;
@override@JsonKey() final  List<SiriStop> stops;
@override@JsonKey() final  List<SiriCarStop> upcomingStops;

/// Create a copy of SiriStopsUpdate
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SiriStopsUpdateCopyWith<_SiriStopsUpdate> get copyWith => __$SiriStopsUpdateCopyWithImpl<_SiriStopsUpdate>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SiriStopsUpdateToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SiriStopsUpdate&&(identical(other.version, version) || other.version == version)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.nextStop, nextStop) || other.nextStop == nextStop)&&const DeepCollectionEquality().equals(other.stops, stops)&&const DeepCollectionEquality().equals(other.upcomingStops, upcomingStops));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,version,updatedAt,nextStop,const DeepCollectionEquality().hash(stops),const DeepCollectionEquality().hash(upcomingStops));
}

@override
String toString() {
    return 'SiriStopsUpdate(version: $version, updatedAt: $updatedAt, nextStop: $nextStop, stops: $stops, upcomingStops: $upcomingStops)';
}


}

/// @nodoc
abstract mixin class _$SiriStopsUpdateCopyWith<$Res> implements $SiriStopsUpdateCopyWith<$Res> {
  factory _$SiriStopsUpdateCopyWith(_SiriStopsUpdate value, $Res Function(_SiriStopsUpdate) _then) = __$SiriStopsUpdateCopyWithImpl;
@override @useResult
$Res call({
 int version, DateTime updatedAt, SiriStop? nextStop, List<SiriStop> stops, List<SiriCarStop> upcomingStops
});


@override $SiriStopCopyWith<$Res>? get nextStop;

}
/// @nodoc
class __$SiriStopsUpdateCopyWithImpl<$Res>
    implements _$SiriStopsUpdateCopyWith<$Res> {
  __$SiriStopsUpdateCopyWithImpl(this._self, this._then);

  final _SiriStopsUpdate _self;
  final $Res Function(_SiriStopsUpdate) _then;

/// Create a copy of SiriStopsUpdate
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? version = null,Object? updatedAt = null,Object? nextStop = freezed,Object? stops = null,Object? upcomingStops = null,}) {
  return _then(_SiriStopsUpdate(
version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,nextStop: freezed == nextStop ? _self.nextStop : nextStop // ignore: cast_nullable_to_non_nullable
as SiriStop?,stops: null == stops ? _self.stops : stops // ignore: cast_nullable_to_non_nullable
as List<SiriStop>,upcomingStops: null == upcomingStops ? _self.upcomingStops : upcomingStops // ignore: cast_nullable_to_non_nullable
as List<SiriCarStop>,
  ));
}

/// Create a copy of SiriStopsUpdate
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SiriStopCopyWith<$Res>? get nextStop {
    if (_self.nextStop == null) {
    return null;
  }

  return $SiriStopCopyWith<$Res>(_self.nextStop!, (value) {
    return _then(_self.copyWith(nextStop: value));
  });
}
}


/// @nodoc
mixin _$SiriStop {

 String get title; String? get address; String get url;/// The sentence to speak (M12). Present only when the snapshot's
/// `announce` is true and the sentence is non-empty; an explicit `null`
/// otherwise.
 String? get announcement;/// The stop's start and end (B12), UTC on the wire; an explicit `null`
/// when unknown. Swift skips a stop whose end has passed.
 DateTime? get startsAt; DateTime? get endsAt;
/// Create a copy of SiriStop
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SiriStopCopyWith<SiriStop> get copyWith => _$SiriStopCopyWithImpl<SiriStop>(this as SiriStop, _$identity);

  /// Serializes this SiriStop to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SiriStop;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SiriStop&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.address, _this.address) || other.address == _this.address)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.announcement, _this.announcement) || other.announcement == _this.announcement)&&(identical(other.startsAt, _this.startsAt) || other.startsAt == _this.startsAt)&&(identical(other.endsAt, _this.endsAt) || other.endsAt == _this.endsAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SiriStop;
  return Object.hash(runtimeType,_this.title,_this.address,_this.url,_this.announcement,_this.startsAt,_this.endsAt);
}

@override
String toString() {
  final _this = this as SiriStop;
  return 'SiriStop(title: ${_this.title}, address: ${_this.address}, url: ${_this.url}, announcement: ${_this.announcement}, startsAt: ${_this.startsAt}, endsAt: ${_this.endsAt})';
}


}

/// @nodoc
abstract mixin class $SiriStopCopyWith<$Res>  {
  factory $SiriStopCopyWith(SiriStop value, $Res Function(SiriStop) _then) = _$SiriStopCopyWithImpl;
@useResult
$Res call({
 String title, String? address, String url, String? announcement, DateTime? startsAt, DateTime? endsAt
});




}
/// @nodoc
class _$SiriStopCopyWithImpl<$Res>
    implements $SiriStopCopyWith<$Res> {
  _$SiriStopCopyWithImpl(this._self, this._then);

  final SiriStop _self;
  final $Res Function(SiriStop) _then;

/// Create a copy of SiriStop
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? title = null,Object? address = freezed,Object? url = null,Object? announcement = freezed,Object? startsAt = freezed,Object? endsAt = freezed,}) {
  return _then(SiriStop(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,address: freezed == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String?,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,announcement: freezed == announcement ? _self.announcement : announcement // ignore: cast_nullable_to_non_nullable
as String?,startsAt: freezed == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,endsAt: freezed == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [SiriStop].
extension SiriStopPatterns on SiriStop {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SiriStop value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SiriStop() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SiriStop value)  $default,){
final _that = this;
switch (_that) {
case _SiriStop():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SiriStop value)?  $default,){
final _that = this;
switch (_that) {
case _SiriStop() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String title,  String? address,  String url,  String? announcement,  DateTime? startsAt,  DateTime? endsAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SiriStop() when $default != null:
return $default(_that.title,_that.address,_that.url,_that.announcement,_that.startsAt,_that.endsAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String title,  String? address,  String url,  String? announcement,  DateTime? startsAt,  DateTime? endsAt)  $default,) {final _that = this;
switch (_that) {
case _SiriStop():
return $default(_that.title,_that.address,_that.url,_that.announcement,_that.startsAt,_that.endsAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String title,  String? address,  String url,  String? announcement,  DateTime? startsAt,  DateTime? endsAt)?  $default,) {final _that = this;
switch (_that) {
case _SiriStop() when $default != null:
return $default(_that.title,_that.address,_that.url,_that.announcement,_that.startsAt,_that.endsAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SiriStop implements SiriStop {
  const _SiriStop({required this.title, this.address, required this.url, this.announcement, this.startsAt, this.endsAt});
  factory _SiriStop.fromJson(Map<String, dynamic> json) => _$SiriStopFromJson(json);

@override final  String title;
@override final  String? address;
@override final  String url;
/// The sentence to speak (M12). Present only when the snapshot's
/// `announce` is true and the sentence is non-empty; an explicit `null`
/// otherwise.
@override final  String? announcement;
/// The stop's start and end (B12), UTC on the wire; an explicit `null`
/// when unknown. Swift skips a stop whose end has passed.
@override final  DateTime? startsAt;
@override final  DateTime? endsAt;

/// Create a copy of SiriStop
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SiriStopCopyWith<_SiriStop> get copyWith => __$SiriStopCopyWithImpl<_SiriStop>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SiriStopToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SiriStop&&(identical(other.title, title) || other.title == title)&&(identical(other.address, address) || other.address == address)&&(identical(other.url, url) || other.url == url)&&(identical(other.announcement, announcement) || other.announcement == announcement)&&(identical(other.startsAt, startsAt) || other.startsAt == startsAt)&&(identical(other.endsAt, endsAt) || other.endsAt == endsAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,title,address,url,announcement,startsAt,endsAt);
}

@override
String toString() {
    return 'SiriStop(title: $title, address: $address, url: $url, announcement: $announcement, startsAt: $startsAt, endsAt: $endsAt)';
}


}

/// @nodoc
abstract mixin class _$SiriStopCopyWith<$Res> implements $SiriStopCopyWith<$Res> {
  factory _$SiriStopCopyWith(_SiriStop value, $Res Function(_SiriStop) _then) = __$SiriStopCopyWithImpl;
@override @useResult
$Res call({
 String title, String? address, String url, String? announcement, DateTime? startsAt, DateTime? endsAt
});




}
/// @nodoc
class __$SiriStopCopyWithImpl<$Res>
    implements _$SiriStopCopyWith<$Res> {
  __$SiriStopCopyWithImpl(this._self, this._then);

  final _SiriStop _self;
  final $Res Function(_SiriStop) _then;

/// Create a copy of SiriStop
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? title = null,Object? address = freezed,Object? url = null,Object? announcement = freezed,Object? startsAt = freezed,Object? endsAt = freezed,}) {
  return _then(_SiriStop(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,address: freezed == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String?,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,announcement: freezed == announcement ? _self.announcement : announcement // ignore: cast_nullable_to_non_nullable
as String?,startsAt: freezed == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,endsAt: freezed == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$SiriPlace {

 String get id; String get name; String? get address; String get url;/// See [SiriStop.announcement].
 String? get announcement;
/// Create a copy of SiriPlace
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SiriPlaceCopyWith<SiriPlace> get copyWith => _$SiriPlaceCopyWithImpl<SiriPlace>(this as SiriPlace, _$identity);

  /// Serializes this SiriPlace to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SiriPlace;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SiriPlace&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.address, _this.address) || other.address == _this.address)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.announcement, _this.announcement) || other.announcement == _this.announcement));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SiriPlace;
  return Object.hash(runtimeType,_this.id,_this.name,_this.address,_this.url,_this.announcement);
}

@override
String toString() {
  final _this = this as SiriPlace;
  return 'SiriPlace(id: ${_this.id}, name: ${_this.name}, address: ${_this.address}, url: ${_this.url}, announcement: ${_this.announcement})';
}


}

/// @nodoc
abstract mixin class $SiriPlaceCopyWith<$Res>  {
  factory $SiriPlaceCopyWith(SiriPlace value, $Res Function(SiriPlace) _then) = _$SiriPlaceCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? address, String url, String? announcement
});




}
/// @nodoc
class _$SiriPlaceCopyWithImpl<$Res>
    implements $SiriPlaceCopyWith<$Res> {
  _$SiriPlaceCopyWithImpl(this._self, this._then);

  final SiriPlace _self;
  final $Res Function(SiriPlace) _then;

/// Create a copy of SiriPlace
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? address = freezed,Object? url = null,Object? announcement = freezed,}) {
  return _then(SiriPlace(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,address: freezed == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String?,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,announcement: freezed == announcement ? _self.announcement : announcement // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [SiriPlace].
extension SiriPlacePatterns on SiriPlace {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SiriPlace value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SiriPlace() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SiriPlace value)  $default,){
final _that = this;
switch (_that) {
case _SiriPlace():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SiriPlace value)?  $default,){
final _that = this;
switch (_that) {
case _SiriPlace() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String? address,  String url,  String? announcement)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SiriPlace() when $default != null:
return $default(_that.id,_that.name,_that.address,_that.url,_that.announcement);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String? address,  String url,  String? announcement)  $default,) {final _that = this;
switch (_that) {
case _SiriPlace():
return $default(_that.id,_that.name,_that.address,_that.url,_that.announcement);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String? address,  String url,  String? announcement)?  $default,) {final _that = this;
switch (_that) {
case _SiriPlace() when $default != null:
return $default(_that.id,_that.name,_that.address,_that.url,_that.announcement);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SiriPlace implements SiriPlace {
  const _SiriPlace({required this.id, required this.name, this.address, required this.url, this.announcement});
  factory _SiriPlace.fromJson(Map<String, dynamic> json) => _$SiriPlaceFromJson(json);

@override final  String id;
@override final  String name;
@override final  String? address;
@override final  String url;
/// See [SiriStop.announcement].
@override final  String? announcement;

/// Create a copy of SiriPlace
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SiriPlaceCopyWith<_SiriPlace> get copyWith => __$SiriPlaceCopyWithImpl<_SiriPlace>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SiriPlaceToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SiriPlace&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.address, address) || other.address == address)&&(identical(other.url, url) || other.url == url)&&(identical(other.announcement, announcement) || other.announcement == announcement));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,address,url,announcement);
}

@override
String toString() {
    return 'SiriPlace(id: $id, name: $name, address: $address, url: $url, announcement: $announcement)';
}


}

/// @nodoc
abstract mixin class _$SiriPlaceCopyWith<$Res> implements $SiriPlaceCopyWith<$Res> {
  factory _$SiriPlaceCopyWith(_SiriPlace value, $Res Function(_SiriPlace) _then) = __$SiriPlaceCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? address, String url, String? announcement
});




}
/// @nodoc
class __$SiriPlaceCopyWithImpl<$Res>
    implements _$SiriPlaceCopyWith<$Res> {
  __$SiriPlaceCopyWithImpl(this._self, this._then);

  final _SiriPlace _self;
  final $Res Function(_SiriPlace) _then;

/// Create a copy of SiriPlace
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? address = freezed,Object? url = null,Object? announcement = freezed,}) {
  return _then(_SiriPlace(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,address: freezed == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String?,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,announcement: freezed == announcement ? _self.announcement : announcement // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$SiriCarStop {

 String get title; String? get address; String get timeLabel; String get carUrl; String? get carFallbackUrl;/// See [SiriStop.announcement].
 String? get announcement;/// The stop's start and end (B12), UTC on the wire; an explicit `null`
/// when unknown. Swift skips a stop whose end has passed.
 DateTime? get startsAt; DateTime? get endsAt;
/// Create a copy of SiriCarStop
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SiriCarStopCopyWith<SiriCarStop> get copyWith => _$SiriCarStopCopyWithImpl<SiriCarStop>(this as SiriCarStop, _$identity);

  /// Serializes this SiriCarStop to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SiriCarStop;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SiriCarStop&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.address, _this.address) || other.address == _this.address)&&(identical(other.timeLabel, _this.timeLabel) || other.timeLabel == _this.timeLabel)&&(identical(other.carUrl, _this.carUrl) || other.carUrl == _this.carUrl)&&(identical(other.carFallbackUrl, _this.carFallbackUrl) || other.carFallbackUrl == _this.carFallbackUrl)&&(identical(other.announcement, _this.announcement) || other.announcement == _this.announcement)&&(identical(other.startsAt, _this.startsAt) || other.startsAt == _this.startsAt)&&(identical(other.endsAt, _this.endsAt) || other.endsAt == _this.endsAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SiriCarStop;
  return Object.hash(runtimeType,_this.title,_this.address,_this.timeLabel,_this.carUrl,_this.carFallbackUrl,_this.announcement,_this.startsAt,_this.endsAt);
}

@override
String toString() {
  final _this = this as SiriCarStop;
  return 'SiriCarStop(title: ${_this.title}, address: ${_this.address}, timeLabel: ${_this.timeLabel}, carUrl: ${_this.carUrl}, carFallbackUrl: ${_this.carFallbackUrl}, announcement: ${_this.announcement}, startsAt: ${_this.startsAt}, endsAt: ${_this.endsAt})';
}


}

/// @nodoc
abstract mixin class $SiriCarStopCopyWith<$Res>  {
  factory $SiriCarStopCopyWith(SiriCarStop value, $Res Function(SiriCarStop) _then) = _$SiriCarStopCopyWithImpl;
@useResult
$Res call({
 String title, String? address, String timeLabel, String carUrl, String? carFallbackUrl, String? announcement, DateTime? startsAt, DateTime? endsAt
});




}
/// @nodoc
class _$SiriCarStopCopyWithImpl<$Res>
    implements $SiriCarStopCopyWith<$Res> {
  _$SiriCarStopCopyWithImpl(this._self, this._then);

  final SiriCarStop _self;
  final $Res Function(SiriCarStop) _then;

/// Create a copy of SiriCarStop
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? title = null,Object? address = freezed,Object? timeLabel = null,Object? carUrl = null,Object? carFallbackUrl = freezed,Object? announcement = freezed,Object? startsAt = freezed,Object? endsAt = freezed,}) {
  return _then(SiriCarStop(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,address: freezed == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String?,timeLabel: null == timeLabel ? _self.timeLabel : timeLabel // ignore: cast_nullable_to_non_nullable
as String,carUrl: null == carUrl ? _self.carUrl : carUrl // ignore: cast_nullable_to_non_nullable
as String,carFallbackUrl: freezed == carFallbackUrl ? _self.carFallbackUrl : carFallbackUrl // ignore: cast_nullable_to_non_nullable
as String?,announcement: freezed == announcement ? _self.announcement : announcement // ignore: cast_nullable_to_non_nullable
as String?,startsAt: freezed == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,endsAt: freezed == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [SiriCarStop].
extension SiriCarStopPatterns on SiriCarStop {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SiriCarStop value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SiriCarStop() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SiriCarStop value)  $default,){
final _that = this;
switch (_that) {
case _SiriCarStop():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SiriCarStop value)?  $default,){
final _that = this;
switch (_that) {
case _SiriCarStop() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String title,  String? address,  String timeLabel,  String carUrl,  String? carFallbackUrl,  String? announcement,  DateTime? startsAt,  DateTime? endsAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SiriCarStop() when $default != null:
return $default(_that.title,_that.address,_that.timeLabel,_that.carUrl,_that.carFallbackUrl,_that.announcement,_that.startsAt,_that.endsAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String title,  String? address,  String timeLabel,  String carUrl,  String? carFallbackUrl,  String? announcement,  DateTime? startsAt,  DateTime? endsAt)  $default,) {final _that = this;
switch (_that) {
case _SiriCarStop():
return $default(_that.title,_that.address,_that.timeLabel,_that.carUrl,_that.carFallbackUrl,_that.announcement,_that.startsAt,_that.endsAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String title,  String? address,  String timeLabel,  String carUrl,  String? carFallbackUrl,  String? announcement,  DateTime? startsAt,  DateTime? endsAt)?  $default,) {final _that = this;
switch (_that) {
case _SiriCarStop() when $default != null:
return $default(_that.title,_that.address,_that.timeLabel,_that.carUrl,_that.carFallbackUrl,_that.announcement,_that.startsAt,_that.endsAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SiriCarStop implements SiriCarStop {
  const _SiriCarStop({required this.title, this.address, required this.timeLabel, required this.carUrl, this.carFallbackUrl, this.announcement, this.startsAt, this.endsAt});
  factory _SiriCarStop.fromJson(Map<String, dynamic> json) => _$SiriCarStopFromJson(json);

@override final  String title;
@override final  String? address;
@override final  String timeLabel;
@override final  String carUrl;
@override final  String? carFallbackUrl;
/// See [SiriStop.announcement].
@override final  String? announcement;
/// The stop's start and end (B12), UTC on the wire; an explicit `null`
/// when unknown. Swift skips a stop whose end has passed.
@override final  DateTime? startsAt;
@override final  DateTime? endsAt;

/// Create a copy of SiriCarStop
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SiriCarStopCopyWith<_SiriCarStop> get copyWith => __$SiriCarStopCopyWithImpl<_SiriCarStop>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SiriCarStopToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SiriCarStop&&(identical(other.title, title) || other.title == title)&&(identical(other.address, address) || other.address == address)&&(identical(other.timeLabel, timeLabel) || other.timeLabel == timeLabel)&&(identical(other.carUrl, carUrl) || other.carUrl == carUrl)&&(identical(other.carFallbackUrl, carFallbackUrl) || other.carFallbackUrl == carFallbackUrl)&&(identical(other.announcement, announcement) || other.announcement == announcement)&&(identical(other.startsAt, startsAt) || other.startsAt == startsAt)&&(identical(other.endsAt, endsAt) || other.endsAt == endsAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,title,address,timeLabel,carUrl,carFallbackUrl,announcement,startsAt,endsAt);
}

@override
String toString() {
    return 'SiriCarStop(title: $title, address: $address, timeLabel: $timeLabel, carUrl: $carUrl, carFallbackUrl: $carFallbackUrl, announcement: $announcement, startsAt: $startsAt, endsAt: $endsAt)';
}


}

/// @nodoc
abstract mixin class _$SiriCarStopCopyWith<$Res> implements $SiriCarStopCopyWith<$Res> {
  factory _$SiriCarStopCopyWith(_SiriCarStop value, $Res Function(_SiriCarStop) _then) = __$SiriCarStopCopyWithImpl;
@override @useResult
$Res call({
 String title, String? address, String timeLabel, String carUrl, String? carFallbackUrl, String? announcement, DateTime? startsAt, DateTime? endsAt
});




}
/// @nodoc
class __$SiriCarStopCopyWithImpl<$Res>
    implements _$SiriCarStopCopyWith<$Res> {
  __$SiriCarStopCopyWithImpl(this._self, this._then);

  final _SiriCarStop _self;
  final $Res Function(_SiriCarStop) _then;

/// Create a copy of SiriCarStop
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? title = null,Object? address = freezed,Object? timeLabel = null,Object? carUrl = null,Object? carFallbackUrl = freezed,Object? announcement = freezed,Object? startsAt = freezed,Object? endsAt = freezed,}) {
  return _then(_SiriCarStop(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,address: freezed == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String?,timeLabel: null == timeLabel ? _self.timeLabel : timeLabel // ignore: cast_nullable_to_non_nullable
as String,carUrl: null == carUrl ? _self.carUrl : carUrl // ignore: cast_nullable_to_non_nullable
as String,carFallbackUrl: freezed == carFallbackUrl ? _self.carFallbackUrl : carFallbackUrl // ignore: cast_nullable_to_non_nullable
as String?,announcement: freezed == announcement ? _self.announcement : announcement // ignore: cast_nullable_to_non_nullable
as String?,startsAt: freezed == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,endsAt: freezed == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$SiriCarPlace {

 String get id; String get name; String? get address; String get carUrl; String? get carFallbackUrl;/// See [SiriStop.announcement].
 String? get announcement;
/// Create a copy of SiriCarPlace
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SiriCarPlaceCopyWith<SiriCarPlace> get copyWith => _$SiriCarPlaceCopyWithImpl<SiriCarPlace>(this as SiriCarPlace, _$identity);

  /// Serializes this SiriCarPlace to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SiriCarPlace;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SiriCarPlace&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.address, _this.address) || other.address == _this.address)&&(identical(other.carUrl, _this.carUrl) || other.carUrl == _this.carUrl)&&(identical(other.carFallbackUrl, _this.carFallbackUrl) || other.carFallbackUrl == _this.carFallbackUrl)&&(identical(other.announcement, _this.announcement) || other.announcement == _this.announcement));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SiriCarPlace;
  return Object.hash(runtimeType,_this.id,_this.name,_this.address,_this.carUrl,_this.carFallbackUrl,_this.announcement);
}

@override
String toString() {
  final _this = this as SiriCarPlace;
  return 'SiriCarPlace(id: ${_this.id}, name: ${_this.name}, address: ${_this.address}, carUrl: ${_this.carUrl}, carFallbackUrl: ${_this.carFallbackUrl}, announcement: ${_this.announcement})';
}


}

/// @nodoc
abstract mixin class $SiriCarPlaceCopyWith<$Res>  {
  factory $SiriCarPlaceCopyWith(SiriCarPlace value, $Res Function(SiriCarPlace) _then) = _$SiriCarPlaceCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? address, String carUrl, String? carFallbackUrl, String? announcement
});




}
/// @nodoc
class _$SiriCarPlaceCopyWithImpl<$Res>
    implements $SiriCarPlaceCopyWith<$Res> {
  _$SiriCarPlaceCopyWithImpl(this._self, this._then);

  final SiriCarPlace _self;
  final $Res Function(SiriCarPlace) _then;

/// Create a copy of SiriCarPlace
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? address = freezed,Object? carUrl = null,Object? carFallbackUrl = freezed,Object? announcement = freezed,}) {
  return _then(SiriCarPlace(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,address: freezed == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String?,carUrl: null == carUrl ? _self.carUrl : carUrl // ignore: cast_nullable_to_non_nullable
as String,carFallbackUrl: freezed == carFallbackUrl ? _self.carFallbackUrl : carFallbackUrl // ignore: cast_nullable_to_non_nullable
as String?,announcement: freezed == announcement ? _self.announcement : announcement // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [SiriCarPlace].
extension SiriCarPlacePatterns on SiriCarPlace {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SiriCarPlace value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SiriCarPlace() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SiriCarPlace value)  $default,){
final _that = this;
switch (_that) {
case _SiriCarPlace():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SiriCarPlace value)?  $default,){
final _that = this;
switch (_that) {
case _SiriCarPlace() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String? address,  String carUrl,  String? carFallbackUrl,  String? announcement)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SiriCarPlace() when $default != null:
return $default(_that.id,_that.name,_that.address,_that.carUrl,_that.carFallbackUrl,_that.announcement);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String? address,  String carUrl,  String? carFallbackUrl,  String? announcement)  $default,) {final _that = this;
switch (_that) {
case _SiriCarPlace():
return $default(_that.id,_that.name,_that.address,_that.carUrl,_that.carFallbackUrl,_that.announcement);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String? address,  String carUrl,  String? carFallbackUrl,  String? announcement)?  $default,) {final _that = this;
switch (_that) {
case _SiriCarPlace() when $default != null:
return $default(_that.id,_that.name,_that.address,_that.carUrl,_that.carFallbackUrl,_that.announcement);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SiriCarPlace implements SiriCarPlace {
  const _SiriCarPlace({required this.id, required this.name, this.address, required this.carUrl, this.carFallbackUrl, this.announcement});
  factory _SiriCarPlace.fromJson(Map<String, dynamic> json) => _$SiriCarPlaceFromJson(json);

@override final  String id;
@override final  String name;
@override final  String? address;
@override final  String carUrl;
@override final  String? carFallbackUrl;
/// See [SiriStop.announcement].
@override final  String? announcement;

/// Create a copy of SiriCarPlace
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SiriCarPlaceCopyWith<_SiriCarPlace> get copyWith => __$SiriCarPlaceCopyWithImpl<_SiriCarPlace>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SiriCarPlaceToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SiriCarPlace&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.address, address) || other.address == address)&&(identical(other.carUrl, carUrl) || other.carUrl == carUrl)&&(identical(other.carFallbackUrl, carFallbackUrl) || other.carFallbackUrl == carFallbackUrl)&&(identical(other.announcement, announcement) || other.announcement == announcement));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,address,carUrl,carFallbackUrl,announcement);
}

@override
String toString() {
    return 'SiriCarPlace(id: $id, name: $name, address: $address, carUrl: $carUrl, carFallbackUrl: $carFallbackUrl, announcement: $announcement)';
}


}

/// @nodoc
abstract mixin class _$SiriCarPlaceCopyWith<$Res> implements $SiriCarPlaceCopyWith<$Res> {
  factory _$SiriCarPlaceCopyWith(_SiriCarPlace value, $Res Function(_SiriCarPlace) _then) = __$SiriCarPlaceCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? address, String carUrl, String? carFallbackUrl, String? announcement
});




}
/// @nodoc
class __$SiriCarPlaceCopyWithImpl<$Res>
    implements _$SiriCarPlaceCopyWith<$Res> {
  __$SiriCarPlaceCopyWithImpl(this._self, this._then);

  final _SiriCarPlace _self;
  final $Res Function(_SiriCarPlace) _then;

/// Create a copy of SiriCarPlace
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? address = freezed,Object? carUrl = null,Object? carFallbackUrl = freezed,Object? announcement = freezed,}) {
  return _then(_SiriCarPlace(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,address: freezed == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String?,carUrl: null == carUrl ? _self.carUrl : carUrl // ignore: cast_nullable_to_non_nullable
as String,carFallbackUrl: freezed == carFallbackUrl ? _self.carFallbackUrl : carFallbackUrl // ignore: cast_nullable_to_non_nullable
as String?,announcement: freezed == announcement ? _self.announcement : announcement // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
