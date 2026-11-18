// Tapping a leave-by reminder opens its event (M14-5, V-NAV-18): the router
// redirect for `/events/:id` (or `/home/event/:id` in Assisted Care without
// the pill) stores the id in `pendingReminderEventProvider`, and the app shell
// opens the detail sheet on the root navigator once the event is in the list.
// When it is not, the shell refreshes once, then drops the id.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/app/pending_reminder_event.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';
import 'package:navigatemyday/data/maps/maps_launcher_provider.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/app_harness.dart';
import '../../support/calendar_test_overrides.dart';
import '../../support/override_utils.dart';

/// A sync repository whose refresh can be held back.
class _GatedRepository extends FakeCalendarSyncRepository {
  _GatedRepository({super.events});

  /// When set, [refresh] waits for it.
  Completer<void>? gate;

  @override
  Future<SyncOutcome> refresh(
    CalendarSource source,
    Set<String> calendarIds, {
    required DateTime nowUtc,
  }) async {
    final g = gate;
    if (g != null) {
      refreshes.add((source: source, calendarIds: Set.of(calendarIds)));
      await g.future;
    }
    return super.refresh(source, calendarIds, nowUtc: nowUtc);
  }
}

CalendarEvent _dentist() => fixtureEvent(
  id: 'dentist-1',
  title: 'Dentist Appointment',
  location: '123 Main St',
  startsAt: fixtureDay(0, 18),
  endsAt: fixtureDay(0, 19),
);

void main() {
  late _GatedRepository repository;
  late ProviderContainer container;

  void setUpContainer(List<CalendarEvent> events) {
    repository = _GatedRepository(events: events);
    container = ProviderContainer(
      overrides: dedupeOverrides([
        ...fxPlacesOverrides(),
        ...fxSettingsOverrides(settings: fxDemoSettings()),
        mapsLauncherProvider.overrideWithValue(FakeMapsLauncher()),
        clockProvider.overrideWithValue(FixedClock(eventsFixtureNow)),
        etaEstimatorProvider.overrideWithValue(const FixedEtaEstimator()),
        ...fxCalendar(events: const [], repository: repository).overrides,
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
  }

  String? pending() => container.read(pendingReminderEventProvider);
  void setPending(String? id) =>
      container.read(pendingReminderEventProvider.notifier).state = id;

  Future<void> pumpEvents(WidgetTester tester) => pumpAppAt(
    tester,
    container,
    size: const Size(390, 844),
    location: AppRoutes.events,
  );

  /// A reminder tap: the same route the shell takes (V-NAV-18).
  Future<void> tapReminder(WidgetTester tester, String id) =>
      goTo(tester, container, AppRoutes.eventReminder(id));

  group('a reminder tap for an event already in the list', () {
    testWidgets('opens its detail sheet on the Events branch and clears the '
        'id', (tester) async {
      setUpContainer([_dentist()]);
      await pumpEvents(tester);
      expect(find.text('Dentist Appointment'), findsOneWidget);
      expect(find.byType(EventDetailSheet), findsNothing);

      await tapReminder(tester, 'dentist-1');

      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(find.text('123 Main St'), findsWidgets);
      expect(pending(), isNull);
      expect(currentLocation(container), AppRoutes.events);
    });

    testWidgets('while another page is open dismisses it and the sheet first', (
      tester,
    ) async {
      setUpContainer([_dentist()]);
      // 800 wide: the Settings "Remind me" row overflows at 390 dp (reported
      // as a bug in the work report), which is not what this test checks.
      await pumpAppAt(tester, container);
      await goTo(tester, container, AppRoutes.settings);
      expect(currentLocation(container), AppRoutes.settings);

      goDismissingOverlays(
        container.read(appRouterProvider),
        AppRoutes.eventReminder('dentist-1'),
      );
      await tester.pumpAndSettle();

      expect(currentLocation(container), AppRoutes.events);
      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(pending(), isNull);
    });

    testWidgets('opens exactly one sheet', (tester) async {
      setUpContainer([_dentist()]);
      await pumpEvents(tester);

      await tapReminder(tester, 'dentist-1');

      expect(find.byType(EventDetailSheet), findsOneWidget);
    });

    testWidgets('opens the sheet of the tapped event, not another', (
      tester,
    ) async {
      final other = fixtureEvent(
        id: 'pharmacy-1',
        title: 'Pharmacy Pickup',
        location: '450 Oak Ave',
        startsAt: fixtureDay(0, 17),
        endsAt: fixtureDay(0, 17, 30),
      );
      setUpContainer([other, _dentist()]);
      await pumpEvents(tester);

      await tapReminder(tester, 'dentist-1');

      final sheet = find.byType(EventDetailSheet);
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.text('123 Main St')),
        findsWidgets,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('450 Oak Ave')),
        findsNothing,
      );
    });
  });

  group('a pending event id set before the events load (cold start)', () {
    testWidgets('opens once the event appears and clears the id', (
      tester,
    ) async {
      setUpContainer(const []);
      repository.gate = Completer<void>(); // the first sync is still running
      setPending('demo-google-1'); // the id createEvent will assign
      await pumpEvents(tester);

      // Nothing to open yet; the id waits for the refresh in flight.
      expect(find.byType(EventDetailSheet), findsNothing);
      expect(pending(), 'demo-google-1');

      await repository.createEvent(CalendarSource.google, _dentist());
      repository.gate!.complete();
      await tester.pumpAndSettle();

      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(pending(), isNull);
    });

    testWidgets('an id set before the page is built opens once the events '
        'arrive', (tester) async {
      setUpContainer([_dentist()]);
      setPending('dentist-1');

      await pumpEvents(tester);

      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(pending(), isNull);
    });
  });

  group('an unknown pending event id', () {
    testWidgets('is cleared after the refresh completes, opening nothing', (
      tester,
    ) async {
      setUpContainer([_dentist()]);
      await pumpEvents(tester);
      final refreshesBefore = repository.refreshes.length;

      setPending('does-not-exist');
      await tester.pumpAndSettle();

      expect(pending(), isNull);
      expect(find.byType(EventDetailSheet), findsNothing);
      expect(repository.refreshes.length, greaterThan(refreshesBefore));
    });

    testWidgets('is kept while the refresh is still running', (tester) async {
      setUpContainer([_dentist()]);
      await pumpEvents(tester);

      repository.gate = Completer<void>();
      setPending('does-not-exist');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(pending(), 'does-not-exist');
      expect(find.byType(EventDetailSheet), findsNothing);

      repository.gate!.complete();
      await tester.pumpAndSettle();

      expect(pending(), isNull);
      expect(find.byType(EventDetailSheet), findsNothing);
    });

    testWidgets('does not clear a newer id that was set while refreshing', (
      tester,
    ) async {
      setUpContainer([_dentist()]);
      await pumpEvents(tester);

      repository.gate = Completer<void>();
      setPending('does-not-exist');
      await tester.pump();
      setPending('dentist-1'); // the user tapped another reminder
      await tester.pumpAndSettle();

      // The shell handles one request at a time: the refresh for the first id
      // is still running, so nothing opens and the newer id is kept.
      expect(find.byType(EventDetailSheet), findsNothing);
      expect(pending(), 'dentist-1');

      repository.gate!.complete();
      await tester.pumpAndSettle();

      // When the refresh ends, the newest id is the one that opens.
      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(pending(), isNull);
    });

    testWidgets('clearing to null does nothing', (tester) async {
      setUpContainer([_dentist()]);
      await pumpEvents(tester);

      setPending(null);
      await tester.pumpAndSettle();

      expect(find.byType(EventDetailSheet), findsNothing);
      expect(pending(), isNull);
    });
  });
}
