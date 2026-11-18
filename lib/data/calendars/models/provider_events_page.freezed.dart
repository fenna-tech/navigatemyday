// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'provider_events_page.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ProviderEventsPage {

/// Events to insert or replace, keyed by [CalendarEvent.id].
 List<CalendarEvent> get upserts;/// Ids of events the provider deleted or cancelled (Google
/// `status: cancelled`, Graph `@removed` or `isCancelled`).
 Set<String> get removedIds;/// The cursor for the next incremental call (Google `nextSyncToken`, Graph
/// `@odata.deltaLink`), or null when the provider gave none.
 String? get nextSyncToken;/// True when [upserts] is a complete snapshot of the requested window, not
/// a delta: the call had no sync token, or the token had expired and the
/// provider refetched in full. The cache then replaces every row of the
/// calendar instead of merging.
 bool get fullResync;
/// Create a copy of ProviderEventsPage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProviderEventsPageCopyWith<ProviderEventsPage> get copyWith => _$ProviderEventsPageCopyWithImpl<ProviderEventsPage>(this as ProviderEventsPage, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ProviderEventsPage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProviderEventsPage&&const DeepCollectionEquality().equals(other.upserts, _this.upserts)&&const DeepCollectionEquality().equals(other.removedIds, _this.removedIds)&&(identical(other.nextSyncToken, _this.nextSyncToken) || other.nextSyncToken == _this.nextSyncToken)&&(identical(other.fullResync, _this.fullResync) || other.fullResync == _this.fullResync));
}


@override
int get hashCode {
  final _this = this as ProviderEventsPage;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.upserts),const DeepCollectionEquality().hash(_this.removedIds),_this.nextSyncToken,_this.fullResync);
}

@override
String toString() {
  final _this = this as ProviderEventsPage;
  return 'ProviderEventsPage(upserts: ${_this.upserts}, removedIds: ${_this.removedIds}, nextSyncToken: ${_this.nextSyncToken}, fullResync: ${_this.fullResync})';
}


}

/// @nodoc
abstract mixin class $ProviderEventsPageCopyWith<$Res>  {
  factory $ProviderEventsPageCopyWith(ProviderEventsPage value, $Res Function(ProviderEventsPage) _then) = _$ProviderEventsPageCopyWithImpl;
@useResult
$Res call({
 List<CalendarEvent> upserts, Set<String> removedIds, String? nextSyncToken, bool fullResync
});




}
/// @nodoc
class _$ProviderEventsPageCopyWithImpl<$Res>
    implements $ProviderEventsPageCopyWith<$Res> {
  _$ProviderEventsPageCopyWithImpl(this._self, this._then);

  final ProviderEventsPage _self;
  final $Res Function(ProviderEventsPage) _then;

/// Create a copy of ProviderEventsPage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? upserts = null,Object? removedIds = null,Object? nextSyncToken = freezed,Object? fullResync = null,}) {
  return _then(ProviderEventsPage(
upserts: null == upserts ? _self.upserts : upserts // ignore: cast_nullable_to_non_nullable
as List<CalendarEvent>,removedIds: null == removedIds ? _self.removedIds : removedIds // ignore: cast_nullable_to_non_nullable
as Set<String>,nextSyncToken: freezed == nextSyncToken ? _self.nextSyncToken : nextSyncToken // ignore: cast_nullable_to_non_nullable
as String?,fullResync: null == fullResync ? _self.fullResync : fullResync // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [ProviderEventsPage].
extension ProviderEventsPagePatterns on ProviderEventsPage {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProviderEventsPage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProviderEventsPage() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProviderEventsPage value)  $default,){
final _that = this;
switch (_that) {
case _ProviderEventsPage():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProviderEventsPage value)?  $default,){
final _that = this;
switch (_that) {
case _ProviderEventsPage() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<CalendarEvent> upserts,  Set<String> removedIds,  String? nextSyncToken,  bool fullResync)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProviderEventsPage() when $default != null:
return $default(_that.upserts,_that.removedIds,_that.nextSyncToken,_that.fullResync);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<CalendarEvent> upserts,  Set<String> removedIds,  String? nextSyncToken,  bool fullResync)  $default,) {final _that = this;
switch (_that) {
case _ProviderEventsPage():
return $default(_that.upserts,_that.removedIds,_that.nextSyncToken,_that.fullResync);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<CalendarEvent> upserts,  Set<String> removedIds,  String? nextSyncToken,  bool fullResync)?  $default,) {final _that = this;
switch (_that) {
case _ProviderEventsPage() when $default != null:
return $default(_that.upserts,_that.removedIds,_that.nextSyncToken,_that.fullResync);case _:
  return null;

}
}

}

/// @nodoc


class _ProviderEventsPage implements ProviderEventsPage {
  const _ProviderEventsPage({this.upserts = const <CalendarEvent>[], this.removedIds = const <String>{}, this.nextSyncToken, this.fullResync = false});
  

/// Events to insert or replace, keyed by [CalendarEvent.id].
@override@JsonKey() final  List<CalendarEvent> upserts;
/// Ids of events the provider deleted or cancelled (Google
/// `status: cancelled`, Graph `@removed` or `isCancelled`).
@override@JsonKey() final  Set<String> removedIds;
/// The cursor for the next incremental call (Google `nextSyncToken`, Graph
/// `@odata.deltaLink`), or null when the provider gave none.
@override final  String? nextSyncToken;
/// True when [upserts] is a complete snapshot of the requested window, not
/// a delta: the call had no sync token, or the token had expired and the
/// provider refetched in full. The cache then replaces every row of the
/// calendar instead of merging.
@override@JsonKey() final  bool fullResync;

/// Create a copy of ProviderEventsPage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProviderEventsPageCopyWith<_ProviderEventsPage> get copyWith => __$ProviderEventsPageCopyWithImpl<_ProviderEventsPage>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProviderEventsPage&&const DeepCollectionEquality().equals(other.upserts, upserts)&&const DeepCollectionEquality().equals(other.removedIds, removedIds)&&(identical(other.nextSyncToken, nextSyncToken) || other.nextSyncToken == nextSyncToken)&&(identical(other.fullResync, fullResync) || other.fullResync == fullResync));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(upserts),const DeepCollectionEquality().hash(removedIds),nextSyncToken,fullResync);
}

@override
String toString() {
    return 'ProviderEventsPage(upserts: $upserts, removedIds: $removedIds, nextSyncToken: $nextSyncToken, fullResync: $fullResync)';
}


}

/// @nodoc
abstract mixin class _$ProviderEventsPageCopyWith<$Res> implements $ProviderEventsPageCopyWith<$Res> {
  factory _$ProviderEventsPageCopyWith(_ProviderEventsPage value, $Res Function(_ProviderEventsPage) _then) = __$ProviderEventsPageCopyWithImpl;
@override @useResult
$Res call({
 List<CalendarEvent> upserts, Set<String> removedIds, String? nextSyncToken, bool fullResync
});




}
/// @nodoc
class __$ProviderEventsPageCopyWithImpl<$Res>
    implements _$ProviderEventsPageCopyWith<$Res> {
  __$ProviderEventsPageCopyWithImpl(this._self, this._then);

  final _ProviderEventsPage _self;
  final $Res Function(_ProviderEventsPage) _then;

/// Create a copy of ProviderEventsPage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? upserts = null,Object? removedIds = null,Object? nextSyncToken = freezed,Object? fullResync = null,}) {
  return _then(_ProviderEventsPage(
upserts: null == upserts ? _self.upserts : upserts // ignore: cast_nullable_to_non_nullable
as List<CalendarEvent>,removedIds: null == removedIds ? _self.removedIds : removedIds // ignore: cast_nullable_to_non_nullable
as Set<String>,nextSyncToken: freezed == nextSyncToken ? _self.nextSyncToken : nextSyncToken // ignore: cast_nullable_to_non_nullable
as String?,fullResync: null == fullResync ? _self.fullResync : fullResync // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
