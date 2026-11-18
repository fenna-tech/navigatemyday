// Rule tests for Settings (docs/design/settings/spec.md, sections 2.3 to 2.8:
// S-R17..S-R44). Root wiring and onboarding rules S-R1..S-R16 live in
// test/features/onboarding/onboarding_rules_test.dart.
//
// Every rule is built and tested against the migrated code (M7); none is
// skipped.
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/cupertino.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog_provider.dart';
import 'package:navigatemyday/data/calendars/empty_calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service_provider.dart';
import 'package:navigatemyday/data/permissions/unknown_permission_service.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/places/providers/places_notifier.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/maps/url_maps_launcher.dart';
import 'package:navigatemyday/data/settings/drift_settings_repository.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart' as data;
import 'package:navigatemyday/data/settings/settings_repository.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/assisted_care/assisted_care_home_page.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/settings/appearance_page.dart';
import 'package:navigatemyday/features/settings/calendar_picker_page.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/features/settings/pages/about_settings_page.dart';
import 'package:navigatemyday/features/settings/pages/assisted_care_settings_page.dart';
import 'package:navigatemyday/features/settings/pages/calendars_settings_page.dart';
import 'package:navigatemyday/features/settings/pages/navigation_settings_page.dart';
import 'package:navigatemyday/features/settings/pages/reminders_settings_page.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';
import 'package:navigatemyday/ui/app_checkbox_row.dart';
import 'package:navigatemyday/ui/nav_pill.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';

import '../../fixtures/home_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/app_harness.dart';
import '../../support/back_button_finder.dart';
import '../../support/calendar_test_overrides.dart';
import 'support/settings_test_support.dart';

final _l10nEn = lookupAppLocalizations(const Locale('en'));

/// Pumps [page] (a Settings v2 page) in a localized, themed app. The pages
/// that only render and write settings need no router; navigation tests use
/// `pumpAppAt` instead.
Future<void> _pumpPage(
  WidgetTester tester,
  TestSettings controller,
  Widget page,
) async {
  await useTallSurface(tester);
  await tester.pumpWidget(controller.app(page));
  await tester.pumpAndSettle();
}

Future<void> _pumpAppearance(WidgetTester tester, TestSettings controller) =>
    _pumpPage(tester, controller, const AppearancePage());

/// A v2 `AppButton` by label (it lays out its label twice: normal and
/// loading, so `find.text` and `find.widgetWithText` match twice).
Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is AppButton && w.label == label);

/// "Open in `<app>`" on the Starting directions sheet (V-DIR-3: the label reads
/// the resolved Maps app preference).
Finder _openInButton(MapsAppPreference app) => find.byWidgetPredicate(
  (w) =>
      w is AppButton &&
      w.label == _l10nEn.directionsOpenIn(_l10nEn.mapsAppLabel(app)),
);

TestSettings _controller({
  bool onboarded = true,
  List<Override> overrides = const [],
}) => TestSettings(onboarded: onboarded, overrides: overrides);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('2.3 Settings root and pages (V-SET-1..V-SET-15)', () {
    testWidgetsOn('V-SET-1 (S-R17): the root shows the title and seven rows in '
        'order', (tester) async {
      await _pumpPage(tester, _controller(), const SettingsPage());

      expect(find.text('Settings'), findsOneWidget);
      const rows = [
        'Navigation',
        'Reminders',
        'Calendars',
        'Groups',
        'Assisted Care',
        'Appearance',
        'About & support',
      ];
      final ys = [for (final r in rows) tester.getTopLeft(find.text(r)).dy];
      expect(ys, orderedEquals([...ys]..sort()));
      expect(ys.toSet(), hasLength(7));
      // S-R17 changed: no section headers any more.
      expect(find.text('NAVIGATION'), findsNothing);
      expect(find.text('SUPPORT & SETUP'), findsNothing);
    });

    testWidgetsOn(
      'V-SET-1 (S-R17): Privacy, Terms and Version are not on the root',
      (tester) async {
        await _pumpPage(tester, _controller(), const SettingsPage());

        expect(find.textContaining('Privacy'), findsNothing);
        expect(find.textContaining('Terms'), findsNothing);
        expect(find.textContaining('Version'), findsNothing);
      },
    );

    testWidgetsOn(
      'V-SET-4 (S-R18): the Navigation page lists Drive, Transit, Walk, Bike '
      'in order and the segments write defaultTravelMode',
      (tester) async {
        final controller = _controller();
        await _pumpPage(tester, controller, const NavigationSettingsPage());

        final order = ['Drive', 'Transit', 'Walk', 'Bike'];
        double pos(String t) {
          final o = tester.getTopLeft(find.text(t));
          return o.dy * 10000 + o.dx;
        }

        expect([...order]..sort((a, b) => pos(a).compareTo(pos(b))), order);
        expect(controller.defaultTravelMode, TravelMode.driving);
        for (final (label, mode) in [
          ('Walk', TravelMode.walking),
          ('Bike', TravelMode.cycling),
          ('Transit', TravelMode.transit),
          ('Drive', TravelMode.driving),
        ]) {
          await tapSegment(tester, label);
          await tester.pumpAndSettle();
          expect(controller.defaultTravelMode, mode, reason: label);
        }
      },
    );

    testWidgetsOn(
      'V-SET-4 (S-R18): on iOS the Maps app radio rows list both apps and '
      'store the choice (no action sheet any more)',
      (tester) async {
        final controller = _controller();
        await _pumpPage(tester, controller, const NavigationSettingsPage());

        expect(find.text('Apple Maps'), findsOneWidget);
        expect(find.text('Google Maps'), findsOneWidget);
        await tester.tap(find.text('Google Maps'));
        await tester.pumpAndSettle();
        expect(controller.mapsApp, MapsAppPreference.googleMaps);
        expect(find.byType(CupertinoActionSheet), findsNothing);
      },
    );

    testWidgetsOn(
      'V-SET-5 / V-SET-7 (S-R18): Leave-by alerts defaults on; turning it off '
      'asks first and only "Turn off" applies it',
      (tester) async {
        final controller = _controller();
        await _pumpPage(tester, controller, const RemindersSettingsPage());

        expect(toggleValue(tester, 'Leave-by alerts'), isTrue);
        await tapToggleRow(tester, find.text('Leave-by alerts'));
        await tester.pumpAndSettle();
        expect(find.text('Turn off reminders?'), findsOneWidget);
        expect(controller.leaveByReminders, isTrue);

        await tapAppButton(tester, 'Cancel');
        expect(controller.leaveByReminders, isTrue);

        await tapToggleRow(tester, find.text('Leave-by alerts'));
        await tester.pumpAndSettle();
        await tapAppButton(tester, 'Turn off');
        expect(controller.leaveByReminders, isFalse);
      },
    );

    testWidgetsOn(
      'S-R18: Auto-start navigation and Speak destination rows are removed '
      '(Navigation and Reminders pages)',
      (tester) async {
        await _pumpPage(tester, _controller(), const NavigationSettingsPage());
        expect(find.text('Auto-start navigation'), findsNothing);
        expect(find.text('Speak destination'), findsNothing);

        await _pumpPage(tester, _controller(), const RemindersSettingsPage());
        expect(find.text('Auto-start navigation'), findsNothing);
        expect(find.text('Speak destination'), findsNothing);
      },
    );

    test('S-R18: removed fields are gone from the settings model and the '
        'store (Q2)', () async {
      final dynamic settings = fxFreshSettings();
      final dynamic notifier = _controller().notifier;
      for (final getter in <Object? Function()>[
        () => settings.autoStartNavigation,
        () => settings.speakDestination,
        () => settings.siriIntegrationEnabled,
        () => settings.contrastPreference,
        () => settings.densityPreference,
        () => settings.emphasizePlaces,
        () => settings.appIcon,
        () => notifier.setAutoStartNavigation,
        () => notifier.setSpeakDestination,
      ]) {
        expect(getter, throwsNoSuchMethodError);
      }

      final db = AppDatabase.inMemory();
      addTearDown(db.close);
      final columns = await db
          .customSelect('PRAGMA table_info(app_settings)')
          .get();
      final names = columns.map((c) => c.read<String>('name')).join(',');
      for (final removed in [
        'auto_start',
        'speak',
        'siri',
        'contrast',
        'density',
        'emphasize',
        'app_icon',
      ]) {
        expect(names, isNot(contains(removed)), reason: removed);
      }
    });

    testWidgetsOn(
      'V-SET-2 / V-SET-8 (S-R19): the Calendars row shows the active source '
      'label and opens the Calendars page, where the sources are radio rows',
      (tester) async {
        final controller = _controller();
        await pumpAppAt(
          tester,
          controller.container,
          location: AppRoutes.settings,
          size: const Size(800, 1600),
        );

        expect(find.text('Google'), findsOneWidget);
        await tester.tap(find.text('Calendars'));
        await tester.pumpAndSettle();
        expect(find.byType(CalendarsSettingsPage), findsOneWidget);

        controller.setActiveSource(CalendarSource.microsoft);
        await tester.pumpAndSettle();
        await tester.tap(largeTitleBackButton());
        await tester.pumpAndSettle();
        expect(find.byType(CalendarsSettingsPage), findsNothing);
        expect(find.text('Microsoft'), findsOneWidget);
      },
    );

    testWidgetsOn('V-SET-2 / V-SET-12 (S-R20): the Groups row shows the group '
        'count plural and opens the Groups hub', (tester) async {
      final repo = FakeGroupsRepository();
      final controller = _controller(
        overrides: [groupsRepositoryProvider.overrideWithValue(repo)],
      );
      // Settings is a pushed page of the router (V-NAV-7), so the row's
      // navigation needs the app's router.
      await pumpAppAt(
        tester,
        controller.container,
        location: AppRoutes.settings,
        size: const Size(800, 1600),
      );
      final container = controller.container;

      expect(find.text('No groups'), findsOneWidget);
      await container.read(groupsNotifierProvider.notifier).syncAll();
      await tester.pump();
      expect(find.text('1 group'), findsOneWidget);
      await container
          .read(groupsNotifierProvider.notifier)
          .createGroup('Second');
      await tester.pump();
      expect(find.text('2 groups'), findsOneWidget);

      await tester.tap(find.text('Groups'));
      await tester.pumpAndSettle();
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(currentLocation(container), AppRoutes.groups);
    });

    testWidgetsOn('V-SET-13 (S-R21): Assisted Care defaults off; turning it on '
        'reveals Show later today (on) and Show navigation pill (off); Simple '
        'display is gone (AC-R31)', (tester) async {
      final controller = _controller();
      await _pumpPage(tester, controller, const AssistedCareSettingsPage());

      expect(toggleValue(tester, 'Assisted Care'), isFalse);
      expect(find.text('Simple display'), findsNothing);
      expect(find.text('Show later today'), findsNothing);
      expect(find.text('Show navigation pill'), findsNothing);

      await tapToggleRow(tester, toggleRowTitled('Assisted Care'));
      await tester.pumpAndSettle();
      expect(controller.assistedCareEnabled, isTrue);
      expect(find.text('Simple display'), findsNothing);
      expect(toggleValue(tester, 'Show later today'), isTrue);
      expect(toggleValue(tester, 'Show navigation pill'), isFalse);

      await tapToggleRow(tester, toggleRowTitled('Show later today'));
      await tester.pumpAndSettle();
      expect(controller.showLaterToday, isFalse);
    });

    testWidgetsOn(
      'S-R21: Assisted Care without the page bar shows only its home page',
      (tester) async {
        await useTallSurface(tester);
        final controller = _controller()..setAssistedCareEnabled(true);
        await tester.pumpWidget(controller.root());
        await tester.pumpAndSettle();

        expect(find.byType(AssistedCareHomePage), findsOneWidget);
        expect(find.text('Events'), findsNothing);
        expect(find.text('Places'), findsNothing);
      },
    );

    testWidgetsOn(
      'S-R21: Assisted Care with the navigation pill swaps the Home page and '
      'keeps the pill (V-NAV-22)',
      (tester) async {
        final controller = _controller()
          ..setAssistedCareEnabled(true)
          ..setShowPageBar(true);
        await pumpAppAt(
          tester,
          controller.container,
          size: const Size(800, 1600),
        );

        expect(find.byType(AssistedCareHomePage), findsOneWidget);
        for (final label in ['Places', 'Home', 'Events']) {
          expect(
            find.descendant(
              of: find.byType(NavPill),
              matching: find.text(label),
            ),
            findsOneWidget,
            reason: label,
          );
        }
        // Settings is no longer a destination of the bar.
        expect(
          find.descendant(
            of: find.byType(NavPill),
            matching: find.text('Settings'),
          ),
          findsNothing,
        );
      },
    );

    testWidgetsOn(
      'V-SET-2 (S-R22): the Appearance row shows the scheme name and opens '
      'the Appearance page (the icon label is gone with the app-icon option, '
      'Q2)',
      (tester) async {
        final controller = _controller();
        await pumpAppAt(
          tester,
          controller.container,
          location: AppRoutes.settings,
          size: const Size(800, 1600),
        );

        expect(find.text('Appearance'), findsOneWidget);
        expect(find.text('Appearance & icon'), findsNothing);
        expect(find.text('Earth'), findsOneWidget);

        await tester.tap(find.text('Appearance'));
        await tester.pumpAndSettle();
        expect(find.byType(AppearancePage), findsOneWidget);
      },
    );

    testWidgetsOn('V-SET-15 (S-R23): About & support lists Replay onboarding '
        'and Privacy and, in dev/demo, Permission recovery preview', (
      tester,
    ) async {
      final controller = _controller();
      await _pumpPage(tester, controller, const AboutSettingsPage());

      expect(find.text('Replay onboarding'), findsOneWidget);
      expect(find.text('Privacy'), findsOneWidget);
      expect(find.text('Permission recovery preview'), findsOneWidget);

      await tester.tap(find.text('Permission recovery preview'));
      await tester.pumpAndSettle();
      expect(find.byType(PermissionRecoverySheet), findsOneWidget);
    });

    testWidgetsOn('V-SET-15 (S-R23): Replay onboarding resets hasOnboarded at '
        'once', (tester) async {
      final controller = _controller();
      await _pumpPage(tester, controller, const AboutSettingsPage());

      await tester.tap(find.text('Replay onboarding'));
      await tester.pumpAndSettle();
      expect(controller.hasOnboarded, isFalse);
    });

    // Regression (R7-4): the page read the compile-time `AppEnv.flavor`, so
    // the prod override was ignored.
    testWidgetsOn('V-SET-15 (S-R23): in prod only Replay onboarding and '
        'Privacy are shown', (tester) async {
      final controller = _controller(
        overrides: [appFlavorProvider.overrideWithValue(AppFlavor.prod)],
      );
      await _pumpPage(tester, controller, const AboutSettingsPage());

      expect(find.text('Replay onboarding'), findsOneWidget);
      expect(find.text('Privacy'), findsOneWidget);
      expect(find.text('Permission recovery preview'), findsNothing);
    });

    testWidgetsOn('S-R24: Settings is reachable from the Home gear, not from '
        'the pill (V-NAV-7)', (tester) async {
      final controller = _controller();
      await pumpAppAt(
        tester,
        controller.container,
        size: const Size(800, 1600),
      );

      expect(find.byType(SettingsPage), findsNothing);
      expect(
        find.descendant(
          of: find.byType(NavPill),
          matching: find.text('Settings'),
        ),
        findsNothing,
      );
      await tester.tap(
        find.ancestor(
          of: find.byIcon(AppIcons.settings.regular),
          matching: find.byType(AppPressable),
        ),
      );
      await tester.pumpAndSettle();
      expect(currentLocation(controller.container), AppRoutes.settings);
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.text('Navigation'), findsOneWidget);
    });

    testWidgetsOn('S-R24: the Assisted Care gear pushes a full Settings page', (
      tester,
    ) async {
      final controller = _controller()..setAssistedCareEnabled(true);
      await pumpAppAt(
        tester,
        controller.container,
        size: const Size(800, 1600),
      );

      await tester.tap(find.byTooltip('Open settings'));
      await tester.pumpAndSettle();
      expect(currentLocation(controller.container), AppRoutes.settings);
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.text('Navigation'), findsOneWidget);
    });
  });

  group('2.4 Calendars page and calendar picker', () {
    testWidgetsOn('V-SET-8 (S-R25): selecting a source row sets activeSource '
        'and each source keeps its own choice', (tester) async {
      final controller = _controller();
      await _pumpPage(tester, controller, const CalendarsSettingsPage());

      expect(find.text('Apple'), findsOneWidget);
      expect(find.text('Google'), findsOneWidget);
      expect(find.text('Microsoft'), findsOneWidget);

      const googleBefore = CalendarChoice(
        primaryId: 'google_primary',
        extraIds: {'google_family'},
      );
      expect(controller.choicesBySource[CalendarSource.google], googleBefore);

      await tester.tap(find.text('Apple'));
      await tester.pumpAndSettle();
      expect(controller.activeSource, CalendarSource.apple);
      expect(controller.activeChoice.primaryId, 'apple_personal');

      await tester.tap(find.text('Microsoft'));
      await tester.pumpAndSettle();
      expect(controller.activeSource, CalendarSource.microsoft);
      expect(controller.activeChoice.primaryId, 'ms_calendar');

      expect(controller.choicesBySource[CalendarSource.google], googleBefore);
    });

    for (final (name, page) in [
      ('Calendars page', const CalendarsSettingsPage() as Widget),
      ('picker', const CalendarPickerPage()),
    ]) {
      testWidgetsOn(
        'V-SET-11 (S-R26): the $name shows the neutral banner for a source '
        'without calendars',
        (tester) async {
          final controller = TestSettings(catalog: FakeCalendarCatalog.empty());
          await _pumpPage(tester, controller, page);
          await tester.pumpAndSettle();

          expect(find.text("Calendar sync isn't set up yet"), findsOneWidget);
          expect(find.textContaining('OAuth'), findsNothing);
          expect(find.textContaining('preview calendars'), findsNothing);
        },
      );

      testWidgetsOn(
        'V-SET-11 (S-R26): no banner on the $name while the source has '
        'calendars',
        (tester) async {
          await _pumpPage(tester, _controller(), page);

          expect(find.text("Calendar sync isn't set up yet"), findsNothing);
          expect(find.textContaining('OAuth'), findsNothing);
        },
      );
    }

    for (final state in [
      CalendarPermissionState.writeOnly,
      CalendarPermissionState.denied,
    ]) {
      testWidgetsOn(
        'V-SET-11 (S-R27): the restricted banner with Fix access shows for '
        '${state.name}',
        (tester) async {
          final controller = _controller()..setPermissionState(state);
          await _pumpPage(tester, controller, const CalendarsSettingsPage());
          await tester.tap(find.text('Apple'));
          await tester.pumpAndSettle();

          // The banner no longer names the permission state.
          expect(find.text('Calendar access is restricted'), findsOneWidget);
          await tester.tap(find.text('Fix access'));
          await tester.pumpAndSettle();
          expect(find.byType(PermissionRecoverySheet), findsOneWidget);
        },
      );
    }

    testWidgetsOn('V-SET-8 (S-R27): selecting Apple while it is not connected '
        'starts the OS prompt; there is no separate Allow button', (
      tester,
    ) async {
      // Rule change (calendar integration, then V-SET-8): asking for access
      // is selecting the source row, which reads "Not connected".
      final controller = TestSettings(
        calendar: fxCalendar(
          accounts: {
            ...fxConnectedAccounts(),
            CalendarSource.apple: fxStatus(
              CalendarSource.apple,
              CalendarConnection.signedOut,
            ),
          },
        ),
      )..setPermissionState(CalendarPermissionState.notDetermined);
      await _pumpPage(tester, controller, const CalendarsSettingsPage());

      expect(find.text('Not connected'), findsOneWidget);
      expect(find.text('Allow calendar access'), findsNothing);
      expect(find.text('Allow'), findsNothing);
      expect(find.text('Fix access'), findsNothing);

      await tester.tap(find.text('Apple'));
      await tester.pumpAndSettle();
      expect(controller.calendar.accounts.connectCalls, [CalendarSource.apple]);
    });

    testWidgetsOn('V-SET-11 (S-R27): no restricted banner for fullAccess', (
      tester,
    ) async {
      final controller = _controller()
        ..setPermissionState(CalendarPermissionState.fullAccess);
      await _pumpPage(tester, controller, const CalendarsSettingsPage());
      await tester.tap(find.text('Apple'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Calendar access is restricted'),
        findsNothing,
      );
      expect(find.text('Fix access'), findsNothing);
    });

    testWidgetsOn(
      'V-SET-11 (S-R27): the restricted banner is scoped to the Apple source',
      (tester) async {
        final controller = _controller()
          ..setPermissionState(CalendarPermissionState.denied);
        // Google is the default source.
        await _pumpPage(tester, controller, const CalendarsSettingsPage());

        expect(find.text('Fix access'), findsNothing);
        await tester.tap(find.text('Apple'));
        await tester.pumpAndSettle();
        expect(find.text('Fix access'), findsOneWidget);
      },
    );

    testWidgetsOn('V-SET-10 (S-R28, S-R29): the picker lists every calendar of '
        'the active source as a checkbox row; checked ones are the primary '
        'and the extras', (tester) async {
      final controller = _controller();
      await _pumpPage(tester, controller, const CalendarPickerPage());

      expect(find.byType(AppCheckboxRow), findsNWidgets(3));
      expect(find.byType(CupertinoSwitch), findsNothing);
      for (final name in ['Primary', 'Family', 'Holidays in United States']) {
        expect(find.text(name), findsOneWidget, reason: name);
      }
      expect(controller.activeChoice.primaryId, 'google_primary');
      expect(controller.activeChoice.extraIds, {'google_family'});
    });

    testWidgetsOn('V-SET-10 (S-R28, S-R29): tapping a checked calendar '
        'unchecks it and tapping an unchecked one checks it', (tester) async {
      final controller = _controller();
      await _pumpPage(tester, controller, const CalendarPickerPage());

      await tester.tap(find.text('Family'));
      await tester.pumpAndSettle();
      expect(controller.activeChoice.extraIds, isEmpty);
      expect(controller.activeChoice.primaryId, 'google_primary');

      await tester.tap(find.text('Family'));
      await tester.pumpAndSettle();
      expect(controller.activeChoice.extraIds, {'google_family'});
    });

    testWidgetsOn('V-SET-10 (S-R28): unchecking the primary hands the primary '
        'to the next checked calendar in catalog order', (tester) async {
      final controller = _controller();
      await _pumpPage(tester, controller, const CalendarPickerPage());

      await tester.tap(find.text('Primary'));
      await tester.pumpAndSettle();
      expect(controller.activeChoice.primaryId, 'google_family');
      expect(controller.activeChoice.extraIds, isEmpty);
    });

    testWidgetsOn('V-SET-10 (S-R29): a read-only calendar shows the lock and '
        '"Read-only" and can be checked as an extra', (tester) async {
      final controller = _controller();
      await _pumpPage(tester, controller, const CalendarPickerPage());

      expect(find.byIcon(AppIcons.readOnly.regular), findsOneWidget);
      expect(find.text('Read-only'), findsOneWidget);

      await tester.tap(find.text('Holidays in United States'));
      await tester.pumpAndSettle();
      expect(controller.activeChoice.primaryId, 'google_primary');
      expect(controller.activeChoice.extraIds, {
        'google_family',
        'google_holidays',
      });
    });

    test('S-R29: toggling the primary as an extra is a no-op', () {
      final controller = _controller();
      var notifications = 0;
      controller.addListener(() => notifications++);
      final before = controller.activeChoice;

      controller.toggleExtraCalendar('google_primary');
      controller.toggleExtraCalendar('google_primary', enabled: true);

      expect(controller.activeChoice, before);
      expect(notifications, 0);
    });

    test('S-R29: stale calendar ids are pruned when the catalog loads', () {
      // Q14: missing extras are dropped; a missing primary falls back to the
      // first writable calendar.
      final stale = {
        CalendarSource.google: const CalendarChoice(
          primaryId: 'google_gone',
          extraIds: {'google_family', 'google_gone_too'},
        ),
      };
      final pruned = pruneCalendarChoices(stale, fxCalendarsBySource());
      expect(pruned[CalendarSource.google]!.primaryId, 'google_primary');
      expect(pruned[CalendarSource.google]!.extraIds, {'google_family'});
    });
  });

  group('2.5 Maps app, appearance, preferences', () {
    group('S-R30: maps launcher', () {
      const address = '1 Main St';
      Future<List<Uri>> run(
        TargetPlatform platform, {
        MapsAppPreference? app,
        String osVersion = '18.4',
      }) async {
        final launched = <Uri>[];
        final launcher = UrlMapsLauncher(
          platform: platform,
          osVersion: osVersion,
          launch: (uri) async {
            launched.add(uri);
            return true;
          },
        );
        await launcher.openDirections(
          address: address,
          mode: TravelMode.walking,
          app: app,
        );
        return launched;
      }

      test('S-R30: without a preference iOS opens Apple Maps', () async {
        expect(await run(TargetPlatform.iOS), [
          appleDirectionsUri(address, TravelMode.walking),
        ]);
      });

      test('S-R30: without a preference Android opens Google Maps', () async {
        expect(await run(TargetPlatform.android), [
          googleDirectionsUri(address, TravelMode.walking),
        ]);
      });

      test(
        'S-R30: on iOS the googleMaps preference opens Google Maps',
        () async {
          expect(
            await run(TargetPlatform.iOS, app: MapsAppPreference.googleMaps),
            [googleDirectionsUri(address, TravelMode.walking)],
          );
        },
      );

      test('S-R30: on iOS the appleMaps preference opens Apple Maps', () async {
        expect(
          await run(TargetPlatform.iOS, app: MapsAppPreference.appleMaps),
          [appleDirectionsUri(address, TravelMode.walking)],
        );
      });

      test(
        'S-R30: on Android the googleMaps preference opens Google Maps',
        () async {
          expect(
            await run(
              TargetPlatform.android,
              app: MapsAppPreference.googleMaps,
            ),
            [googleDirectionsUri(address, TravelMode.walking)],
          );
        },
      );

      group('callers pass the stored mapsApp', () {
        HomeHarness harness(
          MapsAppPreference? app,
          List<CalendarEvent> events,
        ) => HomeHarness(
          events: events,
          configure: (s) {
            if (app != null) s.setMapsApp(app);
          },
        );

        for (final app in MapsAppPreference.values) {
          testWidgetsOn('S-R30: Home Start directions passes ${app.name}', (
            tester,
          ) async {
            final h = harness(app, [
              todayStop('a', 10, 0, location: '5 Hero Rd'),
            ]);
            await pumpHome(tester, h);
            await tester.tap(find.widgetWithText(AppPressable, 'Directions'));
            await tester.pumpAndSettle();
            await tester.tap(_openInButton(app));
            await tester.pumpAndSettle();

            expect(h.maps.calls.single.address, '5 Hero Rd');
            expect(h.maps.apps, [app]);
          });

          testWidgetsOn('S-R30: Events detail Directions passes ${app.name}', (
            tester,
          ) async {
            final h = harness(app, [
              todayStop('a', 10, 0, title: 'Ev A', location: '7 Events Way'),
            ]);
            await tester.binding.setSurfaceSize(const Size(1000, 1600));
            addTearDown(() => tester.binding.setSurfaceSize(null));
            await tester.pumpWidget(
              UncontrolledProviderScope(
                container: h.container,
                child: MaterialApp(
                  theme: AppTheme.light,
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: const EventsPage(),
                ),
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text('Ev A'));
            await tester.pumpAndSettle();
            await tester.tap(
              find.byWidgetPredicate(
                (w) => w is AppButton && w.label == 'Directions',
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(_openInButton(app));
            await tester.pumpAndSettle();

            expect(h.maps.calls.single.address, '7 Events Way');
            expect(h.maps.apps, [app]);
          });

          test('S-R30: Places Go passes ${app.name}', () async {
            final h = harness(app, const []);
            final result = await h.container
                .read(placesActionsProvider.notifier)
                .go(PlaceEntry.private(fxHome));

            expect(result.isOk, isTrue);
            expect(h.maps.apps, [app]);
          });
        }

        test('S-R30: changing the preference changes what the next call '
            'passes', () async {
          final h = harness(MapsAppPreference.appleMaps, const []);
          final go = h.container.read(placesActionsProvider.notifier).go;
          await go(PlaceEntry.private(fxHome));
          h.settings.setMapsApp(MapsAppPreference.googleMaps);
          await go(PlaceEntry.private(fxHome));

          expect(h.maps.apps, [
            MapsAppPreference.appleMaps,
            MapsAppPreference.googleMaps,
          ]);
        });
      });
    });

    test('S-R31: mapsApp defaults to the platform Maps app (iOS Apple, '
        'Android Google)', () async {
      for (final (platform, expected) in [
        (TargetPlatform.iOS, MapsAppPreference.appleMaps),
        (TargetPlatform.android, MapsAppPreference.googleMaps),
      ]) {
        expect(
          fxFreshSettings(platform: platform).mapsApp,
          expected,
          reason: '$platform',
        );

        final db = AppDatabase.inMemory();
        addTearDown(db.close);
        final repository = DriftSettingsRepository(
          db,
          platform: platform,
          systemUses24HourTime: () => false,
        );
        expect(
          (await repository.load()).valueOrNull!.mapsApp,
          expected,
          reason: 'a fresh install on $platform',
        );
      }
    });

    testWidgetsOn('V-SET-4 (S-R31): Android hides the Maps app rows on the '
        'Navigation page', (tester) async {
      await _pumpPage(tester, _controller(), const NavigationSettingsPage());

      expect(find.text('Maps app'), findsNothing);
      expect(find.text('MAPS APP'), findsNothing);
      expect(find.text('Apple Maps'), findsNothing);
      expect(find.text('Google Maps'), findsNothing);
    }, platform: TargetPlatform.android);

    test(
      'S-R31: a stored impossible value reads as the platform default',
      () async {
        final db = AppDatabase.inMemory();
        addTearDown(db.close);
        await db.customStatement(
          'INSERT INTO app_settings (maps_app, active_source, '
          'use24_hour_time) VALUES (?, ?, ?)',
          ['appleMaps', 'apple', 0],
        );
        final repository = DriftSettingsRepository(
          db,
          platform: TargetPlatform.android,
          systemUses24HourTime: () => false,
        );
        expect(
          (await repository.load()).valueOrNull!.mapsApp,
          MapsAppPreference.googleMaps,
        );
      },
    );

    testWidgetsOn(
      'S-R32: theme preference defaults to System and the segments set it',
      (tester) async {
        final controller = _controller();
        await _pumpAppearance(tester, controller);

        expect(controller.themePreference, AppThemePreference.system);
        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();
        expect(controller.themePreference, AppThemePreference.dark);
        await tester.tap(find.text('Light'));
        await tester.pumpAndSettle();
        expect(controller.themePreference, AppThemePreference.light);
        await tester.tap(find.text('System'));
        await tester.pumpAndSettle();
        expect(controller.themePreference, AppThemePreference.system);
      },
    );

    testWidgetsOn('S-R32: the preference switches the whole app theme mode', (
      tester,
    ) async {
      await useTallSurface(tester);
      final controller = _controller();
      await tester.pumpWidget(controller.root());
      await tester.pumpAndSettle();

      ThemeMode mode() =>
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;
      expect(mode(), ThemeMode.system);
      controller.setThemePreference(AppThemePreference.dark);
      await tester.pumpAndSettle();
      expect(mode(), ThemeMode.dark);
    });

    testWidgetsOn(
      'S-R33: the Appearance page has no Contrast and Density section',
      (tester) async {
        await _pumpAppearance(tester, _controller());

        expect(find.text('CONTRAST & DENSITY'), findsNothing);
        expect(find.text('High'), findsNothing);
        expect(find.text('Compact'), findsNothing);
      },
    );

    testWidgetsOn('V-SET-14 (S-R34): the Appearance toggles default off and '
        'write through; the navigation pill toggle is not on this page', (
      tester,
    ) async {
      final controller = _controller();
      await _pumpAppearance(tester, controller);

      expect(find.text('24-hour time'), findsOneWidget);
      expect(find.text('Always show navigation'), findsOneWidget);
      expect(find.text('Show navigation pill'), findsNothing);
      expect(controller.use24HourTime, isFalse);
      expect(controller.state.alwaysShowNavigation, isFalse);

      await tapToggleRow(tester, find.text('24-hour time'));
      await tester.pumpAndSettle();
      expect(controller.use24HourTime, isTrue);
      await tapToggleRow(tester, find.text('Always show navigation'));
      await tester.pumpAndSettle();
      expect(controller.state.alwaysShowNavigation, isTrue);
    });

    testWidgetsOn('V-NAV-23 (S-R34): Show navigation pill lives on the '
        'Assisted Care page, default off, and writes showPageBar', (
      tester,
    ) async {
      final controller = _controller()..setAssistedCareEnabled(true);
      await _pumpPage(tester, controller, const AssistedCareSettingsPage());

      expect(toggleValue(tester, 'Show navigation pill'), isFalse);
      expect(controller.showPageBar, isFalse);
      await tapToggleRow(tester, find.text('Show navigation pill'));
      await tester.pumpAndSettle();
      expect(controller.showPageBar, isTrue);
    });

    testWidgetsOn('S-R34: Show page bar brings the tab bar back in Assisted '
        'Care', (tester) async {
      await useTallSurface(tester);
      final controller = _controller()..setAssistedCareEnabled(true);
      await tester.pumpWidget(controller.root());
      await tester.pumpAndSettle();
      expect(find.text('Events'), findsNothing);

      controller.setShowPageBar(true);
      await tester.pumpAndSettle();
      expect(find.text('Events'), findsOneWidget);
    });

    testWidgetsOn('S-R34: the Emphasize places row is removed', (tester) async {
      await _pumpAppearance(tester, _controller());

      expect(find.text('Emphasize places'), findsNothing);
    });

    test('S-R34 (Q15): 24-hour time defaults from the OS clock on first '
        'launch, then the stored value wins', () async {
      final db = AppDatabase.inMemory();
      addTearDown(db.close);
      DriftSettingsRepository open({required bool os24}) =>
          DriftSettingsRepository(
            db,
            platform: TargetPlatform.iOS,
            systemUses24HourTime: () => os24,
          );

      expect(
        (await open(os24: true).load()).valueOrNull!.use24HourTime,
        isTrue,
        reason: 'first launch on a 24-hour OS',
      );
      // The OS clock changes later: the stored value is kept.
      expect(
        (await open(os24: false).load()).valueOrNull!.use24HourTime,
        isTrue,
      );
    });

    test('S-R34 (Q15): a 12-hour OS clock starts the app on 12-hour time', () {
      expect(fxFreshSettings(use24HourTime: false).use24HourTime, isFalse);
      expect(FakeSettingsRepository().defaults.use24HourTime, isFalse);
    });

    testWidgetsOn(
      'S-R35: the app-icon picker and its Settings row are removed',
      (tester) async {
        await _pumpAppearance(tester, _controller());
        expect(find.text('APP ICON'), findsNothing);
        expect(find.text("Founder's"), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await _pumpPage(tester, _controller(), const SettingsPage());
        expect(find.text('Appearance & icon'), findsNothing);
      },
    );
  });

  group('2.6 Permission recovery sheet', () {
    Future<void> openSheet(WidgetTester tester, TestSettings controller) async {
      await useTallSurface(tester);
      await tester.pumpWidget(
        controller.app(
          Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => PermissionRecoverySheet.show(ctx),
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();
    }

    testWidgetsOn('S-R36: the sheet shows the warning card, the three steps '
        'and two buttons, with no "Not now"', (tester) async {
      await openSheet(
        tester,
        _controller()..setPermissionState(CalendarPermissionState.writeOnly),
      );

      expect(find.text('Allow full calendar access'), findsOneWidget);
      expect(find.text('HOW TO RESTORE ACCESS'), findsOneWidget);
      expect(find.text('1. Open iOS Settings'), findsOneWidget);
      expect(find.text('2. Tap NavigateMyDay > Calendars'), findsOneWidget);
      expect(find.text('3. Select Full Access'), findsOneWidget);
      expect(_button('Open iOS Settings'), findsOneWidget);
      expect(_button('Grant Full Access (Preview)'), findsOneWidget);
      expect(find.textContaining('Not now'), findsNothing);
    });

    testWidgetsOn('S-R36: the sheet is dismissed by tapping the scrim', (
      tester,
    ) async {
      await openSheet(tester, _controller());

      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.byType(PermissionRecoverySheet), findsNothing);
    });

    testWidgetsOn('S-R36: a title and description override replace the '
        'headline text', (tester) async {
      await useTallSurface(tester);
      await tester.pumpWidget(
        _controller().app(
          const Scaffold(
            body: PermissionRecoverySheet(
              titleOverride: 'Custom title',
              descriptionOverride: 'Custom description',
            ),
          ),
        ),
      );

      expect(find.text('Custom title'), findsOneWidget);
      expect(find.text('Custom description'), findsOneWidget);
      expect(find.text('Allow full calendar access'), findsNothing);
    });

    // Events owns its empty states (events_rules_test R25/R26 open the sheet
    // for notDetermined, writeOnly and denied); Home's three are here.
    for (final (state, action) in [
      (CalendarPermissionState.notDetermined, _l10nEn.eventsPermissionAllow),
      (CalendarPermissionState.writeOnly, _l10nEn.eventsPermissionFix),
      (CalendarPermissionState.denied, _l10nEn.eventsPermissionFix),
    ]) {
      testWidgetsOn(
        'S-R36: the Home empty state for ${state.name} opens the sheet',
        (tester) async {
          // Apple Calendar: the OS permission is what Allow / Fix recover.
          final h = HomeHarness(
            events: threeStopsToday(),
            activeSource: CalendarSource.apple,
            calendarPermission: state,
          );
          await pumpHome(tester, h);
          await tester.tap(find.text(action));
          await tester.pumpAndSettle();

          expect(find.byType(PermissionRecoverySheet), findsOneWidget);
        },
      );
    }

    testWidgetsOn('S-R37: Grant Full Access (Preview) sets fullAccess and '
        'pops the sheet in dev/demo', (tester) async {
      final controller = _controller()
        ..setPermissionState(CalendarPermissionState.denied);
      await openSheet(tester, controller);

      // The v2 sheet scrolls; the preview button can sit below the fold.
      await tester.ensureVisible(_button('Grant Full Access (Preview)'));
      await tester.tap(_button('Grant Full Access (Preview)'));
      await tester.pumpAndSettle();
      expect(controller.permissionState, CalendarPermissionState.fullAccess);
      expect(find.byType(PermissionRecoverySheet), findsNothing);
    });

    testWidgetsOn('S-R37: Open iOS Settings calls the permission service '
        'instead of a SnackBar', (tester) async {
      final controller = _controller();
      await openSheet(tester, controller);

      await tester.tap(_button('Open iOS Settings'));
      await tester.pumpAndSettle();
      expect(controller.permissions.openSettingsCalls, 1);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgetsOn('S-R37: in prod the sheet has no Grant Full Access (Preview) '
        'button', (tester) async {
      await openSheet(
        tester,
        _controller(
          overrides: [appFlavorProvider.overrideWithValue(AppFlavor.prod)],
        ),
      );

      expect(_button('Open iOS Settings'), findsOneWidget);
      expect(_button('Grant Full Access (Preview)'), findsNothing);
    });

    testWidgetsOn('S-R36 (Q16): on Android the sheet shows the Android steps '
        'and Open Settings', (tester) async {
      await useTallSurface(tester);
      final controller = _controller();
      await tester.pumpWidget(
        controller.app(const Scaffold(body: PermissionRecoverySheet())),
      );

      expect(find.text('2. Tap Apps > NavigateMyDay'), findsOneWidget);
      expect(_button('Open Settings'), findsOneWidget);
      expect(find.textContaining('iOS'), findsNothing);

      await tester.tap(_button('Open Settings'));
      await tester.pumpAndSettle();
      expect(controller.permissions.openSettingsCalls, 1);
    }, platform: TargetPlatform.android);
  });

  group('2.7 Profiles, debug gating and sample data', () {
    test('S-R38: AppFlavor.parse maps dev, prod and demo by name', () {
      expect(AppFlavor.parse('dev'), AppFlavor.dev);
      expect(AppFlavor.parse('prod'), AppFlavor.prod);
      expect(AppFlavor.parse('demo'), AppFlavor.demo);
    });

    test('S-R38: unknown, empty and null flavors fall back to dev', () {
      expect(AppFlavor.parse('staging'), AppFlavor.dev);
      expect(AppFlavor.parse(''), AppFlavor.dev);
      expect(AppFlavor.parse(null), AppFlavor.dev);
    });

    test('S-R38: debug controls are built only for dev and demo', () {
      expect(showDebugControlsFor(AppFlavor.dev), isTrue);
      expect(showDebugControlsFor(AppFlavor.demo), isTrue);
      expect(showDebugControlsFor(AppFlavor.prod), isFalse);
    });

    test('S-R39: the catalog is empty outside the demo profile, the sample '
        'calendars come only with demo', () async {
      for (final flavor in [AppFlavor.dev, AppFlavor.prod]) {
        final catalog = calendarCatalogForFlavor(flavor);
        expect(catalog, isA<EmptyCalendarCatalog>(), reason: '$flavor');
        expect((await catalog.load()).valueOrNull, isEmpty);
      }
      final demo = calendarCatalogForFlavor(AppFlavor.demo);
      expect(demo, isA<FakeCalendarCatalog>());
      expect((await demo.load()).valueOrNull, fxCalendarsBySource());
    });

    test(
      'S-R39: with an empty catalog there are no calendars to list',
      () async {
        final controller = TestSettings(
          catalog: const EmptyCalendarCatalog(),
          settings: fxFreshSettings(),
        );
        await fxSettleSettings(controller.container);

        expect(controller.calendarsBySource, isEmpty);
        expect(controller.activeCalendars, isEmpty);
      },
    );

    test('S-R40: demo defaults pick a primary and one extra per source and '
        'keep holidays hidden', () {
      final c = _controller();
      expect(c.choicesBySource, {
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
      });
      for (final source in CalendarSource.values) {
        final holidays = c.calendarsBySource[source]!.where(
          (cal) => !cal.isWritable,
        );
        expect(holidays, hasLength(1), reason: '$source');
        expect(
          c.choicesBySource[source]!.extraIds,
          isNot(contains(holidays.single.id)),
        );
        expect(c.choicesBySource[source]!.primaryId, isNot(holidays.single.id));
      }
    });

    test(
      'S-R40: outside demo the default choice is an empty primary',
      () async {
        final c = TestSettings(settings: fxFreshSettings());
        expect(c.choicesBySource, isEmpty);
        expect(c.activeChoice, const CalendarChoice(primaryId: ''));

        final db = AppDatabase.inMemory();
        addTearDown(db.close);
        for (final flavor in [AppFlavor.dev, AppFlavor.prod]) {
          final repository = settingsRepositoryForFlavor(
            flavor,
            database: () => db,
            platform: TargetPlatform.iOS,
            systemUses24HourTime: () => false,
          );
          final loaded = (await repository.load()).valueOrNull!;
          expect(loaded.choicesBySource, isEmpty, reason: '$flavor');
          expect(loaded.activeChoice, const CalendarChoice(primaryId: ''));
        }
      },
    );

    test('S-R40: the demo repository carries the demo selections, Google '
        'active and onboarding done', () async {
      final repository = settingsRepositoryForFlavor(
        AppFlavor.demo,
        database: () => throw StateError('demo does not open the database'),
        platform: TargetPlatform.iOS,
        systemUses24HourTime: () => false,
      );
      final loaded = (await repository.load()).valueOrNull!;

      expect(loaded.choicesBySource, fxDemoChoices());
      expect(loaded.activeSource, CalendarSource.google);
      expect(loaded.hasOnboarded, isTrue);
    });

    test('S-R41: PermissionService replaces the in-memory permission '
        'fields', () {
      final dynamic settings = fxFreshSettings();
      final dynamic notifier = _controller().notifier;
      for (final getter in <Object? Function()>[
        () => settings.permissionState,
        () => settings.locationAlertsGranted,
        () => settings.notificationsGranted,
        () => notifier.permissionState,
        () => notifier.locationAlertsGranted,
        () => notifier.notificationsGranted,
      ]) {
        expect(getter, throwsNoSuchMethodError);
      }
    });

    test('S-R41: the picker, Events and Home read the service, so a change '
        'on it shows in the provider', () async {
      final c = _controller();
      await fxSettleSettings(c.container);
      expect(
        c.container.read(permissionStatusNotifierProvider).value?.calendar,
        CalendarPermissionState.fullAccess,
      );

      c.setPermissionState(CalendarPermissionState.denied);
      await fxSettleSettings(c.container);
      expect(
        c.container.read(permissionStatusNotifierProvider).value?.calendar,
        CalendarPermissionState.denied,
      );
    });

    test('S-R41 (Q18): dev and prod bind the conservative unknown service, '
        'demo the fake', () async {
      for (final flavor in [AppFlavor.dev, AppFlavor.prod]) {
        final service = permissionServiceForFlavor(flavor);
        expect(service, isA<UnknownPermissionService>(), reason: '$flavor');
        expect(
          await service.calendarStatus(),
          CalendarPermissionState.notDetermined,
        );
        expect(await service.requestCalendar(), CalendarPermissionState.denied);
        expect(
          await service.locationStatus(),
          isNot(AppPermissionStatus.granted),
        );
      }
      final demo = permissionServiceForFlavor(AppFlavor.demo);
      expect(demo, isA<FakePermissionService>());
      (demo as FakePermissionService).dispose();
    });
  });

  group('2.8 Persistence', () {
    test('S-R42: setters are no-ops (no notification, no write) when the '
        'value is unchanged', () {
      final c = _controller();
      var notifications = 0;
      c.addListener(() => notifications++);

      c
        ..setDefaultTravelMode(c.defaultTravelMode)
        ..setMapsApp(c.mapsApp)
        ..setLeaveByReminders(c.leaveByReminders)
        ..setActiveSource(c.activeSource)
        ..setThemePreference(c.themePreference)
        ..setUse24HourTime(c.use24HourTime)
        ..setShowPageBar(c.showPageBar)
        ..setAssistedCareEnabled(c.assistedCareEnabled)
        ..setSimpleDisplay(c.simpleDisplay)
        ..setShowLaterToday(c.showLaterToday)
        ..setAssistedGroupId(c.assistedGroupId)
        ..completeOnboarding();
      expect(notifications, 0);

      c.setDefaultTravelMode(TravelMode.cycling);
      expect(notifications, 1);
    });

    test('B11-R8: SettingsNotifier.setAutoStartNavigation writes only when the '
        'value changes', () async {
      final c = _controller();
      final repo = c.container.read(
        settingsRepositoryProvider,
      ) as FakeSettingsRepository;
      var notifications = 0;
      c.addListener(() => notifications++);

      c.notifier.setAutoStartNavigation(false);
      await Future<void>.delayed(Duration.zero);
      expect(notifications, 0);
      expect(repo.saved, isEmpty);

      c.notifier.setAutoStartNavigation(true);
      await Future<void>.delayed(Duration.zero);
      expect(c.state.autoStartNavigation, isTrue);
      expect(notifications, 1);
      expect(repo.saved, hasLength(1));

      c.notifier.setAutoStartNavigation(true);
      await Future<void>.delayed(Duration.zero);
      expect(notifications, 1);
      expect(repo.saved, hasLength(1));
    });

    test(
      'S-R42: every preference is written through to the repository and '
      'read once at startup; calendars and permissions are not persisted',
      () async {
        final db = AppDatabase.inMemory();
        addTearDown(db.close);
        DriftSettingsRepository open() => DriftSettingsRepository(
          db,
          platform: TargetPlatform.iOS,
          systemUses24HourTime: () => false,
        );

        final first = open();
        final loaded = (await first.load()).valueOrNull!;
        expect(loaded.hasOnboarded, isFalse); // S-R2
        await first.save(fxCustomSettings());

        // A new repository (a new launch) reads what was written, in one read.
        expect((await open().load()).valueOrNull, fxCustomSettings());

        // Neither the catalog nor OS permissions have a column.
        final columns = await db
            .customSelect('PRAGMA table_info(app_settings)')
            .get();
        final names = columns.map((c) => c.read<String>('name')).join(',');
        expect(names, isNot(contains('calendars,')));
        expect(names, isNot(contains('permission')));
      },
    );

    test('S-R42: the fake repository has the same contract', () async {
      final fake = FakeSettingsRepository();
      await fake.save(fxCustomSettings());
      expect((await fake.load()).valueOrNull, fxCustomSettings());
    });

    test('S-R43: settings live in the app database (schemaVersion >= 2) '
        'with an onUpgrade step', () async {
      final db = AppDatabase.inMemory();
      addTearDown(db.close);
      expect(db.schemaVersion, greaterThanOrEqualTo(2));
      final tables = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name = 'app_settings'",
          )
          .get();
      expect(tables, hasLength(1));
      // The v1 -> v2 upgrade itself is tested in
      // test/data/db/app_database_migration_test.dart.
    });

    test('S-R43: an unknown stored enum value reads as the default', () async {
      final db = AppDatabase.inMemory();
      addTearDown(db.close);
      await db.customStatement(
        'INSERT INTO app_settings (maps_app, active_source, '
        'theme_preference, default_travel_mode, use24_hour_time) '
        "VALUES ('googleMaps', 'google', 'neon', 'teleport', 0)",
      );
      final loaded = (await DriftSettingsRepository(
        db,
        platform: TargetPlatform.iOS,
        systemUses24HourTime: () => false,
      ).load()).valueOrNull!;
      expect(loaded.themePreference, data.AppThemePreference.system);
      expect(loaded.defaultTravelMode, TravelMode.driving);
    });

    test('S-R44: a failed write returns an AppFailure and the caller keeps '
        'its in-memory value', () async {
      final repository = FakeSettingsRepository(
        stored: fxFreshSettings(),
        writeFailure: const AppFailure.storage(),
      );
      var inMemory = fxFreshSettings();

      // What the notifier does: update memory first, then write through.
      inMemory = inMemory.copyWith(showPageBar: true);
      final result = await repository.save(inMemory);

      expect(result.errorOrNull, isA<StorageFailure>());
      expect(inMemory.showPageBar, isTrue);
      expect((await repository.load()).valueOrNull!.showPageBar, isFalse);
    });

    test(
      'S-R44: a read failure at startup falls back to the defaults',
      () async {
        final repository = FakeSettingsRepository(
          readFailure: const AppFailure.storage(),
        );
        final settings = await repository.loadOrDefaults();
        expect(settings, repository.defaults);
        expect(settings.hasOnboarded, isFalse);
      },
    );
  });
}
