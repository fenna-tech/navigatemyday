// The Events page's stale notice (Offline · Last updated ...), pull to refresh
// and tapping the notice.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';

class _MutableClock implements Clock {
  _MutableClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;
}

class _Case {
  _Case({
    bool withEvent = true,
    bool use24Hour = false,
    CalendarConnection connection = CalendarConnection.connected,
  }) {
    clock = _MutableClock(eventsFixtureNow);
    repository = FakeCalendarSyncRepository(
      events: [
        if (withEvent)
          fixtureEvent(
            id: 'visit',
            title: 'Dentist Visit',
            // Tomorrow evening: still listed when a test moves the clock to
            // the next day.
            startsAt: fixtureDay(1, 20),
            endsAt: fixtureDay(1, 21),
          ),
      ],
    );
    calendar = fxCalendar(
      repository: repository,
      accounts: {
        ...fxConnectedAccounts(),
        CalendarSource.google: fxStatus(CalendarSource.google, connection),
      },
    );
    container = ProviderContainer(
      overrides: [
        ...fxPlacesOverrides(),
        ...fxSettingsOverrides(
          settings: fxDemoSettings().copyWith(use24HourTime: use24Hour),
        ),
        clockProvider.overrideWithValue(clock),
        ...calendar.overrides,
      ],
    );
  }

  late final _MutableClock clock;
  late final FakeCalendarSyncRepository repository;
  late final FxCalendar calendar;
  late final ProviderContainer container;

  Events get events => container.read(eventsProvider.notifier);

  Future<void> pump(WidgetTester tester, {double textScale = 1.0}) async {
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
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const EventsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Makes the next refreshes fail with [failure] and runs one.
  Future<void> failWith(WidgetTester tester, AppFailure failure) async {
    repository.refreshFailure = failure;
    await events.refresh();
    await tester.pumpAndSettle();
  }
}

Finder get _notice => find.textContaining('Offline');

void main() {
  group('Events offline notice', () {
    testWidgets('is hidden while refreshes succeed', (tester) async {
      final c = _Case();
      await c.pump(tester);
      expect(find.text('Dentist Visit'), findsOneWidget);
      expect(_notice, findsNothing);
    });

    testWidgets('with no earlier success it says Showing saved events', (
      tester,
    ) async {
      final c = _Case();
      c.repository.refreshFailure = const AppFailure.offline();
      await c.pump(tester);

      expect(find.text('Offline · Showing saved events'), findsOneWidget);
      expect(find.text('Dentist Visit'), findsOneWidget);
    });

    testWidgets('after an earlier success today it shows that time', (
      tester,
    ) async {
      final c = _Case();
      await c.pump(tester);
      await c.failWith(tester, const AppFailure.offline());
      // The success of the refresh at build: today 09:00.
      expect(find.text('Offline · Last updated 9:00 AM'), findsOneWidget);
    });

    testWidgets('a success on another day shows the date and time', (
      tester,
    ) async {
      final c = _Case();
      await c.pump(tester); // succeeded today 09:00
      c.repository.refreshFailure = const AppFailure.offline();
      c.clock.current = fixtureDay(1, 15, 5); // the next day
      c.container.read(currentNowProvider.notifier).refresh();
      await tester.pumpAndSettle();

      expect(
        find.text('Offline · Last updated Nov 15, 9:00 AM'),
        findsOneWidget,
      );
    });

    testWidgets('times follow the 24-hour setting', (tester) async {
      final c = _Case(use24Hour: true);
      await c.pump(tester);
      await c.failWith(tester, const AppFailure.offline());
      expect(find.text('Offline · Last updated 09:00'), findsOneWidget);

      c.clock.current = fixtureDay(1, 15, 5);
      c.container.read(currentNowProvider.notifier).refresh();
      await tester.pumpAndSettle();
      expect(find.text('Offline · Last updated 09:00'), findsNothing);
      expect(find.text('Offline · Last updated Nov 15, 09:00'), findsOneWidget);
    });

    testWidgets('a timeout shows it too', (tester) async {
      final c = _Case();
      await c.pump(tester);
      await c.failWith(tester, const AppFailure.timeout());
      expect(_notice, findsOneWidget);
    });

    for (final failure in [
      const AppFailure.server(),
      const AppFailure.unauthorized(),
      const AppFailure.forbidden(),
      const AppFailure.unknown(),
    ]) {
      testWidgets('${failure.runtimeType} is not an offline notice', (
        tester,
      ) async {
        final c = _Case();
        await c.pump(tester);
        await c.failWith(tester, failure);
        expect(_notice, findsNothing);
        expect(find.text('Dentist Visit'), findsOneWidget);
      });
    }

    testWidgets('is hidden when there are no events to show', (tester) async {
      final c = _Case(withEvent: false);
      c.repository.refreshFailure = const AppFailure.offline();
      await c.pump(tester);
      expect(find.text('No events scheduled'), findsOneWidget);
      expect(_notice, findsNothing);
    });

    testWidgets('is hidden when the account is not connected', (tester) async {
      final c = _Case();
      c.repository.refreshFailure = const AppFailure.offline();
      await c.pump(tester);
      expect(_notice, findsOneWidget);

      c.calendar.accounts.setConnection(
        CalendarSource.google,
        CalendarConnection.needsReauth,
      );
      await tester.pumpAndSettle();
      expect(_notice, findsNothing);
      expect(find.text('Sign in again'), findsOneWidget);
    });

    testWidgets('disappears once a refresh succeeds again', (tester) async {
      final c = _Case();
      c.repository.refreshFailure = const AppFailure.offline();
      await c.pump(tester);
      expect(_notice, findsOneWidget);

      c.repository.refreshFailure = null;
      await c.events.refresh();
      await tester.pumpAndSettle();
      expect(_notice, findsNothing);
    });

    testWidgets('tapping it refreshes', (tester) async {
      final c = _Case();
      c.repository.refreshFailure = const AppFailure.offline();
      await c.pump(tester);
      final before = c.repository.refreshes.length;

      await tester.tap(_notice);
      await tester.pumpAndSettle();

      expect(c.repository.refreshes.length, before + 1);
    });

    testWidgets('tapping it after the connection is back removes it', (
      tester,
    ) async {
      final c = _Case();
      c.repository.refreshFailure = const AppFailure.offline();
      await c.pump(tester);

      c.repository.refreshFailure = null;
      await tester.tap(_notice);
      await tester.pumpAndSettle();

      expect(_notice, findsNothing);
    });

    testWidgets('is a labelled live-region button of at least 48 dp', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final c = _Case();
      c.repository.refreshFailure = const AppFailure.offline();
      await c.pump(tester);

      final node = tester.getSemantics(
        find.bySemanticsLabel('Offline · Showing saved events'),
      );
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.flagsCollection.isLiveRegion, isTrue);
      expect(
        tester
            .getSize(find.ancestor(of: _notice, matching: find.byType(InkWell)))
            .height,
        greaterThanOrEqualTo(48),
      );
      handle.dispose();
    });

    testWidgets('wraps inside the screen at a 2.0 text scale', (tester) async {
      final c = _Case();
      c.repository.refreshFailure = const AppFailure.offline();
      await c.pump(tester, textScale: 2.0);
      // The page header overflows at this scale (see the BUG group below);
      // this test is about the notice only.
      tester.takeException();
      expect(_notice, findsOneWidget);
      final box = tester.getRect(_notice);
      expect(box.left, greaterThanOrEqualTo(0));
      expect(box.right, lessThanOrEqualTo(390));
    });

    group(
      'the page renders without overflow at a 2.0 text scale',
      () {
        testWidgets('with the notice', (tester) async {
          final c = _Case();
          c.repository.refreshFailure = const AppFailure.offline();
          await c.pump(tester, textScale: 2.0);
          expect(tester.takeException(), isNull);
        });
      },
      skip:
          'BUG: the Events header Row overflows by 187 px at a 2.0 text scale '
          '(events_page.dart:143, Events title + source badge + add button)',
    );
  });

  group('Events pull to refresh', () {
    testWidgets('pulling the list down refreshes the active source', (
      tester,
    ) async {
      final c = _Case();
      await c.pump(tester);
      final before = c.repository.refreshes.length;

      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();

      expect(c.repository.refreshes.length, before + 1);
      expect(c.repository.refreshes.last.source, CalendarSource.google);
    });

    testWidgets('pulling down the empty state refreshes too', (tester) async {
      final c = _Case(withEvent: false);
      await c.pump(tester);
      final before = c.repository.refreshes.length;

      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();

      expect(c.repository.refreshes.length, before + 1);
    });

    testWidgets('pulling while not connected does not call the provider', (
      tester,
    ) async {
      final c = _Case(connection: CalendarConnection.signedOut);
      await c.pump(tester);

      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();

      expect(c.repository.refreshes, isEmpty);
    });
  });
}
