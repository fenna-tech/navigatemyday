// The Events page gates on the account of the active source (Google,
// Microsoft) or on the OS permission (Apple), see activeCalendarAccessProvider.
// The Apple permission states are covered in events_rules_test.dart (R26).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/calendar_cache_provider.dart';
import 'package:navigatemyday/data/calendars/calendar_providers_provider.dart';
import 'package:navigatemyday/data/calendars/models/provider_account.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_cache.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_provider.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';
import '../../support/override_utils.dart';

final _l10nEn = lookupAppLocalizations(const Locale('en'));

const _adminConsent = AppFailure.forbidden(
  serverCode: 'admin_consent_required',
);

Future<FxCalendar> _pump(
  WidgetTester tester, {
  CalendarSource source = CalendarSource.google,
  CalendarConnection connection = CalendarConnection.connected,
  AppFailure? lastFailure,
  bool withEvent = true,
}) async {
  final calendar = fxCalendar(
    events: [
      if (withEvent)
        fixtureEvent(
          id: 'visit',
          title: 'Dentist Visit',
          startsAt: fixtureDay(0, 10),
          endsAt: fixtureDay(0, 11),
          calendarId: switch (source) {
            CalendarSource.apple => 'apple_personal',
            CalendarSource.google => 'google_primary',
            CalendarSource.microsoft => 'ms_calendar',
          },
        ),
    ],
    accounts: {
      ...fxConnectedAccounts(),
      source: fxStatus(source, connection, lastFailure: lastFailure),
    },
  );
  final container = ProviderContainer(
    overrides: dedupeOverrides([
      ...fxPlacesOverrides(),
      ...fxSettingsOverrides(settings: fxDemoSettings(activeSource: source)),
      clockProvider.overrideWithValue(FixedClock(eventsFixtureNow)),
      ...calendar.overrides,
    ]),
    retry: noProviderRetry,
  );
  addTearDown(container.dispose);
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const EventsPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return calendar;
}

void main() {
  group('Events page (Google and Microsoft account gate)', () {
    testWidgets('connected shows the events list', (tester) async {
      await _pump(tester);
      expect(find.text('Dentist Visit'), findsOneWidget);
      expect(find.text('Connect Google'), findsNothing);
    });

    testWidgets('connected with no events shows the empty state, not Connect', (
      tester,
    ) async {
      await _pump(tester, withEvent: false);
      expect(find.text('No events scheduled'), findsOneWidget);
      expect(find.text('Connect Google'), findsNothing);
    });

    testWidgets('signedOut shows Connect Google instead of the list, and '
        'connecting brings the list', (tester) async {
      final calendar = await _pump(
        tester,
        connection: CalendarConnection.signedOut,
      );
      expect(find.text('Dentist Visit'), findsNothing);
      expect(find.text('No events scheduled'), findsNothing);
      expect(
        find.text(_l10nEn.eventsPermissionNotDeterminedTitle),
        findsOneWidget,
      );
      expect(find.text('Connect Google'), findsOneWidget);
      expect(find.text('Allow'), findsNothing);

      await tester.tap(find.text('Connect Google'));
      await tester.pumpAndSettle();

      expect(calendar.accounts.connectCalls, [CalendarSource.google]);
      expect(find.text('Connect Google'), findsNothing);
      expect(find.text('Dentist Visit'), findsOneWidget);
    });

    testWidgets('Microsoft signedOut shows Connect Microsoft', (tester) async {
      final calendar = await _pump(
        tester,
        source: CalendarSource.microsoft,
        connection: CalendarConnection.signedOut,
      );
      expect(find.text('Microsoft'), findsNothing, reason: 'no source badge');
      await tester.tap(find.text('Connect Microsoft'));
      await tester.pumpAndSettle();
      expect(calendar.accounts.connectCalls, [CalendarSource.microsoft]);
      expect(find.text('Dentist Visit'), findsOneWidget);
    });

    testWidgets('needsReauth shows the expired notice and Sign in again', (
      tester,
    ) async {
      final calendar = await _pump(
        tester,
        connection: CalendarConnection.needsReauth,
      );
      expect(find.text('Dentist Visit'), findsNothing);
      expect(find.text('Your Google sign-in expired.'), findsOneWidget);
      await tester.tap(find.text('Sign in again'));
      await tester.pumpAndSettle();
      expect(calendar.accounts.connectCalls, [CalendarSource.google]);
      expect(find.text('Dentist Visit'), findsOneWidget);
    });

    testWidgets('needsReauth for admin consent shows the organization notice', (
      tester,
    ) async {
      await _pump(
        tester,
        source: CalendarSource.microsoft,
        connection: CalendarConnection.needsReauth,
        lastFailure: _adminConsent,
      );
      expect(find.textContaining('Ask your IT admin'), findsOneWidget);
      expect(find.text('Sign in again'), findsOneWidget);
    });

    testWidgets('connecting shows no list, no empty state and no Connect '
        '(no flash while the session is restored)', (tester) async {
      await _pump(tester, connection: CalendarConnection.connecting);
      expect(find.text('Dentist Visit'), findsNothing);
      expect(find.text('No events scheduled'), findsNothing);
      expect(find.text('Connect Google'), findsNothing);
      expect(
        find.text(_l10nEn.eventsPermissionNotDeterminedTitle),
        findsNothing,
      );
    });

    testWidgets('restoring the session then brings the list', (tester) async {
      final calendar = await _pump(
        tester,
        connection: CalendarConnection.connecting,
      );
      calendar.accounts.setConnection(
        CalendarSource.google,
        CalendarConnection.connected,
      );
      await tester.pumpAndSettle();
      expect(find.text('Dentist Visit'), findsOneWidget);
    });

    for (final connection in [
      CalendarConnection.notConfigured,
      CalendarConnection.unavailable,
    ]) {
      testWidgets('${connection.name} says sync is not set up, without a '
          'button', (tester) async {
        await _pump(tester, connection: connection);
        expect(find.text("Calendar sync isn't set up yet"), findsOneWidget);
        expect(find.text('Connect Google'), findsNothing);
        expect(find.text('Dentist Visit'), findsNothing);
      });
    }

    testWidgets('a session that expires while the list is shown replaces it '
        'with Sign in again', (tester) async {
      final calendar = await _pump(tester);
      expect(find.text('Dentist Visit'), findsOneWidget);

      calendar.accounts.setConnection(
        CalendarSource.google,
        CalendarConnection.needsReauth,
      );
      await tester.pumpAndSettle();

      expect(find.text('Dentist Visit'), findsNothing);
      expect(find.text('Sign in again'), findsOneWidget);
    });

    testWidgets('the OS calendar permission does not matter for Google', (
      tester,
    ) async {
      // fxSettingsOverrides starts with every permission granted; the account
      // alone decides. (Apple is covered by R26.)
      await _pump(tester, connection: CalendarConnection.signedOut);
      expect(find.text('Connect Google'), findsOneWidget);
    });
  });

  group('Events page with the real accounts notifier (fake providers)', () {
    Future<(ProviderContainer, FakeCalendarProvider)> pumpReal(
      WidgetTester tester, {
      ProviderAccount? account,
      Result<ProviderAccount?, AppFailure>? restoreResult,
    }) async {
      final provider = FakeCalendarProvider(
        source: CalendarSource.google,
        account: account,
      )..restoreResult = restoreResult;
      final repository = FakeCalendarSyncRepository(
        events: [
          fixtureEvent(
            id: 'visit',
            title: 'Dentist Visit',
            startsAt: fixtureDay(0, 10),
            endsAt: fixtureDay(0, 11),
          ),
        ],
      );
      final container = ProviderContainer(
        overrides: dedupeOverrides([
          ...fxPlacesOverrides(),
          ...fxSettingsOverrides(settings: fxDemoSettings()),
          clockProvider.overrideWithValue(FixedClock(eventsFixtureNow)),
          calendarProvidersProvider.overrideWithValue({
            CalendarSource.google: provider,
          }),
          calendarCacheProvider.overrideWithValue(FakeCalendarCache()),
          calendarSyncRepositoryProvider.overrideWithValue(repository),
        ]),
        retry: noProviderRetry,
      );
      addTearDown(container.dispose);
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const EventsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return (container, provider);
    }

    testWidgets('a configured source reads connecting until restoreAll, with '
        'no Connect flash, then shows the events', (tester) async {
      final (container, provider) = await pumpReal(
        tester,
        account: fxAccount(CalendarSource.google),
      );
      expect(find.text('Connect Google'), findsNothing);
      expect(find.text('Dentist Visit'), findsNothing);
      expect(provider.restoreCalls, 0);

      await container.read(calendarAccountsProvider.notifier).restoreAll();
      await tester.pumpAndSettle();

      expect(provider.restoreCalls, 1);
      expect(find.text('Dentist Visit'), findsOneWidget);
    });

    testWidgets('a restore that finds no session shows Connect, and Connect '
        'signs in through the provider', (tester) async {
      final (container, provider) = await pumpReal(tester);
      await container.read(calendarAccountsProvider.notifier).restoreAll();
      await tester.pumpAndSettle();
      expect(find.text('Connect Google'), findsOneWidget);

      await tester.tap(find.text('Connect Google'));
      await tester.pumpAndSettle();

      expect(provider.signInCalls, 1);
      expect(find.text('Connect Google'), findsNothing);
      expect(find.text('Dentist Visit'), findsOneWidget);
    });

    testWidgets(
      'a restore that finds the session expired shows Sign in again',
      (tester) async {
        final (container, _) = await pumpReal(
          tester,
          restoreResult: const Err(AppFailure.needsReauth()),
        );
        await container.read(calendarAccountsProvider.notifier).restoreAll();
        await tester.pumpAndSettle();
        expect(find.text('Your Google sign-in expired.'), findsOneWidget);
        expect(find.text('Sign in again'), findsOneWidget);
      },
    );

    testWidgets('sources without a provider read as not set up', (
      tester,
    ) async {
      final (container, _) = await pumpReal(tester);
      container
          .read(settingsNotifierProvider.notifier)
          .setActiveSource(CalendarSource.microsoft);
      await tester.pumpAndSettle();
      expect(find.text("Calendar sync isn't set up yet"), findsOneWidget);
      expect(find.text('Connect Microsoft'), findsNothing);
    });
  });
}
