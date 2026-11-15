import 'package:flutter/foundation.dart';

import 'package:navigatemyday/features/home/models/home_stop.dart';

/// Navigation map application options.
enum MapsAppPreference {
  appleMaps('Apple Maps'),
  googleMaps('Google Maps');

  const MapsAppPreference(this.label);

  final String label;
}

/// Calendar provider integrations.
enum CalendarSource {
  apple('Apple Calendar', 'Apple'),
  google('Google Calendar', 'Google'),
  microsoft('Microsoft Outlook', 'Microsoft');

  const CalendarSource(this.label, this.shortLabel);

  final String label;
  final String shortLabel;
}

/// Theme appearance selection.
enum AppThemePreference {
  system('System'),
  light('Light'),
  dark('Dark');

  const AppThemePreference(this.label);

  final String label;
}

/// Display contrast modes.
enum AppContrastPreference {
  standard('Standard'),
  high('High');

  const AppContrastPreference(this.label);

  final String label;
}

/// Layout density modes.
enum AppDensityPreference {
  comfortable('Comfortable'),
  compact('Compact');

  const AppDensityPreference(this.label);

  final String label;
}

/// App icon customization options.
enum AppIconOption {
  standard('Default'),
  monochrome('Monochrome'),
  founders("Founder's");

  const AppIconOption(this.label);

  final String label;
}

/// System authorization states for calendar access.
enum CalendarPermissionState {
  fullAccess('Full Access'),
  writeOnly('Write Only'),
  denied('Denied'),
  notDetermined('Not Determined');

  const CalendarPermissionState(this.label);

  final String label;
}

/// Metadata describing a single calendar from an active provider.
@immutable
class CalendarInfo {
  const CalendarInfo({
    required this.id,
    required this.name,
    required this.accountLabel,
    required this.colorValue,
    this.isWritable = true,
  });

  final String id;
  final String name;
  final String accountLabel;
  final int colorValue;
  final bool isWritable;

  CalendarInfo copyWith({
    String? id,
    String? name,
    String? accountLabel,
    int? colorValue,
    bool? isWritable,
  }) {
    return CalendarInfo(
      id: id ?? this.id,
      name: name ?? this.name,
      accountLabel: accountLabel ?? this.accountLabel,
      colorValue: colorValue ?? this.colorValue,
      isWritable: isWritable ?? this.isWritable,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CalendarInfo &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          accountLabel == other.accountLabel &&
          colorValue == other.colorValue &&
          isWritable == other.isWritable;

  @override
  int get hashCode =>
      Object.hash(id, name, accountLabel, colorValue, isWritable);
}

/// User's calendar selection within a provider (primary and additional calendars).
@immutable
class CalendarChoice {
  const CalendarChoice({
    required this.primaryId,
    this.extraIds = const <String>{},
  });

  final String primaryId;
  final Set<String> extraIds;

  CalendarChoice copyWith({
    String? primaryId,
    Set<String>? extraIds,
  }) {
    return CalendarChoice(
      primaryId: primaryId ?? this.primaryId,
      extraIds: extraIds ?? this.extraIds,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CalendarChoice &&
          runtimeType == other.runtimeType &&
          primaryId == other.primaryId &&
          setEquals(extraIds, other.extraIds);

  @override
  int get hashCode => Object.hash(primaryId, Object.hashAll(extraIds));
}

/// Central state controller managing application settings and user preferences.
class SettingsController extends ChangeNotifier {
  SettingsController({bool initialHasOnboarded = true})
      : _hasOnboarded = initialHasOnboarded {
    _initDefaultCalendars();
  }

  // Navigation settings
  TravelMode _defaultTravelMode = TravelMode.driving;
  MapsAppPreference _mapsApp = MapsAppPreference.appleMaps;
  bool _autoStartNavigation = false;
  bool _speakDestination = false;
  bool _leaveByReminders = true;
  bool _siriIntegrationEnabled = true;

  // Calendar settings
  CalendarSource _activeSource = CalendarSource.google;
  CalendarPermissionState _permissionState = CalendarPermissionState.fullAccess;
  bool _locationAlertsGranted = true;
  bool _notificationsGranted = true;
  late final Map<CalendarSource, CalendarChoice> _choicesBySource;
  late final Map<CalendarSource, List<CalendarInfo>> _calendarsBySource;

  // Assisted care settings
  bool _assistedCareEnabled = false;
  bool _simpleDisplay = true;
  bool _showLaterToday = true;
  String? _assistedGroupId;

  // Appearance settings
  AppThemePreference _themePreference = AppThemePreference.system;
  AppContrastPreference _contrastPreference = AppContrastPreference.standard;
  AppDensityPreference _densityPreference = AppDensityPreference.comfortable;
  bool _use24HourTime = false;
  bool _emphasizePlaces = false;
  bool _showPageBar = false;
  AppIconOption _appIcon = AppIconOption.standard;

  // Onboarding
  bool _hasOnboarded;

  // Navigation getters
  TravelMode get defaultTravelMode => _defaultTravelMode;
  MapsAppPreference get mapsApp => _mapsApp;
  bool get autoStartNavigation => _autoStartNavigation;
  bool get speakDestination => _speakDestination;
  bool get leaveByReminders => _leaveByReminders;
  bool get siriIntegrationEnabled => _siriIntegrationEnabled;

  // Calendar getters
  CalendarSource get activeSource => _activeSource;
  CalendarPermissionState get permissionState => _permissionState;
  bool get locationAlertsGranted => _locationAlertsGranted;
  bool get notificationsGranted => _notificationsGranted;
  Map<CalendarSource, CalendarChoice> get choicesBySource =>
      Map.unmodifiable(_choicesBySource);
  Map<CalendarSource, List<CalendarInfo>> get calendarsBySource =>
      Map.unmodifiable(_calendarsBySource);

  CalendarChoice get activeChoice =>
      _choicesBySource[_activeSource] ?? const CalendarChoice(primaryId: '');

  List<CalendarInfo> get activeCalendars =>
      _calendarsBySource[_activeSource] ?? const <CalendarInfo>[];

  // Assisted care getters
  bool get assistedCareEnabled => _assistedCareEnabled;
  bool get simpleDisplay => _simpleDisplay;
  bool get showLaterToday => _showLaterToday;
  String? get assistedGroupId => _assistedGroupId;

  // Appearance getters
  AppThemePreference get themePreference => _themePreference;
  AppContrastPreference get contrastPreference => _contrastPreference;
  AppDensityPreference get densityPreference => _densityPreference;
  bool get use24HourTime => _use24HourTime;
  bool get emphasizePlaces => _emphasizePlaces;
  bool get showPageBar => _showPageBar;
  AppIconOption get appIcon => _appIcon;

  // Onboarding getters
  bool get hasOnboarded => _hasOnboarded;

  // Navigation setters
  void setTravelMode(TravelMode mode) {
    if (_defaultTravelMode == mode) return;
    _defaultTravelMode = mode;
    notifyListeners();
  }

  void setMapsApp(MapsAppPreference app) {
    if (_mapsApp == app) return;
    _mapsApp = app;
    notifyListeners();
  }

  void setAutoStartNavigation(bool enabled) {
    if (_autoStartNavigation == enabled) return;
    _autoStartNavigation = enabled;
    notifyListeners();
  }

  void setSpeakDestination(bool enabled) {
    if (_speakDestination == enabled) return;
    _speakDestination = enabled;
    notifyListeners();
  }

  void setLeaveByReminders(bool enabled) {
    if (_leaveByReminders == enabled) return;
    _leaveByReminders = enabled;
    notifyListeners();
  }

  void setSiriIntegrationEnabled(bool enabled) {
    if (_siriIntegrationEnabled == enabled) return;
    _siriIntegrationEnabled = enabled;
    notifyListeners();
  }

  // Calendar setters
  void setCalendarSource(CalendarSource source) {
    if (_activeSource == source) return;
    _activeSource = source;
    notifyListeners();
  }

  void setPrimaryCalendar(String calendarId, {CalendarSource? source}) {
    final targetSource = source ?? _activeSource;
    final currentChoice = _choicesBySource[targetSource] ??
        CalendarChoice(primaryId: calendarId);

    final updatedExtras = Set<String>.from(currentChoice.extraIds)
      ..remove(calendarId);

    _choicesBySource[targetSource] = currentChoice.copyWith(
      primaryId: calendarId,
      extraIds: updatedExtras,
    );
    notifyListeners();
  }

  void toggleExtraCalendar(
    String calendarId, {
    CalendarSource? source,
    bool? enabled,
  }) {
    final targetSource = source ?? _activeSource;
    final currentChoice = _choicesBySource[targetSource] ??
        CalendarChoice(primaryId: calendarId);

    if (currentChoice.primaryId == calendarId) {
      return;
    }

    final updatedExtras = Set<String>.from(currentChoice.extraIds);
    final shouldBeSelected = enabled ?? !updatedExtras.contains(calendarId);

    if (shouldBeSelected) {
      updatedExtras.add(calendarId);
    } else {
      updatedExtras.remove(calendarId);
    }

    _choicesBySource[targetSource] =
        currentChoice.copyWith(extraIds: updatedExtras);
    notifyListeners();
  }

  void setPermissionState(CalendarPermissionState state) {
    if (_permissionState == state) return;
    _permissionState = state;
    notifyListeners();
  }

  void setLocationAlertsGranted(bool granted) {
    if (_locationAlertsGranted == granted) return;
    _locationAlertsGranted = granted;
    notifyListeners();
  }

  void setNotificationsGranted(bool granted) {
    if (_notificationsGranted == granted) return;
    _notificationsGranted = granted;
    notifyListeners();
  }

  // Appearance setters
  void setThemePreference(AppThemePreference preference) {
    if (_themePreference == preference) return;
    _themePreference = preference;
    notifyListeners();
  }

  void setContrastPreference(AppContrastPreference preference) {
    if (_contrastPreference == preference) return;
    _contrastPreference = preference;
    notifyListeners();
  }

  void setDensityPreference(AppDensityPreference preference) {
    if (_densityPreference == preference) return;
    _densityPreference = preference;
    notifyListeners();
  }

  void setUse24HourTime(bool value) {
    if (_use24HourTime == value) return;
    _use24HourTime = value;
    notifyListeners();
  }

  void setEmphasizePlaces(bool value) {
    if (_emphasizePlaces == value) return;
    _emphasizePlaces = value;
    notifyListeners();
  }

  void setShowPageBar(bool value) {
    if (_showPageBar == value) return;
    _showPageBar = value;
    notifyListeners();
  }

  void setAppIcon(AppIconOption option) {
    if (_appIcon == option) return;
    _appIcon = option;
    notifyListeners();
  }

  // Assisted care setters
  void setAssistedCareEnabled(bool enabled) {
    if (_assistedCareEnabled == enabled) return;
    _assistedCareEnabled = enabled;
    notifyListeners();
  }

  void setSimpleDisplay(bool value) {
    if (_simpleDisplay == value) return;
    _simpleDisplay = value;
    notifyListeners();
  }

  void setShowLaterToday(bool value) {
    if (_showLaterToday == value) return;
    _showLaterToday = value;
    notifyListeners();
  }

  void setAssistedGroupId(String? groupId) {
    if (_assistedGroupId == groupId) return;
    _assistedGroupId = groupId;
    notifyListeners();
  }

  // Onboarding setters
  void completeOnboarding() {
    if (_hasOnboarded) return;
    _hasOnboarded = true;
    notifyListeners();
  }

  void replayOnboarding() {
    if (!_hasOnboarded) return;
    _hasOnboarded = false;
    notifyListeners();
  }

  void setHasOnboarded(bool value) {
    if (_hasOnboarded == value) return;
    _hasOnboarded = value;
    notifyListeners();
  }

  // Default sample calendars and choices
  void _initDefaultCalendars() {
    _calendarsBySource = {
      CalendarSource.apple: const [
        CalendarInfo(
          id: 'apple_work',
          name: 'Work',
          accountLabel: 'iCloud',
          colorValue: 0xFF2563EB,
          isWritable: true,
        ),
        CalendarInfo(
          id: 'apple_personal',
          name: 'Personal',
          accountLabel: 'iCloud',
          colorValue: 0xFF10B981,
          isWritable: true,
        ),
        CalendarInfo(
          id: 'apple_holidays',
          name: 'US Holidays',
          accountLabel: 'Subscribed',
          colorValue: 0xFFF59E0B,
          isWritable: false,
        ),
      ],
      CalendarSource.google: const [
        CalendarInfo(
          id: 'google_primary',
          name: 'Primary',
          accountLabel: 'alex@fenna.tech',
          colorValue: 0xFF2563EB,
          isWritable: true,
        ),
        CalendarInfo(
          id: 'google_family',
          name: 'Family',
          accountLabel: 'alex@fenna.tech',
          colorValue: 0xFF8B5CF6,
          isWritable: true,
        ),
        CalendarInfo(
          id: 'google_holidays',
          name: 'Holidays in United States',
          accountLabel: 'Holidays',
          colorValue: 0xFFEC4899,
          isWritable: false,
        ),
      ],
      CalendarSource.microsoft: const [
        CalendarInfo(
          id: 'ms_calendar',
          name: 'Calendar',
          accountLabel: 'alex@outlook.com',
          colorValue: 0xFF0078D4,
          isWritable: true,
        ),
        CalendarInfo(
          id: 'ms_projects',
          name: 'Projects',
          accountLabel: 'alex@outlook.com',
          colorValue: 0xFF059669,
          isWritable: true,
        ),
        CalendarInfo(
          id: 'ms_holidays',
          name: 'United States Holidays',
          accountLabel: 'Subscribed',
          colorValue: 0xFFD97706,
          isWritable: false,
        ),
      ],
    };

    _choicesBySource = {
      CalendarSource.apple: const CalendarChoice(
        primaryId: 'apple_personal',
        extraIds: {'apple_work'},
      ),
      CalendarSource.google: const CalendarChoice(
        primaryId: 'google_primary',
        extraIds: {'google_family'},
      ),
      CalendarSource.microsoft: const CalendarChoice(
        primaryId: 'ms_calendar',
        extraIds: {'ms_projects'},
      ),
    };
  }
}
