// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'account_status.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AccountStatus {

 CalendarSource get source; CalendarConnection get connection;/// The signed-in account, when known.
 ProviderAccount? get account;/// Why the last restore, connect or sync failed (for the message next to
/// the state). Cleared by the next success.
 AppFailure? get lastFailure;
/// Create a copy of AccountStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountStatusCopyWith<AccountStatus> get copyWith => _$AccountStatusCopyWithImpl<AccountStatus>(this as AccountStatus, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AccountStatus;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountStatus&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.connection, _this.connection) || other.connection == _this.connection)&&(identical(other.account, _this.account) || other.account == _this.account)&&(identical(other.lastFailure, _this.lastFailure) || other.lastFailure == _this.lastFailure));
}


@override
int get hashCode {
  final _this = this as AccountStatus;
  return Object.hash(runtimeType,_this.source,_this.connection,_this.account,_this.lastFailure);
}

@override
String toString() {
  final _this = this as AccountStatus;
  return 'AccountStatus(source: ${_this.source}, connection: ${_this.connection}, account: ${_this.account}, lastFailure: ${_this.lastFailure})';
}


}

/// @nodoc
abstract mixin class $AccountStatusCopyWith<$Res>  {
  factory $AccountStatusCopyWith(AccountStatus value, $Res Function(AccountStatus) _then) = _$AccountStatusCopyWithImpl;
@useResult
$Res call({
 CalendarSource source, CalendarConnection connection, ProviderAccount? account, AppFailure? lastFailure
});


$ProviderAccountCopyWith<$Res>? get account;

}
/// @nodoc
class _$AccountStatusCopyWithImpl<$Res>
    implements $AccountStatusCopyWith<$Res> {
  _$AccountStatusCopyWithImpl(this._self, this._then);

  final AccountStatus _self;
  final $Res Function(AccountStatus) _then;

/// Create a copy of AccountStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? source = null,Object? connection = null,Object? account = freezed,Object? lastFailure = freezed,}) {
  return _then(AccountStatus(
source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as CalendarSource,connection: null == connection ? _self.connection : connection // ignore: cast_nullable_to_non_nullable
as CalendarConnection,account: freezed == account ? _self.account : account // ignore: cast_nullable_to_non_nullable
as ProviderAccount?,lastFailure: freezed == lastFailure ? _self.lastFailure : lastFailure // ignore: cast_nullable_to_non_nullable
as AppFailure?,
  ));
}
/// Create a copy of AccountStatus
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProviderAccountCopyWith<$Res>? get account {
    if (_self.account == null) {
    return null;
  }

  return $ProviderAccountCopyWith<$Res>(_self.account!, (value) {
    return _then(_self.copyWith(account: value));
  });
}
}


/// Adds pattern-matching-related methods to [AccountStatus].
extension AccountStatusPatterns on AccountStatus {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AccountStatus value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AccountStatus() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AccountStatus value)  $default,){
final _that = this;
switch (_that) {
case _AccountStatus():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AccountStatus value)?  $default,){
final _that = this;
switch (_that) {
case _AccountStatus() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( CalendarSource source,  CalendarConnection connection,  ProviderAccount? account,  AppFailure? lastFailure)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AccountStatus() when $default != null:
return $default(_that.source,_that.connection,_that.account,_that.lastFailure);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( CalendarSource source,  CalendarConnection connection,  ProviderAccount? account,  AppFailure? lastFailure)  $default,) {final _that = this;
switch (_that) {
case _AccountStatus():
return $default(_that.source,_that.connection,_that.account,_that.lastFailure);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( CalendarSource source,  CalendarConnection connection,  ProviderAccount? account,  AppFailure? lastFailure)?  $default,) {final _that = this;
switch (_that) {
case _AccountStatus() when $default != null:
return $default(_that.source,_that.connection,_that.account,_that.lastFailure);case _:
  return null;

}
}

}

/// @nodoc


class _AccountStatus implements AccountStatus {
  const _AccountStatus({required this.source, required this.connection, this.account, this.lastFailure});
  

@override final  CalendarSource source;
@override final  CalendarConnection connection;
/// The signed-in account, when known.
@override final  ProviderAccount? account;
/// Why the last restore, connect or sync failed (for the message next to
/// the state). Cleared by the next success.
@override final  AppFailure? lastFailure;

/// Create a copy of AccountStatus
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountStatusCopyWith<_AccountStatus> get copyWith => __$AccountStatusCopyWithImpl<_AccountStatus>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountStatus&&(identical(other.source, source) || other.source == source)&&(identical(other.connection, connection) || other.connection == connection)&&(identical(other.account, account) || other.account == account)&&(identical(other.lastFailure, lastFailure) || other.lastFailure == lastFailure));
}


@override
int get hashCode {
    return Object.hash(runtimeType,source,connection,account,lastFailure);
}

@override
String toString() {
    return 'AccountStatus(source: $source, connection: $connection, account: $account, lastFailure: $lastFailure)';
}


}

/// @nodoc
abstract mixin class _$AccountStatusCopyWith<$Res> implements $AccountStatusCopyWith<$Res> {
  factory _$AccountStatusCopyWith(_AccountStatus value, $Res Function(_AccountStatus) _then) = __$AccountStatusCopyWithImpl;
@override @useResult
$Res call({
 CalendarSource source, CalendarConnection connection, ProviderAccount? account, AppFailure? lastFailure
});


@override $ProviderAccountCopyWith<$Res>? get account;

}
/// @nodoc
class __$AccountStatusCopyWithImpl<$Res>
    implements _$AccountStatusCopyWith<$Res> {
  __$AccountStatusCopyWithImpl(this._self, this._then);

  final _AccountStatus _self;
  final $Res Function(_AccountStatus) _then;

/// Create a copy of AccountStatus
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? source = null,Object? connection = null,Object? account = freezed,Object? lastFailure = freezed,}) {
  return _then(_AccountStatus(
source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as CalendarSource,connection: null == connection ? _self.connection : connection // ignore: cast_nullable_to_non_nullable
as CalendarConnection,account: freezed == account ? _self.account : account // ignore: cast_nullable_to_non_nullable
as ProviderAccount?,lastFailure: freezed == lastFailure ? _self.lastFailure : lastFailure // ignore: cast_nullable_to_non_nullable
as AppFailure?,
  ));
}

/// Create a copy of AccountStatus
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProviderAccountCopyWith<$Res>? get account {
    if (_self.account == null) {
    return null;
  }

  return $ProviderAccountCopyWith<$Res>(_self.account!, (value) {
    return _then(_self.copyWith(account: value));
  });
}
}

// dart format on
