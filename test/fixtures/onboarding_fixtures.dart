// Sample data for the onboarding rule tests (docs/design/v2/spec.md section
// 8): a fresh install, a replay start, and the calendar-account states a
// connect attempt can meet.
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/models/provider_account.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

import '../support/calendar_test_overrides.dart';
import 'settings_fixtures.dart';

/// Nobody is signed in to any calendar source: what a fresh install sees.
Map<CalendarSource, AccountStatus> fxSignedOutAccounts() => {
  for (final source in CalendarSource.values)
    source: fxStatus(source, CalendarConnection.signedOut),
};

/// What a user who dismissed the prompt or the sign-in sheet gets back.
const Result<ProviderAccount, AppFailure> fxConnectCancelled =
    Err<ProviderAccount, AppFailure>(AppFailure.cancelled());

/// A failed sign-in that is not a cancel (V-ONB-4: shows the inline message).
const Result<ProviderAccount, AppFailure> fxConnectFailed =
    Err<ProviderAccount, AppFailure>(AppFailure.offline());

/// A fresh install on [platform]: onboarding not done, `coachMarkSeen` false,
/// the platform defaults.
AppSettings fxOnboardingFreshSettings({
  TargetPlatform platform = TargetPlatform.iOS,
}) => fxFreshSettings(platform: platform);

/// A finished install that replays onboarding: Microsoft connected and active,
/// Google Maps, walking and the Forest scheme chosen earlier, so a replay can
/// show them preselected (V-ONB-12).
AppSettings fxReplaySettings() => fxDemoSettings().copyWith(
  activeSource: CalendarSource.microsoft,
  mapsApp: MapsAppPreference.googleMaps,
  defaultTravelMode: TravelMode.walking,
  colorScheme: AppColorScheme.forest,
);
