// ReminderCoordinator lifecycle (M14-5): the first sync runs at start without
// the debounce, later changes are debounced by 1 s, and no timer outlives
// the shell or the provider ("A Timer is still pending" regression).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_shell.dart';
import 'package:navigatemyday/app/reminder_coordinator.dart';
import 'package:navigatemyday/data/fakes/fake_notification_scheduler.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';
import 'package:navigatemyday/data/reminders/reminder_copy.dart';
import 'package:navigatemyday/data/reminders/reminder_sync.dart';
import 'package:navigatemyday/data/reminders/reminder_sync_provider.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import '../fixtures/events_fixtures.dart';
import '../fixtures/home_fixtures.dart';

/// Counts [sync] calls; schedules nothing.
class _CountingSync extends ReminderSync {
  _CountingSync()
    : super(
        scheduler: FakeNotificationScheduler(),
        eta: const FixedEtaEstimator(),
        clock: MutableClock(eventsFixtureNow),
      );

  int calls = 0;

  @override
  Future<void> sync({
    required List<CalendarEvent> events,
    required AppSettings settings,
    required ReminderCopy copy,
    bool authoritative = true,
  }) async {
    calls++;
  }
}

void main() {
  late HomeHarness h;
  late _CountingSync sync;

  void setUpHarness() {
    sync = _CountingSync();
    h = HomeHarness(
      events: threeStopsToday(),
      overrides: [reminderSyncProvider.overrideWithValue(sync)],
    );
  }

  void toggleReminders() => h.settings.setLeaveByReminders(
    !h.container.read(settingsNotifierProvider).leaveByReminders,
  );

  Future<void> pumpShell(WidgetTester tester) => tester.pumpWidget(
    UncontrolledProviderScope(
      container: h.container,
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const AppShell(),
      ),
    ),
  );

  testWidgets('the first sync runs right after the first frame, '
      'without the debounce', (tester) async {
    setUpHarness();
    await pumpShell(tester);
    // pumpWidget ran the first frame and its post-frame callbacks; no time
    // has passed.
    expect(sync.calls, 1);
    // Let Riverpod's zero-length scheduler timer from the harness setup run.
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('later changes are debounced by 1 s', (tester) async {
    setUpHarness();
    await pumpShell(tester);
    await tester.pump();
    final before = sync.calls;

    toggleReminders();
    await tester.pump(const Duration(milliseconds: 900));
    expect(sync.calls, before);
    await tester.pump(const Duration(milliseconds: 200));
    expect(sync.calls, before + 1);
  });

  testWidgets('disposing the shell cancels a pending debounce timer', (
    tester,
  ) async {
    setUpHarness();
    await pumpShell(tester);
    await tester.pump();
    final before = sync.calls;

    toggleReminders();
    // Unmount the shell while the debounce is pending. The harness'
    // container outlives the tree (it is disposed in tearDown), so the
    // shell itself must stop the coordinator; a pending timer here fails
    // the test with "A Timer is still pending".
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
    expect(sync.calls, before);

    // Later changes no longer sync either.
    toggleReminders();
    await tester.pump(const Duration(seconds: 2));
    expect(sync.calls, before);
  });

  testWidgets('disposing the provider cancels a pending debounce timer', (
    tester,
  ) async {
    setUpHarness();
    final coordinator = h.container.read(reminderCoordinatorProvider);
    coordinator.start(lookupAppLocalizations(const Locale('en')));
    await tester.pump();
    expect(sync.calls, 1);

    toggleReminders();
    h.container.invalidate(reminderCoordinatorProvider);
    h.container.read(reminderCoordinatorProvider);
    await tester.pump(const Duration(seconds: 2));
    expect(sync.calls, 1);
  });
}
