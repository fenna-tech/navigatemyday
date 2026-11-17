// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AppSettings {

// Navigation
 TravelMode get defaultTravelMode; MapsAppPreference get mapsApp; bool get leaveByReminders;/// Minutes before the leave-by time that the reminder fires; one of
/// [kLeaveByLeadChoices].
 int get leaveByLeadMinutes; bool get announceDestination;// Calendars
 CalendarSource get activeSource;/// One choice per source; a source with no entry has no choice yet.
 Map<CalendarSource, CalendarChoice> get choicesBySource;/// The calendar id new events are created in, per source (V-SET-10). May be
/// stale (unchecked, removed, read-only): read it through
/// `resolveDefaultCalendarId`. A source with no entry has none stored.
 Map<CalendarSource, String> get defaultCalendarIds;// Assisted care
 bool get assistedCareEnabled; bool get simpleDisplay; bool get showLaterToday; String? get assistedGroupId;// Appearance
 AppThemePreference get themePreference; AppColorScheme get colorScheme; bool get use24HourTime; bool get showPageBar; bool get alwaysShowNavigation;// Onboarding: false until onboarding is completed (S-R2).
 bool get hasOnboarded;/// The one-time Home coach mark was shown or skipped (V-ONB-9).
 bool get coachMarkSeen;
/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppSettingsCopyWith<AppSettings> get copyWith => _$AppSettingsCopyWithImpl<AppSettings>(this as AppSettings, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppSettings&&(identical(other.defaultTravelMode, defaultTravelMode) || other.defaultTravelMode == defaultTravelMode)&&(identical(other.mapsApp, mapsApp) || other.mapsApp == mapsApp)&&(identical(other.leaveByReminders, leaveByReminders) || other.leaveByReminders == leaveByReminders)&&(identical(other.leaveByLeadMinutes, leaveByLeadMinutes) || other.leaveByLeadMinutes == leaveByLeadMinutes)&&(identical(other.announceDestination, announceDestination) || other.announceDestination == announceDestination)&&(identical(other.activeSource, activeSource) || other.activeSource == activeSource)&&const DeepCollectionEquality().equals(other.choicesBySource, choicesBySource)&&const DeepCollectionEquality().equals(other.defaultCalendarIds, defaultCalendarIds)&&(identical(other.assistedCareEnabled, assistedCareEnabled) || other.assistedCareEnabled == assistedCareEnabled)&&(identical(other.simpleDisplay, simpleDisplay) || other.simpleDisplay == simpleDisplay)&&(identical(other.showLaterToday, showLaterToday) || other.showLaterToday == showLaterToday)&&(identical(other.assistedGroupId, assistedGroupId) || other.assistedGroupId == assistedGroupId)&&(identical(other.themePreference, themePreference) || other.themePreference == themePreference)&&(identical(other.colorScheme, colorScheme) || other.colorScheme == colorScheme)&&(identical(other.use24HourTime, use24HourTime) || other.use24HourTime == use24HourTime)&&(identical(other.showPageBar, showPageBar) || other.showPageBar == showPageBar)&&(identical(other.alwaysShowNavigation, alwaysShowNavigation) || other.alwaysShowNavigation == alwaysShowNavigation)&&(identical(other.hasOnboarded, hasOnboarded) || other.hasOnboarded == hasOnboarded)&&(identical(other.coachMarkSeen, coachMarkSeen) || other.coachMarkSeen == coachMarkSeen));
}


@override
int get hashCode => Object.hashAll([runtimeType,defaultTravelMode,mapsApp,leaveByReminders,leaveByLeadMinutes,announceDestination,activeSource,const DeepCollectionEquality().hash(choicesBySource),const DeepCollectionEquality().hash(defaultCalendarIds),assistedCareEnabled,simpleDisplay,showLaterToday,assistedGroupId,themePreference,colorScheme,use24HourTime,showPageBar,alwaysShowNavigation,hasOnboarded,coachMarkSeen]);

@override
String toString() {
  return 'AppSettings(defaultTravelMode: $defaultTravelMode, mapsApp: $mapsApp, leaveByReminders: $leaveByReminders, leaveByLeadMinutes: $leaveByLeadMinutes, announceDestination: $announceDestination, activeSource: $activeSource, choicesBySource: $choicesBySource, defaultCalendarIds: $defaultCalendarIds, assistedCareEnabled: $assistedCareEnabled, simpleDisplay: $simpleDisplay, showLaterToday: $showLaterToday, assistedGroupId: $assistedGroupId, themePreference: $themePreference, colorScheme: $colorScheme, use24HourTime: $use24HourTime, showPageBar: $showPageBar, alwaysShowNavigation: $alwaysShowNavigation, hasOnboarded: $hasOnboarded, coachMarkSeen: $coachMarkSeen)';
}


}

/// @nodoc
abstract mixin class $AppSettingsCopyWith<$Res>  {
  factory $AppSettingsCopyWith(AppSettings value, $Res Function(AppSettings) _then) = _$AppSettingsCopyWithImpl;
@useResult
$Res call({
 TravelMode defaultTravelMode, MapsAppPreference mapsApp, bool leaveByReminders, int leaveByLeadMinutes, bool announceDestination, CalendarSource activeSource, Map<CalendarSource, CalendarChoice> choicesBySource, Map<CalendarSource, String> defaultCalendarIds, bool assistedCareEnabled, bool simpleDisplay, bool showLaterToday, String? assistedGroupId, AppThemePreference themePreference, AppColorScheme colorScheme, bool use24HourTime, bool showPageBar, bool alwaysShowNavigation, bool hasOnboarded, bool coachMarkSeen
});




}
/// @nodoc
class _$AppSettingsCopyWithImpl<$Res>
    implements $AppSettingsCopyWith<$Res> {
  _$AppSettingsCopyWithImpl(this._self, this._then);

  final AppSettings _self;
  final $Res Function(AppSettings) _then;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? defaultTravelMode = null,Object? mapsApp = null,Object? leaveByReminders = null,Object? leaveByLeadMinutes = null,Object? announceDestination = null,Object? activeSource = null,Object? choicesBySource = null,Object? defaultCalendarIds = null,Object? assistedCareEnabled = null,Object? simpleDisplay = null,Object? showLaterToday = null,Object? assistedGroupId = freezed,Object? themePreference = null,Object? colorScheme = null,Object? use24HourTime = null,Object? showPageBar = null,Object? alwaysShowNavigation = null,Object? hasOnboarded = null,Object? coachMarkSeen = null,}) {
  return _then(_self.copyWith(
defaultTravelMode: null == defaultTravelMode ? _self.defaultTravelMode : defaultTravelMode // ignore: cast_nullable_to_non_nullable
as TravelMode,mapsApp: null == mapsApp ? _self.mapsApp : mapsApp // ignore: cast_nullable_to_non_nullable
as MapsAppPreference,leaveByReminders: null == leaveByReminders ? _self.leaveByReminders : leaveByReminders // ignore: cast_nullable_to_non_nullable
as bool,leaveByLeadMinutes: null == leaveByLeadMinutes ? _self.leaveByLeadMinutes : leaveByLeadMinutes // ignore: cast_nullable_to_non_nullable
as int,announceDestination: null == announceDestination ? _self.announceDestination : announceDestination // ignore: cast_nullable_to_non_nullable
as bool,activeSource: null == activeSource ? _self.activeSource : activeSource // ignore: cast_nullable_to_non_nullable
as CalendarSource,choicesBySource: null == choicesBySource ? _self.choicesBySource : choicesBySource // ignore: cast_nullable_to_non_nullable
as Map<CalendarSource, CalendarChoice>,defaultCalendarIds: null == defaultCalendarIds ? _self.defaultCalendarIds : defaultCalendarIds // ignore: cast_nullable_to_non_nullable
as Map<CalendarSource, String>,assistedCareEnabled: null == assistedCareEnabled ? _self.assistedCareEnabled : assistedCareEnabled // ignore: cast_nullable_to_non_nullable
as bool,simpleDisplay: null == simpleDisplay ? _self.simpleDisplay : simpleDisplay // ignore: cast_nullable_to_non_nullable
as bool,showLaterToday: null == showLaterToday ? _self.showLaterToday : showLaterToday // ignore: cast_nullable_to_non_nullable
as bool,assistedGroupId: freezed == assistedGroupId ? _self.assistedGroupId : assistedGroupId // ignore: cast_nullable_to_non_nullable
as String?,themePreference: null == themePreference ? _self.themePreference : themePreference // ignore: cast_nullable_to_non_nullable
as AppThemePreference,colorScheme: null == colorScheme ? _self.colorScheme : colorScheme // ignore: cast_nullable_to_non_nullable
as AppColorScheme,use24HourTime: null == use24HourTime ? _self.use24HourTime : use24HourTime // ignore: cast_nullable_to_non_nullable
as bool,showPageBar: null == showPageBar ? _self.showPageBar : showPageBar // ignore: cast_nullable_to_non_nullable
as bool,alwaysShowNavigation: null == alwaysShowNavigation ? _self.alwaysShowNavigation : alwaysShowNavigation // ignore: cast_nullable_to_non_nullable
as bool,hasOnboarded: null == hasOnboarded ? _self.hasOnboarded : hasOnboarded // ignore: cast_nullable_to_non_nullable
as bool,coachMarkSeen: null == coachMarkSeen ? _self.coachMarkSeen : coachMarkSeen // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [AppSettings].
extension AppSettingsPatterns on AppSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppSettings value)  $default,){
final _that = this;
switch (_that) {
case _AppSettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppSettings value)?  $default,){
final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( TravelMode defaultTravelMode,  MapsAppPreference mapsApp,  bool leaveByReminders,  int leaveByLeadMinutes,  bool announceDestination,  CalendarSource activeSource,  Map<CalendarSource, CalendarChoice> choicesBySource,  Map<CalendarSource, String> defaultCalendarIds,  bool assistedCareEnabled,  bool simpleDisplay,  bool showLaterToday,  String? assistedGroupId,  AppThemePreference themePreference,  AppColorScheme colorScheme,  bool use24HourTime,  bool showPageBar,  bool alwaysShowNavigation,  bool hasOnboarded,  bool coachMarkSeen)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that.defaultTravelMode,_that.mapsApp,_that.leaveByReminders,_that.leaveByLeadMinutes,_that.announceDestination,_that.activeSource,_that.choicesBySource,_that.defaultCalendarIds,_that.assistedCareEnabled,_that.simpleDisplay,_that.showLaterToday,_that.assistedGroupId,_that.themePreference,_that.colorScheme,_that.use24HourTime,_that.showPageBar,_that.alwaysShowNavigation,_that.hasOnboarded,_that.coachMarkSeen);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( TravelMode defaultTravelMode,  MapsAppPreference mapsApp,  bool leaveByReminders,  int leaveByLeadMinutes,  bool announceDestination,  CalendarSource activeSource,  Map<CalendarSource, CalendarChoice> choicesBySource,  Map<CalendarSource, String> defaultCalendarIds,  bool assistedCareEnabled,  bool simpleDisplay,  bool showLaterToday,  String? assistedGroupId,  AppThemePreference themePreference,  AppColorScheme colorScheme,  bool use24HourTime,  bool showPageBar,  bool alwaysShowNavigation,  bool hasOnboarded,  bool coachMarkSeen)  $default,) {final _that = this;
switch (_that) {
case _AppSettings():
return $default(_that.defaultTravelMode,_that.mapsApp,_that.leaveByReminders,_that.leaveByLeadMinutes,_that.announceDestination,_that.activeSource,_that.choicesBySource,_that.defaultCalendarIds,_that.assistedCareEnabled,_that.simpleDisplay,_that.showLaterToday,_that.assistedGroupId,_that.themePreference,_that.colorScheme,_that.use24HourTime,_that.showPageBar,_that.alwaysShowNavigation,_that.hasOnboarded,_that.coachMarkSeen);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( TravelMode defaultTravelMode,  MapsAppPreference mapsApp,  bool leaveByReminders,  int leaveByLeadMinutes,  bool announceDestination,  CalendarSource activeSource,  Map<CalendarSource, CalendarChoice> choicesBySource,  Map<CalendarSource, String> defaultCalendarIds,  bool assistedCareEnabled,  bool simpleDisplay,  bool showLaterToday,  String? assistedGroupId,  AppThemePreference themePreference,  AppColorScheme colorScheme,  bool use24HourTime,  bool showPageBar,  bool alwaysShowNavigation,  bool hasOnboarded,  bool coachMarkSeen)?  $default,) {final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that.defaultTravelMode,_that.mapsApp,_that.leaveByReminders,_that.leaveByLeadMinutes,_that.announceDestination,_that.activeSource,_that.choicesBySource,_that.defaultCalendarIds,_that.assistedCareEnabled,_that.simpleDisplay,_that.showLaterToday,_that.assistedGroupId,_that.themePreference,_that.colorScheme,_that.use24HourTime,_that.showPageBar,_that.alwaysShowNavigation,_that.hasOnboarded,_that.coachMarkSeen);case _:
  return null;

}
}

}

/// @nodoc


class _AppSettings extends AppSettings {
  const _AppSettings({this.defaultTravelMode = TravelMode.driving, required this.mapsApp, this.leaveByReminders = true, this.leaveByLeadMinutes = kDefaultLeaveByLeadMinutes, this.announceDestination = false, required this.activeSource, this.choicesBySource = const <CalendarSource, CalendarChoice>{}, this.defaultCalendarIds = const <CalendarSource, String>{}, this.assistedCareEnabled = false, this.simpleDisplay = true, this.showLaterToday = true, this.assistedGroupId, this.themePreference = AppThemePreference.system, this.colorScheme = AppColorScheme.earth, required this.use24HourTime, this.showPageBar = false, this.alwaysShowNavigation = false, this.hasOnboarded = false, this.coachMarkSeen = false}): super._();
  

// Navigation
@override@JsonKey() final  TravelMode defaultTravelMode;
@override final  MapsAppPreference mapsApp;
@override@JsonKey() final  bool leaveByReminders;
/// Minutes before the leave-by time that the reminder fires; one of
/// [kLeaveByLeadChoices].
@override@JsonKey() final  int leaveByLeadMinutes;
@override@JsonKey() final  bool announceDestination;
// Calendars
@override final  CalendarSource activeSource;
/// One choice per source; a source with no entry has no choice yet.
@override@JsonKey() final  Map<CalendarSource, CalendarChoice> choicesBySource;
/// The calendar id new events are created in, per source (V-SET-10). May be
/// stale (unchecked, removed, read-only): read it through
/// `resolveDefaultCalendarId`. A source with no entry has none stored.
@override@JsonKey() final  Map<CalendarSource, String> defaultCalendarIds;
// Assisted care
@override@JsonKey() final  bool assistedCareEnabled;
@override@JsonKey() final  bool simpleDisplay;
@override@JsonKey() final  bool showLaterToday;
@override final  String? assistedGroupId;
// Appearance
@override@JsonKey() final  AppThemePreference themePreference;
@override@JsonKey() final  AppColorScheme colorScheme;
@override final  bool use24HourTime;
@override@JsonKey() final  bool showPageBar;
@override@JsonKey() final  bool alwaysShowNavigation;
// Onboarding: false until onboarding is completed (S-R2).
@override@JsonKey() final  bool hasOnboarded;
/// The one-time Home coach mark was shown or skipped (V-ONB-9).
@override@JsonKey() final  bool coachMarkSeen;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppSettingsCopyWith<_AppSettings> get copyWith => __$AppSettingsCopyWithImpl<_AppSettings>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppSettings&&(identical(other.defaultTravelMode, defaultTravelMode) || other.defaultTravelMode == defaultTravelMode)&&(identical(other.mapsApp, mapsApp) || other.mapsApp == mapsApp)&&(identical(other.leaveByReminders, leaveByReminders) || other.leaveByReminders == leaveByReminders)&&(identical(other.leaveByLeadMinutes, leaveByLeadMinutes) || other.leaveByLeadMinutes == leaveByLeadMinutes)&&(identical(other.announceDestination, announceDestination) || other.announceDestination == announceDestination)&&(identical(other.activeSource, activeSource) || other.activeSource == activeSource)&&const DeepCollectionEquality().equals(other.choicesBySource, choicesBySource)&&const DeepCollectionEquality().equals(other.defaultCalendarIds, defaultCalendarIds)&&(identical(other.assistedCareEnabled, assistedCareEnabled) || other.assistedCareEnabled == assistedCareEnabled)&&(identical(other.simpleDisplay, simpleDisplay) || other.simpleDisplay == simpleDisplay)&&(identical(other.showLaterToday, showLaterToday) || other.showLaterToday == showLaterToday)&&(identical(other.assistedGroupId, assistedGroupId) || other.assistedGroupId == assistedGroupId)&&(identical(other.themePreference, themePreference) || other.themePreference == themePreference)&&(identical(other.colorScheme, colorScheme) || other.colorScheme == colorScheme)&&(identical(other.use24HourTime, use24HourTime) || other.use24HourTime == use24HourTime)&&(identical(other.showPageBar, showPageBar) || other.showPageBar == showPageBar)&&(identical(other.alwaysShowNavigation, alwaysShowNavigation) || other.alwaysShowNavigation == alwaysShowNavigation)&&(identical(other.hasOnboarded, hasOnboarded) || other.hasOnboarded == hasOnboarded)&&(identical(other.coachMarkSeen, coachMarkSeen) || other.coachMarkSeen == coachMarkSeen));
}


@override
int get hashCode => Object.hashAll([runtimeType,defaultTravelMode,mapsApp,leaveByReminders,leaveByLeadMinutes,announceDestination,activeSource,const DeepCollectionEquality().hash(choicesBySource),const DeepCollectionEquality().hash(defaultCalendarIds),assistedCareEnabled,simpleDisplay,showLaterToday,assistedGroupId,themePreference,colorScheme,use24HourTime,showPageBar,alwaysShowNavigation,hasOnboarded,coachMarkSeen]);

@override
String toString() {
  return 'AppSettings(defaultTravelMode: $defaultTravelMode, mapsApp: $mapsApp, leaveByReminders: $leaveByReminders, leaveByLeadMinutes: $leaveByLeadMinutes, announceDestination: $announceDestination, activeSource: $activeSource, choicesBySource: $choicesBySource, defaultCalendarIds: $defaultCalendarIds, assistedCareEnabled: $assistedCareEnabled, simpleDisplay: $simpleDisplay, showLaterToday: $showLaterToday, assistedGroupId: $assistedGroupId, themePreference: $themePreference, colorScheme: $colorScheme, use24HourTime: $use24HourTime, showPageBar: $showPageBar, alwaysShowNavigation: $alwaysShowNavigation, hasOnboarded: $hasOnboarded, coachMarkSeen: $coachMarkSeen)';
}


}

/// @nodoc
abstract mixin class _$AppSettingsCopyWith<$Res> implements $AppSettingsCopyWith<$Res> {
  factory _$AppSettingsCopyWith(_AppSettings value, $Res Function(_AppSettings) _then) = __$AppSettingsCopyWithImpl;
@override @useResult
$Res call({
 TravelMode defaultTravelMode, MapsAppPreference mapsApp, bool leaveByReminders, int leaveByLeadMinutes, bool announceDestination, CalendarSource activeSource, Map<CalendarSource, CalendarChoice> choicesBySource, Map<CalendarSource, String> defaultCalendarIds, bool assistedCareEnabled, bool simpleDisplay, bool showLaterToday, String? assistedGroupId, AppThemePreference themePreference, AppColorScheme colorScheme, bool use24HourTime, bool showPageBar, bool alwaysShowNavigation, bool hasOnboarded, bool coachMarkSeen
});




}
/// @nodoc
class __$AppSettingsCopyWithImpl<$Res>
    implements _$AppSettingsCopyWith<$Res> {
  __$AppSettingsCopyWithImpl(this._self, this._then);

  final _AppSettings _self;
  final $Res Function(_AppSettings) _then;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? defaultTravelMode = null,Object? mapsApp = null,Object? leaveByReminders = null,Object? leaveByLeadMinutes = null,Object? announceDestination = null,Object? activeSource = null,Object? choicesBySource = null,Object? defaultCalendarIds = null,Object? assistedCareEnabled = null,Object? simpleDisplay = null,Object? showLaterToday = null,Object? assistedGroupId = freezed,Object? themePreference = null,Object? colorScheme = null,Object? use24HourTime = null,Object? showPageBar = null,Object? alwaysShowNavigation = null,Object? hasOnboarded = null,Object? coachMarkSeen = null,}) {
  return _then(_AppSettings(
defaultTravelMode: null == defaultTravelMode ? _self.defaultTravelMode : defaultTravelMode // ignore: cast_nullable_to_non_nullable
as TravelMode,mapsApp: null == mapsApp ? _self.mapsApp : mapsApp // ignore: cast_nullable_to_non_nullable
as MapsAppPreference,leaveByReminders: null == leaveByReminders ? _self.leaveByReminders : leaveByReminders // ignore: cast_nullable_to_non_nullable
as bool,leaveByLeadMinutes: null == leaveByLeadMinutes ? _self.leaveByLeadMinutes : leaveByLeadMinutes // ignore: cast_nullable_to_non_nullable
as int,announceDestination: null == announceDestination ? _self.announceDestination : announceDestination // ignore: cast_nullable_to_non_nullable
as bool,activeSource: null == activeSource ? _self.activeSource : activeSource // ignore: cast_nullable_to_non_nullable
as CalendarSource,choicesBySource: null == choicesBySource ? _self.choicesBySource : choicesBySource // ignore: cast_nullable_to_non_nullable
as Map<CalendarSource, CalendarChoice>,defaultCalendarIds: null == defaultCalendarIds ? _self.defaultCalendarIds : defaultCalendarIds // ignore: cast_nullable_to_non_nullable
as Map<CalendarSource, String>,assistedCareEnabled: null == assistedCareEnabled ? _self.assistedCareEnabled : assistedCareEnabled // ignore: cast_nullable_to_non_nullable
as bool,simpleDisplay: null == simpleDisplay ? _self.simpleDisplay : simpleDisplay // ignore: cast_nullable_to_non_nullable
as bool,showLaterToday: null == showLaterToday ? _self.showLaterToday : showLaterToday // ignore: cast_nullable_to_non_nullable
as bool,assistedGroupId: freezed == assistedGroupId ? _self.assistedGroupId : assistedGroupId // ignore: cast_nullable_to_non_nullable
as String?,themePreference: null == themePreference ? _self.themePreference : themePreference // ignore: cast_nullable_to_non_nullable
as AppThemePreference,colorScheme: null == colorScheme ? _self.colorScheme : colorScheme // ignore: cast_nullable_to_non_nullable
as AppColorScheme,use24HourTime: null == use24HourTime ? _self.use24HourTime : use24HourTime // ignore: cast_nullable_to_non_nullable
as bool,showPageBar: null == showPageBar ? _self.showPageBar : showPageBar // ignore: cast_nullable_to_non_nullable
as bool,alwaysShowNavigation: null == alwaysShowNavigation ? _self.alwaysShowNavigation : alwaysShowNavigation // ignore: cast_nullable_to_non_nullable
as bool,hasOnboarded: null == hasOnboarded ? _self.hasOnboarded : hasOnboarded // ignore: cast_nullable_to_non_nullable
as bool,coachMarkSeen: null == coachMarkSeen ? _self.coachMarkSeen : coachMarkSeen // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
