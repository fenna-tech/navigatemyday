// Tapping a leave-by reminder opens its event (M14-5): `EventsPage` opens the
// detail sheet for `pendingEventIdProvider`, even when the event has not
// loaded yet (cold start), and drops an id it cannot find.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';
import 'package:navigatemyday/data/maps/maps_launcher_provider.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/pending_event_provider.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/events/widgets/now_refresher.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';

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
      overrides: [
        ...fxPlacesOverrides(),
        ...fxSettingsOverrides(settings: fxDemoSettings()),
        mapsLauncherProvider.overrideWithValue(FakeMapsLauncher()),
        clockProvider.overrideWithValue(FixedClock(eventsFixtureNow)),
        etaEstimatorProvider.overrideWithValue(const FixedEtaEstimator()),
        ...fxCalendar(events: const [], repository: repository).overrides,
      ],
    );
    addTearDown(container.dispose);
  }

  String? pending() => container.read(pendingEventIdProvider);
  void setPending(String? id) =>
      container.read(pendingEventIdProvider.notifier).state = id;

  Future<void> pumpEvents(WidgetTester tester, {bool settle = true}) async {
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
          home: const NowRefresher(child: EventsPage()),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  group('a pending event id for an event already in the list', () {
    testWidgets('opens its detail sheet and clears the id', (tester) async {
      setUpContainer([_dentist()]);
      await pumpEvents(tester);
      expect(find.text('Dentist Appointment'), findsOneWidget);
      expect(find.byType(EventDetailSheet), findsNothing);

      setPending('dentist-1');
      await tester.pumpAndSettle();

      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(find.text('123 Main St'), findsWidgets);
      expect(pending(), isNull);
    });

    testWidgets('opens exactly one sheet', (tester) async {
      setUpContainer([_dentist()]);
      await pumpEvents(tester);

      setPending('dentist-1');
      await tester.pumpAndSettle();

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

      setPending('dentist-1');
      await tester.pumpAndSettle();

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

      // Nothing to open yet; the id waits for the sync.
      expect(find.byType(EventDetailSheet), findsNothing);
      expect(pending(), 'demo-google-1');

      await repository.createEvent(CalendarSource.google, _dentist());
      await tester.pumpAndSettle();

      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(pending(), isNull);
      repository.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailSheet), findsOneWidget);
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

      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(pending(), isNull);
      repository.gate!.complete();
      await tester.pumpAndSettle();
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
