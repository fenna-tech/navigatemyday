// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'home_stops_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$HomeStopsState {

 bool get hasCalendarAccess;/// True until Home knows what to show: the calendar access is not read
/// yet, or (with full access) the events cache has not emitted yet
/// (V-HOME-12).
 bool get isLoading; List<HomeStop> get stops;
/// Create a copy of HomeStopsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HomeStopsStateCopyWith<HomeStopsState> get copyWith => _$HomeStopsStateCopyWithImpl<HomeStopsState>(this as HomeStopsState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as HomeStopsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HomeStopsState&&(identical(other.hasCalendarAccess, _this.hasCalendarAccess) || other.hasCalendarAccess == _this.hasCalendarAccess)&&(identical(other.isLoading, _this.isLoading) || other.isLoading == _this.isLoading)&&const DeepCollectionEquality().equals(other.stops, _this.stops));
}


@override
int get hashCode {
  final _this = this as HomeStopsState;
  return Object.hash(runtimeType,_this.hasCalendarAccess,_this.isLoading,const DeepCollectionEquality().hash(_this.stops));
}

@override
String toString() {
  final _this = this as HomeStopsState;
  return 'HomeStopsState(hasCalendarAccess: ${_this.hasCalendarAccess}, isLoading: ${_this.isLoading}, stops: ${_this.stops})';
}


}

/// @nodoc
abstract mixin class $HomeStopsStateCopyWith<$Res>  {
  factory $HomeStopsStateCopyWith(HomeStopsState value, $Res Function(HomeStopsState) _then) = _$HomeStopsStateCopyWithImpl;
@useResult
$Res call({
 bool hasCalendarAccess, bool isLoading, List<HomeStop> stops
});




}
/// @nodoc
class _$HomeStopsStateCopyWithImpl<$Res>
    implements $HomeStopsStateCopyWith<$Res> {
  _$HomeStopsStateCopyWithImpl(this._self, this._then);

  final HomeStopsState _self;
  final $Res Function(HomeStopsState) _then;

/// Create a copy of HomeStopsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? hasCalendarAccess = null,Object? isLoading = null,Object? stops = null,}) {
  return _then(HomeStopsState(
hasCalendarAccess: null == hasCalendarAccess ? _self.hasCalendarAccess : hasCalendarAccess // ignore: cast_nullable_to_non_nullable
as bool,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,stops: null == stops ? _self.stops : stops // ignore: cast_nullable_to_non_nullable
as List<HomeStop>,
  ));
}

}


/// Adds pattern-matching-related methods to [HomeStopsState].
extension HomeStopsStatePatterns on HomeStopsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HomeStopsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HomeStopsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HomeStopsState value)  $default,){
final _that = this;
switch (_that) {
case _HomeStopsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HomeStopsState value)?  $default,){
final _that = this;
switch (_that) {
case _HomeStopsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool hasCalendarAccess,  bool isLoading,  List<HomeStop> stops)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HomeStopsState() when $default != null:
return $default(_that.hasCalendarAccess,_that.isLoading,_that.stops);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool hasCalendarAccess,  bool isLoading,  List<HomeStop> stops)  $default,) {final _that = this;
switch (_that) {
case _HomeStopsState():
return $default(_that.hasCalendarAccess,_that.isLoading,_that.stops);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool hasCalendarAccess,  bool isLoading,  List<HomeStop> stops)?  $default,) {final _that = this;
switch (_that) {
case _HomeStopsState() when $default != null:
return $default(_that.hasCalendarAccess,_that.isLoading,_that.stops);case _:
  return null;

}
}

}

/// @nodoc


class _HomeStopsState implements HomeStopsState {
  const _HomeStopsState({required this.hasCalendarAccess, this.isLoading = false, this.stops = const <HomeStop>[]});
  

@override final  bool hasCalendarAccess;
/// True until Home knows what to show: the calendar access is not read
/// yet, or (with full access) the events cache has not emitted yet
/// (V-HOME-12).
@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  List<HomeStop> stops;

/// Create a copy of HomeStopsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HomeStopsStateCopyWith<_HomeStopsState> get copyWith => __$HomeStopsStateCopyWithImpl<_HomeStopsState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HomeStopsState&&(identical(other.hasCalendarAccess, hasCalendarAccess) || other.hasCalendarAccess == hasCalendarAccess)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&const DeepCollectionEquality().equals(other.stops, stops));
}


@override
int get hashCode {
    return Object.hash(runtimeType,hasCalendarAccess,isLoading,const DeepCollectionEquality().hash(stops));
}

@override
String toString() {
    return 'HomeStopsState(hasCalendarAccess: $hasCalendarAccess, isLoading: $isLoading, stops: $stops)';
}


}

/// @nodoc
abstract mixin class _$HomeStopsStateCopyWith<$Res> implements $HomeStopsStateCopyWith<$Res> {
  factory _$HomeStopsStateCopyWith(_HomeStopsState value, $Res Function(_HomeStopsState) _then) = __$HomeStopsStateCopyWithImpl;
@override @useResult
$Res call({
 bool hasCalendarAccess, bool isLoading, List<HomeStop> stops
});




}
/// @nodoc
class __$HomeStopsStateCopyWithImpl<$Res>
    implements _$HomeStopsStateCopyWith<$Res> {
  __$HomeStopsStateCopyWithImpl(this._self, this._then);

  final _HomeStopsState _self;
  final $Res Function(_HomeStopsState) _then;

/// Create a copy of HomeStopsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? hasCalendarAccess = null,Object? isLoading = null,Object? stops = null,}) {
  return _then(_HomeStopsState(
hasCalendarAccess: null == hasCalendarAccess ? _self.hasCalendarAccess : hasCalendarAccess // ignore: cast_nullable_to_non_nullable
as bool,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,stops: null == stops ? _self.stops : stops // ignore: cast_nullable_to_non_nullable
as List<HomeStop>,
  ));
}


}

// dart format on
