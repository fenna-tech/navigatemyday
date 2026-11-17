import 'dart:convert';
import 'dart:developer' as developer;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart' show TargetPlatform;

import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/db/app_settings_table.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/settings/settings_repository.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

/// Maps a storage error to [AppFailure.storage]. Only the exception type is
/// kept: SQLite messages can quote stored values (group ids).
AppFailure mapSettingsStorageError(Object error) {
  if (error is AppFailure) return error;
  return AppFailure.storage(debugMessage: error.runtimeType.toString());
}

/// [SettingsRepository] over the drift [AppDatabase] (table `app_settings`, a
/// single row).
class DriftSettingsRepository implements SettingsRepository {
  /// [platform] picks the platform defaults (Maps app, calendar source) and
  /// [systemUses24HourTime] reads the OS clock format for the first-launch
  /// 24-hour default. Both are injected so tests and the provider decide.
  DriftSettingsRepository(
    this._db, {
    required this._platform,
    required this._systemUses24HourTime,
  });

  final AppDatabase _db;
  final TargetPlatform _platform;
  final bool Function() _systemUses24HourTime;

  /// True after a [load] failed and until a later [load] succeeds. Writes are
  /// refused meanwhile: the app runs on defaults then, and a save would
  /// overwrite the real stored row.
  bool _loadFailed = false;

  @override
  AppSettings get defaults => AppSettings.initial(
    platform: _platform,
    use24HourTime: _systemUses24HourTime(),
  );

  @override
  Future<Result<AppSettings, AppFailure>> load() async {
    try {
      final row = await _db.select(_db.storedSettings).getSingleOrNull();
      if (row != null) {
        final settings = _fromRow(row);
        _loadFailed = false;
        return Ok(settings);
      }
      _loadFailed = false;
      final initial = defaults;
      // Keep the OS-derived defaults from now on (Q15). A failed write must
      // not fail the load: the defaults are still right for this session.
      final saved = await save(initial);
      if (saved.isErr) {
        _log('first-run save failed: ${saved.errorOrNull.runtimeType}');
      }
      return Ok(initial);
    } on Object catch (e) {
      _loadFailed = true;
      _log('load failed: ${e.runtimeType}');
      return Err(mapSettingsStorageError(e));
    }
  }

  @override
  Future<Result<void, AppFailure>> save(AppSettings settings) async {
    if (_loadFailed) {
      _log('save refused: the last load failed');
      return const Err(AppFailure.storage(debugMessage: 'LoadFailed'));
    }
    try {
      await _db
          .into(_db.storedSettings)
          .insertOnConflictUpdate(_toCompanion(settings));
      return const Ok(null);
    } on Object catch (e) {
      return Err(mapSettingsStorageError(e));
    }
  }

  void _log(String message) =>
      developer.log(message, name: 'DriftSettingsRepository');

  AppSettings _fromRow(StoredSettingsRow row) {
    final fallback = defaults;
    final source =
        CalendarSource.tryParse(row.activeSource) ?? fallback.activeSource;
    return AppSettings(
      defaultTravelMode:
          _tryTravelMode(row.defaultTravelMode) ?? fallback.defaultTravelMode,
      // An unknown name, or one this platform cannot open (Apple Maps on
      // Android), reads as the platform default (S-R31).
      mapsApp: MapsAppPreference.resolve(
        _platform,
        MapsAppPreference.tryParse(row.mapsApp),
      ),
      leaveByReminders: row.leaveByReminders,
      leaveByLeadMinutes: normalizeLeaveByLead(row.leaveByLeadMinutes),
      announceDestination: row.announceDestination,
      // Apple Calendar is iOS only: a stored apple on another platform reads
      // as the platform default (Q7).
      activeSource: source.isAvailableOn(_platform)
          ? source
          : CalendarSource.platformDefault(_platform),
      choicesBySource: decodeCalendarChoices(row.calendarChoices),
      assistedCareEnabled: row.assistedCareEnabled,
      simpleDisplay: row.simpleDisplay,
      showLaterToday: row.showLaterToday,
      assistedGroupId: row.assistedGroupId,
      themePreference:
          AppThemePreference.tryParse(row.themePreference) ??
          fallback.themePreference,
      colorScheme:
          AppColorScheme.tryParse(row.colorScheme) ?? fallback.colorScheme,
      use24HourTime: row.use24HourTime,
      showPageBar: row.showPageBar,
      alwaysShowNavigation: row.alwaysShowNavigation,
      hasOnboarded: row.hasOnboarded,
    );
  }

  StoredSettingsCompanion _toCompanion(AppSettings s) =>
      StoredSettingsCompanion.insert(
        id: const Value(kStoredSettingsRowId),
        defaultTravelMode: Value(s.defaultTravelMode.name),
        mapsApp: s.mapsApp.name,
        leaveByReminders: Value(s.leaveByReminders),
        leaveByLeadMinutes: Value(s.leaveByLeadMinutes),
        announceDestination: Value(s.announceDestination),
        activeSource: s.activeSource.name,
        calendarChoices: Value(encodeCalendarChoices(s.choicesBySource)),
        assistedCareEnabled: Value(s.assistedCareEnabled),
        simpleDisplay: Value(s.simpleDisplay),
        showLaterToday: Value(s.showLaterToday),
        assistedGroupId: Value(s.assistedGroupId),
        themePreference: Value(s.themePreference.name),
        colorScheme: Value(s.colorScheme.name),
        use24HourTime: s.use24HourTime,
        showPageBar: Value(s.showPageBar),
        alwaysShowNavigation: Value(s.alwaysShowNavigation),
        hasOnboarded: Value(s.hasOnboarded),
      );
}

TravelMode? _tryTravelMode(String name) {
  for (final mode in TravelMode.values) {
    if (mode.name == name) return mode;
  }
  return null;
}

/// The JSON stored in `calendar_choices`: source name to the choice, with the
/// extras sorted so the text is stable.
String encodeCalendarChoices(Map<CalendarSource, CalendarChoice> choices) {
  return jsonEncode({
    for (final entry in choices.entries)
      entry.key.name: {
        'primaryId': entry.value.primaryId,
        'extraIds': entry.value.extraIds.toList()..sort(),
      },
  });
}

/// Reads [encodeCalendarChoices] output. Anything unreadable (not JSON, wrong
/// shape, an unknown source name, a malformed entry) is skipped, so the
/// affected source simply has no choice: an unknown stored value reads as the
/// default (S-R43).
Map<CalendarSource, CalendarChoice> decodeCalendarChoices(String stored) {
  final Object? decoded;
  try {
    decoded = jsonDecode(stored);
  } on FormatException {
    return const {};
  }
  if (decoded is! Map<String, dynamic>) return const {};
  final result = <CalendarSource, CalendarChoice>{};
  for (final entry in decoded.entries) {
    final source = CalendarSource.tryParse(entry.key);
    if (source == null) continue;
    try {
      result[source] = CalendarChoice.fromJson(
        entry.value as Map<String, dynamic>,
      );
    } on Object {
      continue;
    }
  }
  return result;
}
