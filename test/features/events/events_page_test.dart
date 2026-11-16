import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/fakes/sample_events.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/maps/maps_launcher_provider.dart';
import 'package:navigatemyday/features/events/widgets/now_refresher.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/events_strings.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/events/widgets/event_editor_sheet.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';

import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';

void main() {
  group('EventsPage & Calendar Events Widget Tests', () {
    late FakePermissionService permissions;
    late ProviderContainer container;
    late FakeMapsLauncher maps;

    setUp(() {
      permissions = FakePermissionService();
      maps = FakeMapsLauncher();
      final clock = FixedClock(DateTime(2026, 11, 15, 9, 0));
      container = ProviderContainer(
        overrides: [
          // The four legacy sample places (Home, Gym, Oak Clinic, Pharmacy).
          ...fxPlacesOverrides(),
          ...fxSettingsOverrides(
            settings: fxDemoSettings(),
            permissions: permissions,
          ),
          mapsLauncherProvider.overrideWithValue(maps),
          clockProvider.overrideWithValue(clock),
          // The fixed table, as in the demo flavor (R43).
          etaEstimatorProvider.overrideWithValue(const FixedEtaEstimator()),
          // Calendar events from the sync repository, group events local.
          ...fxCalendarOverrides(events: buildSampleEvents(clock.now())),
        ],
      );
    });

    tearDown(() => container.dispose());

    SettingsNotifier settingsNotifier() =>
        container.read(settingsNotifierProvider.notifier);

    Widget buildTestWidget() {
      return UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const NowRefresher(child: EventsPage()),
        ),
      );
    }

    testWidgets(
      'renders Events header, Today / Tomorrow day headers, Dentist Appointment, Care Team Check-in, and US Holidays (Read-only)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        // US Holidays is on the Holidays calendar, hidden unless chosen (R9).
        settingsNotifier().toggleExtraCalendar(
          'google_holidays',
          enabled: true,
        );
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Events header and active source
        expect(find.text('Events'), findsOneWidget);
        expect(find.text('Google'), findsOneWidget);

        // Day headers
        expect(find.textContaining('Today'), findsOneWidget);
        expect(find.textContaining('Tomorrow'), findsOneWidget);

        // Events
        expect(find.text('Dentist Appointment'), findsOneWidget);
        expect(find.text('Care Team Check-in'), findsOneWidget);
        expect(find.text('US Holidays'), findsOneWidget);

        // Read-only indicator on US Holidays
        expect(find.text('Read-only'), findsOneWidget);
      },
    );

    testWidgets(
      'tapping Dentist Appointment opens EventDetailSheet, changing travel mode override to Walking updates ETA text (38 min walking), and tapping Start directions opens Maps with the Walking override',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Tap Dentist Appointment
        await tester.tap(find.text('Dentist Appointment'));
        await tester.pumpAndSettle();

        expect(find.byType(EventDetailSheet), findsOneWidget);
        expect(find.text('123 Main St, Suite 400'), findsOneWidget);
        expect(find.text('18 min driving'), findsOneWidget);

        // Change travel mode override to Walking
        await tester.tap(find.text('Walking'));
        await tester.pumpAndSettle();

        // Verify ETA text updates to 38 min walking
        expect(find.text('38 min walking'), findsOneWidget);
        expect(find.text('Reset to default'), findsOneWidget);

        // Tap Start directions
        await tester.tap(find.text('Start directions'));
        await tester.pump();

        expect(maps.calls, hasLength(1));
        expect(maps.calls.single.address, '123 Main St, Suite 400');
        expect(maps.calls.single.mode, TravelMode.walking);
      },
    );

    testWidgets(
      'tapping + opens EventEditorSheet, switching location tab to Saved places, tapping Home, entering title "Family Dinner", and tapping Save adds the event to the list',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Tap + button
        await tester.tap(find.byIcon(CupertinoIcons.add));
        await tester.pumpAndSettle();

        expect(find.byType(EventEditorSheet), findsOneWidget);
        expect(find.text('New event'), findsOneWidget);

        // Switch location tab to Saved places
        await tester.tap(find.text('Saved places'));
        await tester.pumpAndSettle();

        // Tap Home saved place
        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();

        // Enter title "Family Dinner"
        await tester.enterText(find.byType(TextField).first, 'Family Dinner');
        await tester.pumpAndSettle();

        // Tap Save
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        // Verify sheet is closed and event is in the list
        expect(find.byType(EventEditorSheet), findsNothing);
        expect(find.text('Family Dinner'), findsOneWidget);
      },
    );

    testWidgets(
      'Apple: notDetermined permission shows the Allow empty state instead of the list, and Allow opens the recovery sheet (R26)',
      (WidgetTester tester) async {
        // Apple Calendar is gated by the OS permission.
        settingsNotifier().setActiveSource(CalendarSource.apple);
        permissions.calendar = CalendarPermissionState.notDetermined;
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Dentist Appointment'), findsNothing);
        expect(
          find.text(EventsStrings.permissionNotDeterminedTitle),
          findsOneWidget,
        );
        expect(
          find.text(EventsStrings.permissionNotDeterminedBody),
          findsOneWidget,
        );
        expect(find.text(EventsStrings.permissionDeniedMessage), findsNothing);
        expect(find.text(EventsStrings.permissionFixAction), findsNothing);
        final allow = find.text(EventsStrings.permissionAllowAction);
        expect(allow, findsOneWidget);

        await tester.tap(allow);
        await tester.pumpAndSettle();
        expect(find.byType(PermissionRecoverySheet), findsOneWidget);
      },
    );

    testWidgets(
      'Apple: writeOnly permission shows the write-only empty state instead of the list, and Fix opens the recovery sheet (R26)',
      (WidgetTester tester) async {
        settingsNotifier().setActiveSource(CalendarSource.apple);
        permissions.calendar = CalendarPermissionState.writeOnly;
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Dentist Appointment'), findsNothing);
        expect(
          find.text(EventsStrings.permissionWriteOnlyMessage),
          findsOneWidget,
        );
        expect(
          find.text(EventsStrings.permissionNotDeterminedTitle),
          findsNothing,
        );
        expect(find.text(EventsStrings.permissionAllowAction), findsNothing);
        final fix = find.text(EventsStrings.permissionFixAction);
        expect(fix, findsOneWidget);

        await tester.tap(fix);
        await tester.pumpAndSettle();
        expect(find.byType(PermissionRecoverySheet), findsOneWidget);
      },
    );
  });
}
