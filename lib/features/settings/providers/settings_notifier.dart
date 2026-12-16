import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/settings/settings_repository.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/settings/providers/calendars_provider.dart';

export 'package:navigatemyday/data/settings/models/app_settings.dart';

// Hand-written (not `@riverpod`) on purpose: `settingsRepositoryProvider`
// reaches `drift_flutter` through the database provider, and any generator
// input that imports Flutter libraries hangs riverpod_generator's analyzer
// (see build.yaml). Same as the Places providers.

/// The settings loaded before the first frame (Settings S-R6).
///
/// `main()` reads them from the `SettingsRepository` before `runApp` and
/// overrides this provider; it throws when nobody did.
final initialSettingsProvider = Provider<AppSettings>(
  (ref) => throw UnimplementedError(
    'initialSettingsProvider must be overridden with the settings loaded at '
    'startup.',
  ),
);

/// The user's settings and the onboarding flag, written through to the
/// [SettingsRepository] on every change (S-R42).
///
/// Every setter skips a value that equals the current one (no state change,
/// no write). A failed write keeps the in-memory value and is only logged
/// (S-R44, Q19).
class SettingsNotifier extends Notifier<AppSettings> {
  /// True while onboarding is being replayed from Settings: `hasOnboarded` is
  /// `false` in memory only and is never written as `false` (S-R5, Q4).
  bool _replaying = false;

  SettingsRepository get _repository => ref.read(settingsRepositoryProvider);

  @override
  AppSettings build() {
    final initial = ref.watch(initialSettingsProvider);
    _replaying = false;

    // Stored choices may name calendars that no longer exist (S-R29, Q14);
    // prune them when the catalog is loaded. Reading starts the load.
    ref.listen(calendarsBySourceProvider, (_, next) {
      final catalog = next.value;
      if (catalog != null) _pruneAgainst(catalog);
    });
    // No loop: prune returns the identical instance when nothing changes, and
    // _update skips equal state, so the listen above cannot re-trigger itself.
    final catalog = ref.read(calendarsBySourceProvider).value;
    if (catalog == null) return initial;

    final pruned = pruneCalendarChoices(initial.choicesBySource, catalog);
    if (identical(pruned, initial.choicesBySource)) return initial;
    final next = initial.copyWith(choicesBySource: pruned);
    unawaited(_persist(next));
    return next;
  }

  void _pruneAgainst(Map<CalendarSource, List<CalendarInfo>> catalog) {
    final pruned = pruneCalendarChoices(state.choicesBySource, catalog);
    if (identical(pruned, state.choicesBySource)) return;
    _update(state.copyWith(choicesBySource: pruned));
  }

  /// Sets [next] as the state and writes it, unless it equals the state.
  void _update(AppSettings next) {
    if (next == state) return;
    state = next;
    unawaited(_persist(next));
  }

  Future<void> _persist(AppSettings settings) async {
    // A replay never stores `hasOnboarded = false` (S-R5, Q4).
    final toStore = _replaying && !settings.hasOnboarded
        ? settings.copyWith(hasOnboarded: true)
        : settings;
    try {
      final failure = (await _repository.save(toStore)).errorOrNull;
      if (failure != null) debugPrint('Settings not saved: $failure');
    } on Object catch (error) {
      debugPrint('Settings not saved: ${error.runtimeType}');
    }
  }

  // Navigation

  void setDefaultTravelMode(TravelMode mode) =>
      _update(state.copyWith(defaultTravelMode: mode));

  void setMapsApp(MapsAppPreference app) =>
      _update(state.copyWith(mapsApp: app));

  void setLeaveByReminders(bool enabled) =>
      _update(state.copyWith(leaveByReminders: enabled));

  void setLeaveByLeadMinutes(int minutes) => _update(
    state.copyWith(leaveByLeadMinutes: normalizeLeaveByLead(minutes)),
  );

  void setAnnounceDestination(bool enabled) =>
      _update(state.copyWith(announceDestination: enabled));

  void setAutoStartNavigation(bool enabled) =>
      _update(state.copyWith(autoStartNavigation: enabled));

  // Calendars

  void setActiveSource(CalendarSource source) =>
      _update(state.copyWith(activeSource: source));

  /// Replaces the choice of [source].
  void setChoice(CalendarSource source, CalendarChoice choice) => _update(
    state.copyWith(choicesBySource: {...state.choicesBySource, source: choice}),
  );

  /// Sets the default calendar for new events of [source] (V-SET-10).
  /// [calendarId] `''` removes the entry. An unchanged value is not written
  /// (V-SET-18). The UI reads the value through `resolveDefaultCalendarId`.
  void setDefaultCalendar(CalendarSource source, String calendarId) {
    final next = {...state.defaultCalendarIds};
    if (calendarId.isEmpty) {
      next.remove(source);
    } else {
      next[source] = calendarId;
    }
    _update(state.copyWith(defaultCalendarIds: next));
  }

  /// Makes [calendarId] the primary calendar of [source] (default: the active
  /// source); it stops being an extra.
  void setPrimaryCalendar(String calendarId, {CalendarSource? source}) {
    final target = source ?? state.activeSource;
    final current =
        state.choicesBySource[target] ?? CalendarChoice(primaryId: calendarId);
    setChoice(
      target,
      current.copyWith(
        primaryId: calendarId,
        extraIds: Set<String>.from(current.extraIds)..remove(calendarId),
      ),
    );
  }

  /// Adds or removes [calendarId] as an extra calendar of [source] (default:
  /// the active source). Toggling the primary is a no-op (S-R29). [enabled]
  /// forces the result; null flips it.
  void toggleExtraCalendar(
    String calendarId, {
    CalendarSource? source,
    bool? enabled,
  }) {
    final target = source ?? state.activeSource;
    final current =
        state.choicesBySource[target] ?? CalendarChoice(primaryId: calendarId);
    if (current.primaryId == calendarId) return;

    final extras = Set<String>.from(current.extraIds);
    final selected = enabled ?? !extras.contains(calendarId);
    if (selected) {
      extras.add(calendarId);
    } else {
      extras.remove(calendarId);
    }
    setChoice(target, current.copyWith(extraIds: extras));
  }

  // Assisted care

  void setAssistedCareEnabled(bool enabled) =>
      _update(state.copyWith(assistedCareEnabled: enabled));

  void setSimpleDisplay(bool value) =>
      _update(state.copyWith(simpleDisplay: value));

  void setShowLaterToday(bool value) =>
      _update(state.copyWith(showLaterToday: value));

  void setAssistedGroupId(String? groupId) =>
      _update(state.copyWith(assistedGroupId: groupId));

  // Appearance

  void setThemePreference(AppThemePreference preference) =>
      _update(state.copyWith(themePreference: preference));

  void setColorScheme(AppColorScheme scheme) =>
      _update(state.copyWith(colorScheme: scheme));

  void setUse24HourTime(bool value) =>
      _update(state.copyWith(use24HourTime: value));

  void setShowPageBar(bool value) =>
      _update(state.copyWith(showPageBar: value));

  /// V-NAV-28: the nav pill never auto-hides and action/error toasts stay open.
  void setAlwaysShowNavigation(bool value) =>
      _update(state.copyWith(alwaysShowNavigation: value));

  // Onboarding

  /// Marks onboarding as done and stores it (S-R2).
  void completeOnboarding() {
    _replaying = false;
    _update(state.copyWith(hasOnboarded: true));
  }

  /// Records that the one-time Home coach mark was shown or skipped and stores
  /// it (V-ONB-9). No-op when already true.
  void markCoachMarkSeen() {
    if (state.coachMarkSeen) return;
    _update(state.copyWith(coachMarkSeen: true));
  }

  /// Shows onboarding again from step 1 without storing it (S-R5, Q4): a
  /// restart never re-shows a replayed onboarding. Only when it is done.
  void replayOnboarding() {
    if (!state.hasOnboarded) return;
    _replaying = true;
    // A replay never shows the coach mark (V-ONB-9): store the flag, while
    // `_persist` keeps `hasOnboarded = false` out of storage.
    final next = state.copyWith(hasOnboarded: false, coachMarkSeen: true);
    state = next;
    unawaited(_persist(next));
  }
}

/// The [SettingsNotifier] provider. Kept alive for the session.
final settingsNotifierProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
