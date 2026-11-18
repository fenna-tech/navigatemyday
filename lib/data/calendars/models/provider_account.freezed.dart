// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'provider_account.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ProviderAccount {

 CalendarSource get source;/// Stable provider-side identifier of the account (Google user id, MSAL
/// account identifier, or a fixed value for iCloud). Not shown to users.
 String get accountId;/// What the user recognises the account by: the e-mail or UPN, or
/// "iCloud" for Apple.
 String get label;
/// Create a copy of ProviderAccount
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProviderAccountCopyWith<ProviderAccount> get copyWith => _$ProviderAccountCopyWithImpl<ProviderAccount>(this as ProviderAccount, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ProviderAccount;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProviderAccount&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.label, _this.label) || other.label == _this.label));
}


@override
int get hashCode {
  final _this = this as ProviderAccount;
  return Object.hash(runtimeType,_this.source,_this.accountId,_this.label);
}

@override
String toString() {
  final _this = this as ProviderAccount;
  return 'ProviderAccount(source: ${_this.source}, accountId: ${_this.accountId}, label: ${_this.label})';
}


}

/// @nodoc
abstract mixin class $ProviderAccountCopyWith<$Res>  {
  factory $ProviderAccountCopyWith(ProviderAccount value, $Res Function(ProviderAccount) _then) = _$ProviderAccountCopyWithImpl;
@useResult
$Res call({
 CalendarSource source, String accountId, String label
});




}
/// @nodoc
class _$ProviderAccountCopyWithImpl<$Res>
    implements $ProviderAccountCopyWith<$Res> {
  _$ProviderAccountCopyWithImpl(this._self, this._then);

  final ProviderAccount _self;
  final $Res Function(ProviderAccount) _then;

/// Create a copy of ProviderAccount
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? source = null,Object? accountId = null,Object? label = null,}) {
  return _then(ProviderAccount(
source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as CalendarSource,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ProviderAccount].
extension ProviderAccountPatterns on ProviderAccount {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProviderAccount value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProviderAccount() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProviderAccount value)  $default,){
final _that = this;
switch (_that) {
case _ProviderAccount():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProviderAccount value)?  $default,){
final _that = this;
switch (_that) {
case _ProviderAccount() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( CalendarSource source,  String accountId,  String label)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProviderAccount() when $default != null:
return $default(_that.source,_that.accountId,_that.label);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( CalendarSource source,  String accountId,  String label)  $default,) {final _that = this;
switch (_that) {
case _ProviderAccount():
return $default(_that.source,_that.accountId,_that.label);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( CalendarSource source,  String accountId,  String label)?  $default,) {final _that = this;
switch (_that) {
case _ProviderAccount() when $default != null:
return $default(_that.source,_that.accountId,_that.label);case _:
  return null;

}
}

}

/// @nodoc


class _ProviderAccount implements ProviderAccount {
  const _ProviderAccount({required this.source, required this.accountId, required this.label});
  

@override final  CalendarSource source;
/// Stable provider-side identifier of the account (Google user id, MSAL
/// account identifier, or a fixed value for iCloud). Not shown to users.
@override final  String accountId;
/// What the user recognises the account by: the e-mail or UPN, or
/// "iCloud" for Apple.
@override final  String label;

/// Create a copy of ProviderAccount
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProviderAccountCopyWith<_ProviderAccount> get copyWith => __$ProviderAccountCopyWithImpl<_ProviderAccount>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProviderAccount&&(identical(other.source, source) || other.source == source)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.label, label) || other.label == label));
}


@override
int get hashCode {
    return Object.hash(runtimeType,source,accountId,label);
}

@override
String toString() {
    return 'ProviderAccount(source: $source, accountId: $accountId, label: $label)';
}


}

/// @nodoc
abstract mixin class _$ProviderAccountCopyWith<$Res> implements $ProviderAccountCopyWith<$Res> {
  factory _$ProviderAccountCopyWith(_ProviderAccount value, $Res Function(_ProviderAccount) _then) = __$ProviderAccountCopyWithImpl;
@override @useResult
$Res call({
 CalendarSource source, String accountId, String label
});




}
/// @nodoc
class __$ProviderAccountCopyWithImpl<$Res>
    implements _$ProviderAccountCopyWith<$Res> {
  __$ProviderAccountCopyWithImpl(this._self, this._then);

  final _ProviderAccount _self;
  final $Res Function(_ProviderAccount) _then;

/// Create a copy of ProviderAccount
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? source = null,Object? accountId = null,Object? label = null,}) {
  return _then(_ProviderAccount(
source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as CalendarSource,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
