// ReminderCoordinator.start/stop (review fixes): a second start swaps the copy
// only; after stop() nothing syncs.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/reminder_coordinator.dart';
import 'package:navigatemyday/data/fakes/fake_notification_scheduler.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';
import 'package:navigatemyday/data/reminders/reminder_copy.dart';
import 'package:navigatemyday/data/reminders/reminder_sync.dart';
import 'package:navigatemyday/data/reminders/reminder_sync_provider.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/l10n/app_localizations_en.dart';

import '../fixtures/events_fixtures.dart';
import '../fixtures/home_fixtures.dart';

/// English copy with a recognisable title.
class _LoudL10n extends AppLocalizationsEn {
  @override
  String reminderTitle(int leadMinutes, String eventTitle) =>
      'LOUD $eventTitle';
}

/// Counts [sync] calls and keeps the copy of each.
class _RecordingSync extends ReminderSync {
  _RecordingSync()
    : super(
        scheduler: FakeNotificationScheduler(),
        eta: const FixedEtaEstimator(),
        clock: MutableClock(eventsFixtureNow),
      );

  final List<ReminderCopy> copies = [];

  int get calls => copies.length;

  @override
  Future<void> sync({
    required List<CalendarEvent> events,
    required AppSettings settings,
    required ReminderCopy copy,
    bool authoritative = true,
  }) async {
    copies.add(copy);
  }
}

void main() {
  late HomeHarness h;
  late _RecordingSync sync;
  late ReminderCoordinator coordinator;
  final english = lookupAppLocalizations(const Locale('en'));

  void setUpHarness() {
    sync = _RecordingSync();
    h = HomeHarness(
      events: threeStopsToday(),
      overrides: [reminderSyncProvider.overrideWithValue(sync)],
    );
    coordinator = h.container.read(reminderCoordinatorProvider);
  }

  void toggleReminders() => h.settings.setLeaveByReminders(
    !h.container.read(settingsNotifierProvider).leaveByReminders,
  );

  String titleOf(ReminderCopy copy) =>
      copy.title(eventTitle: 'Dentist', leadMinutes: 10);

  group('a second start', () {
    testWidgets('does not run an extra immediate sync', (tester) async {
      setUpHarness();

      coordinator.start(english);
      await tester.pump();
      expect(sync.calls, 1);
      // Let the providers that load after start (permissions, events) finish
      // their own debounced sync, so the count is steady.
      await tester.pump(const Duration(seconds: 2));
      final steady = sync.calls;

      coordinator.start(_LoudL10n());
      await tester.pump();
      expect(sync.calls, steady);
      await tester.pump(const Duration(seconds: 2));
      expect(sync.calls, steady);
    });

    testWidgets('does not add subscriptions: one change syncs once', (
      tester,
    ) async {
      setUpHarness();
      coordinator.start(english);
      coordinator.start(_LoudL10n());
      coordinator.start(english);
      await tester.pump(const Duration(seconds: 2)); // steady
      final before = sync.calls;

      toggleReminders();
      await tester.pump(const Duration(seconds: 2));

      expect(sync.calls, before + 1);
    });

    testWidgets('swaps the copy used by the next sync', (tester) async {
      setUpHarness();
      coordinator.start(english);
      await tester.pump();
      expect(titleOf(sync.copies.last), 'Leave in 10 min for Dentist');

      coordinator.start(_LoudL10n());
      toggleReminders();
      await tester.pump(const Duration(seconds: 2));

      expect(sync.calls, 2);
      expect(titleOf(sync.copies.last), 'LOUD Dentist');
    });
  });

  group('after stop', () {
    testWidgets('settings changes and lifecycle resumes sync nothing', (
      tester,
    ) async {
      setUpHarness();
      coordinator.start(english);
      await tester.pump(const Duration(seconds: 2)); // steady
      final before = sync.calls;

      coordinator.stop();
      toggleReminders();
      coordinator.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 3));

      expect(sync.calls, before);
    });

    testWidgets('a debounced sync that was pending never runs', (tester) async {
      setUpHarness();
      coordinator.start(english);
      await tester.pump(const Duration(seconds: 2)); // steady
      final before = sync.calls;

      toggleReminders(); // schedules a debounced sync
      coordinator.stop();
      await tester.pump(const Duration(seconds: 3));

      expect(sync.calls, before);
    });

    testWidgets('stop without start, and stop twice, are harmless', (
      tester,
    ) async {
      setUpHarness();

      coordinator.stop();
      coordinator.start(english);
      await tester.pump();
      coordinator.stop();
      coordinator.stop();
      await tester.pump(const Duration(seconds: 2));

      expect(sync.calls, 1);
    });

    testWidgets('start after stop syncs again once and listens again', (
      tester,
    ) async {
      setUpHarness();
      coordinator.start(english);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2)); // steady
      coordinator.stop();
      final stopped = sync.calls;

      coordinator.start(english);
      await tester.pump();
      expect(sync.calls, stopped + 1);

      toggleReminders();
      await tester.pump(const Duration(seconds: 2));
      expect(sync.calls, stopped + 2);
    });
  });
}
