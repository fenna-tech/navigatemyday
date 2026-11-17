// The delete-with-Undo flow (V-EV-19, V-EV-20, V-SYS-6, A11Y-EV-12,
// A11Y-SYS-4/5): `startEventDelete`, `undoEventDelete`, `commitEventDeleteNow`
// and the Undo toast of `eventUndoToastProvider`, driven through the app's
// `ToastHost` in fake time; plus `EventDeleteLifecycle` (pause, branch change,
// stale toast) for a delete started outside the Events list.
//
// The list page (custom actions, focus, pause and leave) is in
// events_page_test.dart; the state is in events_pending_delete_test.dart.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/features/events/event_delete_flow.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/event_restore_focus.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/widgets/event_delete_lifecycle.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_toast.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/home_fixtures.dart';
import '../../support/app_harness.dart';
import '../../ui/support/semantics_probe.dart';

final _l10n = lookupAppLocalizations(const Locale('en'));

final CalendarEvent _a = pendingDeleteFixtureEvent(
  id: 'pd-a',
  title: 'Dentist Appointment',
  hour: 10,
);
final CalendarEvent _b = pendingDeleteFixtureEvent(
  id: 'pd-b',
  title: 'Pharmacy Pickup',
  hour: 13,
);

Finder _button(String label) => find.byWidgetPredicate(
  (w) => w is AppButton && w.label == label,
  description: 'AppButton "$label"',
);

Duration _ms(int ms) => Duration(milliseconds: ms);

/// Labels of the custom accessibility actions in the semantics tree.
Set<String> _customActionLabels(WidgetTester tester) => {
  for (final node in semanticsNodesWhere(tester, (_, data) => true))
    for (final id in node.getSemanticsData().customSemanticsActionIds ?? [])
      CustomSemanticsAction.getAction(id)!.label ?? '',
};

/// One mounted flow: the harness, the scripted provider and what was spoken.
class _Flow {
  _Flow._(this.h, this.repo, this.log);

  final HomeHarness h;
  final ScriptedCalendarSyncRepository repo;
  final AnnouncementLog log;

  ProviderContainer get container => h.container;
  Events get events => h.events;
  ToastController get toasts => container.read(toastControllerProvider);

  List<String> get deletedIds => [for (final e in repo.deleteCalls) e.id];

  bool inState(String id) =>
      container.read(eventsProvider).any((e) => e.id == id);

  List<String> get spoken => [for (final e in log.entries) e.message];

  void start(CalendarEvent event) => startEventDelete(container, _l10n, event);

  void undo() => undoEventDelete(container, _l10n);

  /// Pumps the frame that shows the toast and its entry animation.
  Future<void> settleToast(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(AppMotion.medium);
  }
}

Future<_Flow> _mount(
  WidgetTester tester, {
  List<CalendarEvent>? events,
  bool persistent = false,
  bool screenReader = false,
  double textScale = 1.0,
  ScriptedCalendarSyncRepository? repository,
  Widget page = const SizedBox.shrink(),
}) async {
  A11yAnnouncer.reset();
  final all = events ?? [_a, _b];
  final repo =
      repository ??
      ScriptedCalendarSyncRepository(
        events: all.where((e) => e.groupName == null),
      );
  final h = HomeHarness(
    events: all,
    overrides: [calendarSyncRepositoryProvider.overrideWithValue(repo)],
  );
  if (screenReader) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  final log = AnnouncementLog(tester);
  await pumpEventsPage(
    tester,
    h.container,
    persistentToasts: persistent,
    textScale: textScale,
    page: page,
  );
  return _Flow._(h, repo, log);
}

void main() {
  group('V-EV-19 the Undo toast', () {
    testWidgets('startEventDelete hides the event and shows "Event deleted" '
        'with a 48 dp Undo; nothing is sent yet', (tester) async {
      final f = await _mount(tester);
      expect(f.inState('pd-a'), isTrue);

      f.start(_a);
      await f.settleToast(tester);

      expect(f.events.pendingDeleteId, 'pd-a');
      expect(f.inState('pd-a'), isFalse);
      expect(find.text(_l10n.eventDeletedToast), findsOneWidget);
      expect(_button(_l10n.eventUndoAction), findsOneWidget);
      final undo = tester.getSize(_button(_l10n.eventUndoAction));
      expect(undo.height, greaterThanOrEqualTo(48));
      expect(undo.width, greaterThanOrEqualTo(48));
      expect(f.deletedIds, isEmpty);
      expect(f.container.read(eventUndoToastProvider)?.eventId, 'pd-a');
      expect(
        _button(_l10n.eventsPermissionFix),
        findsNothing,
        reason: 'no Dismiss button unless persistent',
      );
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('the delete is announced once as "Event deleted. Undo is '
        'available." and nothing else is spoken', (tester) async {
      final f = await _mount(tester);

      f.start(_a);
      await f.settleToast(tester);
      await tester.pump(const Duration(seconds: 3));

      expect(f.log.entries.map((e) => e.toString()), [
        'polite: ${_l10n.eventDeletedAnnouncement}',
      ], reason: 'once, polite, with the Undo hint');
      expect(
        _l10n.eventDeletedAnnouncement,
        'Event deleted. Undo is available.',
      );
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('the toast lasts 5 s, then the delete is committed', (
      tester,
    ) async {
      final f = await _mount(tester);
      f.start(_a);
      await f.settleToast(tester);

      await tester.pump(_ms(4300));
      expect(f.events.pendingDeleteId, 'pd-a', reason: 'still in the window');
      expect(f.deletedIds, isEmpty);
      expect(find.text(_l10n.eventDeletedToast), findsOneWidget);

      await tester.pump(_ms(800));
      expect(f.deletedIds, ['pd-a'], reason: 'the toast ended');
      expect(f.events.pendingDeleteId, isNull);
      await tester.pump(AppMotion.fast);
      expect(find.text(_l10n.eventDeletedToast), findsNothing);
      expect(f.inState('pd-a'), isFalse);
      expect(f.container.read(eventUndoToastProvider), isNull);
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('at a 2.0 text scale the window is 10 s', (tester) async {
      final f = await _mount(tester, textScale: 2.0);
      f.start(_a);
      await f.settleToast(tester);

      await tester.pump(_ms(9400));
      expect(f.events.pendingDeleteId, 'pd-a');
      expect(f.deletedIds, isEmpty);

      await tester.pump(_ms(800));
      expect(f.deletedIds, ['pd-a']);
      await drainEventsTimers(tester, f.container);
    });
  });

  group('V-EV-20 Undo', () {
    testWidgets('tapping Undo restores the event, announces "<title> '
        'restored", asks for focus on its row and never commits', (
      tester,
    ) async {
      final f = await _mount(tester);
      f.start(_a);
      await f.settleToast(tester);

      await tester.tap(_button(_l10n.eventUndoAction));
      await tester.pump();

      expect(f.events.pendingDeleteId, isNull);
      expect(f.inState('pd-a'), isTrue);
      expect(f.container.read(eventsRestoredFocusProvider), 'pd-a');
      expect(f.container.read(eventUndoToastProvider), isNull);

      // The restore is spoken after the route's focus move (about 400 ms).
      await tester.pump(AppMotion.announceAfterPop + _ms(100));
      expect(f.spoken, [
        _l10n.eventDeletedAnnouncement,
        _l10n.eventRestoredAnnouncement('Dentist Appointment'),
      ]);
      expect(
        _l10n.eventRestoredAnnouncement('Dentist Appointment'),
        'Dentist Appointment restored',
      );

      await tester.pump(const Duration(seconds: 10));
      expect(f.deletedIds, isEmpty, reason: 'Undo is not a commit');
      expect(find.text(_l10n.eventDeletedToast), findsNothing);
      expect(f.inState('pd-a'), isTrue);
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('the list\'s "Undo delete" action (undoEventDelete) does the '
        'same and dismisses the toast', (tester) async {
      final f = await _mount(tester);
      f.start(_a);
      await f.settleToast(tester);

      f.undo();
      await tester.pump();
      await tester.pump(AppMotion.fast);

      expect(f.inState('pd-a'), isTrue);
      expect(f.container.read(eventsRestoredFocusProvider), 'pd-a');
      expect(find.text(_l10n.eventDeletedToast), findsNothing);
      await tester.pump(const Duration(seconds: 10));
      expect(f.deletedIds, isEmpty);
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('Undo with nothing pending does nothing and says nothing', (
      tester,
    ) async {
      final f = await _mount(tester);
      f.undo();
      await tester.pump(const Duration(seconds: 1));
      expect(f.container.read(eventsRestoredFocusProvider), isNull);
      expect(f.spoken, isEmpty);
      await drainEventsTimers(tester, f.container);
    });
  });

  group('V-EV-20 commit triggers', () {
    testWidgets('commitEventDeleteNow commits at once and dismisses the toast; '
        'its close does not commit again', (tester) async {
      final f = await _mount(tester);
      f.start(_a);
      await f.settleToast(tester);

      await commitEventDeleteNow(f.container, _l10n);
      await tester.pump();
      await tester.pump(AppMotion.fast);

      expect(f.deletedIds, ['pd-a']);
      expect(f.events.pendingDeleteId, isNull);
      expect(find.text(_l10n.eventDeletedToast), findsNothing);
      expect(f.container.read(eventUndoToastProvider), isNull);
      await tester.pump(const Duration(seconds: 10));
      expect(f.deletedIds, ['pd-a'], reason: 'exactly one delete');
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('commitEventDeleteNow with nothing pending does nothing', (
      tester,
    ) async {
      final f = await _mount(tester);
      await commitEventDeleteNow(f.container, _l10n);
      expect(f.deletedIds, isEmpty);
      expect(find.byType(AppToast), findsNothing);
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('clearing the toast queue (the branch is left) commits', (
      tester,
    ) async {
      final f = await _mount(tester);
      f.start(_a);
      await f.settleToast(tester);

      f.toasts.clear();
      await tester.pump();

      expect(f.deletedIds, ['pd-a']);
      expect(f.events.pendingDeleteId, isNull);
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('the countdown pauses while the app is inactive and resumes '
        'with the remaining time', (tester) async {
      final f = await _mount(tester);
      f.start(_a);
      await f.settleToast(tester);
      await tester.pump(const Duration(seconds: 2));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump(const Duration(seconds: 30));
      expect(f.events.pendingDeleteId, 'pd-a', reason: 'paused');
      expect(f.deletedIds, isEmpty);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(_ms(2400));
      expect(f.deletedIds, isEmpty, reason: 'about 3 s were left');
      await tester.pump(_ms(900));
      expect(f.deletedIds, ['pd-a']);
      await drainEventsTimers(tester, f.container);
    });
    testWidgets('once the commit is in flight the list drops its "Undo '
        'delete" action and the row stays hidden', (tester) async {
      final handle = tester.ensureSemantics();
      final f = await _mount(tester, page: const EventsPage());
      f.start(_a);
      await f.settleToast(tester);
      expect(
        _customActionLabels(tester),
        contains(_l10n.eventsUndoDeleteAction),
      );

      f.repo.deleteGate = Completer<void>();
      final commit = f.events.commitPendingDelete();
      await tester.pump();

      expect(f.deletedIds, ['pd-a'], reason: 'the provider has not answered');
      expect(
        _customActionLabels(tester),
        isNot(contains(_l10n.eventsUndoDeleteAction)),
      );
      expect(
        find.byKey(const ValueKey<String>('event-row-pd-a')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('event-row-pd-b')),
        findsOneWidget,
      );

      f.repo.deleteGate!.complete();
      expect((await commit).isOk, isTrue);
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('event-row-pd-a')),
        findsNothing,
      );
      handle.dispose();
      await drainEventsTimers(tester, f.container);
    });
  });

  group('V-EV-20 a second delete', () {
    testWidgets('commits the first and dismisses its toast; the first '
        'toast\'s close never commits the second', (tester) async {
      final f = await _mount(tester);
      f.start(_a);
      await f.settleToast(tester);
      await tester.pump(const Duration(seconds: 1));

      f.start(_b);
      expect(f.deletedIds, ['pd-a'], reason: 'the first is committed now');
      expect(f.events.pendingDeleteId, 'pd-b', reason: 'at most one pending');
      await tester.pump();
      await tester.pump(AppMotion.fast + _ms(50));
      await tester.pump(AppMotion.medium);

      expect(f.deletedIds, [
        'pd-a',
      ], reason: 'dismissing toast A is no commit of B');
      expect(find.text(_l10n.eventDeletedToast), findsOneWidget);
      expect(f.container.read(eventUndoToastProvider)?.eventId, 'pd-b');
      expect(f.inState('pd-b'), isFalse);

      await tester.pump(const Duration(seconds: 3));
      expect(f.events.pendingDeleteId, 'pd-b', reason: 'B has its own 5 s');
      await tester.pump(const Duration(seconds: 3));
      expect(f.deletedIds, ['pd-a', 'pd-b']);
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('Undo on the second toast restores only the second event', (
      tester,
    ) async {
      final f = await _mount(tester);
      f.start(_a);
      await f.settleToast(tester);
      f.start(_b);
      await tester.pump();
      await tester.pump(AppMotion.fast + _ms(50));
      await tester.pump(AppMotion.medium);

      await tester.tap(_button(_l10n.eventUndoAction));
      await tester.pump();

      expect(f.inState('pd-b'), isTrue);
      expect(f.deletedIds, ['pd-a']);
      expect(f.container.read(eventsRestoredFocusProvider), 'pd-b');
      await tester.pump(const Duration(seconds: 10));
      expect(f.deletedIds, ['pd-a'], reason: 'B is never deleted');
      await drainEventsTimers(tester, f.container);
    });
  });

  group('V-EV-20 a source switch drops the pending delete', () {
    /// Switches to Apple and back to Google: the pending delete is dropped
    /// (as an Undo) and both events are listed again.
    Future<void> switchAndBack(WidgetTester tester, _Flow f) async {
      f.h.settings.setActiveSource(CalendarSource.apple);
      await tester.pump();
      f.h.settings.setActiveSource(CalendarSource.google);
      await tester.pump();
      await tester.pump();
    }

    testWidgets('Undo on the stale toast of A never restores a later delete '
        'of B', (tester) async {
      // No EventDeleteLifecycle: the stale toast of A stays up, B's queues
      // behind it.
      final f = await _mount(tester);
      f.start(_a);
      await f.settleToast(tester);

      await switchAndBack(tester, f);
      expect(f.events.pendingDeleteId, isNull);
      expect(f.inState('pd-a'), isTrue);

      f.start(_b);
      await tester.pump();
      expect(f.events.pendingDeleteId, 'pd-b');
      expect(find.text(_l10n.eventDeletedToast), findsOneWidget);

      await tester.tap(_button(_l10n.eventUndoAction));
      await tester.pump();

      expect(f.events.pendingDeleteId, 'pd-b', reason: 'A\'s Undo is not B\'s');
      expect(f.inState('pd-b'), isFalse);
      expect(f.container.read(eventsRestoredFocusProvider), isNull);
      expect(f.deletedIds, isEmpty);
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('the delete lifecycle dismisses A\'s Undo toast on the switch '
        'and nothing is committed', (tester) async {
      final f = await _mount(
        tester,
        page: const EventDeleteLifecycle(branchIndex: 2, child: EventsPage()),
      );
      f.start(_a);
      await f.settleToast(tester);
      final toastA = f.container.read(eventUndoToastProvider)!.toast;

      await switchAndBack(tester, f);
      await tester.pump(AppMotion.fast + _ms(50));

      expect(f.container.read(eventUndoToastProvider), isNull);
      expect(f.toasts.current, isNot(same(toastA)));
      expect(find.text(_l10n.eventDeletedToast), findsNothing);
      expect(f.inState('pd-a'), isTrue);

      f.start(_b);
      await f.settleToast(tester);
      expect(f.container.read(eventUndoToastProvider)?.eventId, 'pd-b');
      expect(find.text(_l10n.eventDeletedToast), findsOneWidget);

      await tester.pump(const Duration(seconds: 10));
      expect(f.deletedIds, ['pd-b'], reason: 'A is never deleted');
      await drainEventsTimers(tester, f.container);
    });
  });

  group('V-EV-20 the shell commits a delete started outside Events', () {
    /// The whole app on Home with the detail sheet of [_a] opened over it by
    /// its reminder link (the Events branch is never built), then the delete
    /// confirmed in the sheet.
    Future<_Flow> deleteFromHomeSheet(WidgetTester tester) async {
      A11yAnnouncer.reset();
      final repo = ScriptedCalendarSyncRepository(events: [_a, _b]);
      final h = HomeHarness(
        events: [_a, _b],
        overrides: [calendarSyncRepositoryProvider.overrideWithValue(repo)],
      );
      final log = AnnouncementLog(tester);
      await pumpAppAt(tester, h.container);
      await goTo(tester, h.container, AppRoutes.homeEventReminder('pd-a'));
      await tester.pumpAndSettle();
      expect(currentLocation(h.container), AppRoutes.home);
      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(find.byType(EventsPage, skipOffstage: false), findsNothing);

      await tester.ensureVisible(_button(_l10n.eventDetailDelete));
      await tester.pumpAndSettle();
      await tester.tap(_button(_l10n.eventDetailDelete));
      await tester.pumpAndSettle();
      await tester.tap(_button(_l10n.eventsDeleteConfirmAction));
      await tester.pumpAndSettle();

      final f = _Flow._(h, repo, log);
      expect(find.byType(EventDetailSheet), findsNothing);
      expect(f.events.pendingDeleteId, 'pd-a');
      expect(f.container.read(eventUndoToastProvider)?.eventId, 'pd-a');
      expect(f.deletedIds, isEmpty, reason: 'closing the sheet is no commit');
      return f;
    }

    /// paused -> resumed through the states the OS reports.
    void resumeApp(WidgetTester tester) {
      for (final state in const [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
    }

    testWidgets('the app being paused commits it and dismisses its toast', (
      tester,
    ) async {
      final f = await deleteFromHomeSheet(tester);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();

      expect(f.deletedIds, ['pd-a']);
      expect(f.events.pendingDeleteId, isNull);
      expect(f.container.read(eventUndoToastProvider), isNull);
      resumeApp(tester);
      await tester.pumpAndSettle();
      expect(find.text(_l10n.eventDeletedToast), findsNothing);
      expect(f.inState('pd-a'), isFalse);
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('switching tab commits it', (tester) async {
      final f = await deleteFromHomeSheet(tester);

      await tapPill(tester, 'Places');

      expect(f.deletedIds, ['pd-a']);
      expect(f.events.pendingDeleteId, isNull);
      expect(find.text(_l10n.eventDeletedToast), findsNothing);
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('a source switch drops it and dismisses its Undo toast; '
        'nothing is committed', (tester) async {
      final f = await deleteFromHomeSheet(tester);
      final toast = f.container.read(eventUndoToastProvider)!.toast;

      f.h.settings.setActiveSource(CalendarSource.apple);
      await tester.pump();
      f.h.settings.setActiveSource(CalendarSource.google);
      await tester.pump();
      await tester.pump();
      await tester.pump(AppMotion.fast + _ms(50));

      expect(f.events.pendingDeleteId, isNull);
      expect(f.container.read(eventUndoToastProvider), isNull);
      expect(f.toasts.current, isNot(same(toast)));
      expect(find.text(_l10n.eventDeletedToast), findsNothing);
      expect(f.inState('pd-a'), isTrue);
      await tester.pump(const Duration(seconds: 10));
      expect(f.deletedIds, isEmpty);
      await drainEventsTimers(tester, f.container);
    });
  });

  group('V-EV-20 a failed commit', () {
    testWidgets('after the toast ended: the event returns and the error toast '
        '"Couldn\'t delete the event" shows, announced assertively', (
      tester,
    ) async {
      final f = await _mount(tester);
      f.repo.writeFailure = const AppFailure.server();
      f.start(_a);
      await f.settleToast(tester);

      await tester.pump(const Duration(seconds: 5));
      await tester.pump(AppMotion.fast + _ms(50));
      await tester.pump(AppMotion.medium);

      expect(f.deletedIds, ['pd-a']);
      expect(f.inState('pd-a'), isTrue, reason: 'restored');
      expect(f.events.pendingDeleteId, isNull);
      expect(find.text(_l10n.eventDeleteFailed), findsOneWidget);
      expect(find.text(_l10n.eventDeletedToast), findsNothing);
      expect(
        f.log.entries.last.toString(),
        'assertive: Error: ${_l10n.eventDeleteFailed}',
      );
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('a commit by commitEventDeleteNow that fails shows the error '
        'toast', (tester) async {
      final f = await _mount(tester);
      f.repo.writeFailure = const AppFailure.offline();
      f.start(_a);
      await f.settleToast(tester);

      await commitEventDeleteNow(f.container, _l10n);
      await tester.pump();
      await tester.pump(AppMotion.fast + _ms(50));
      await tester.pump(AppMotion.medium);

      expect(f.inState('pd-a'), isTrue);
      expect(find.text(_l10n.eventDeleteFailed), findsOneWidget);
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('the commit of the first event, started by a second delete, '
        'that fails shows the error toast and keeps the second pending', (
      tester,
    ) async {
      final f = await _mount(tester);
      f.repo.writeFailure = const AppFailure.server();
      f.start(_a);
      await f.settleToast(tester);

      f.start(_b);
      await tester.pump();
      await tester.pump(AppMotion.fast + _ms(50));
      await tester.pump(AppMotion.medium);

      expect(f.inState('pd-a'), isTrue, reason: 'restored after the failure');
      expect(f.events.pendingDeleteId, 'pd-b');
      expect(
        find.text(_l10n.eventDeleteFailed),
        findsNothing,
        reason: 'B first',
      );
      // Clearing the queue commits B; let that commit succeed.
      f.repo.writeFailure = null;
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('an event that cannot be deleted (read-only or unknown) shows '
        'the error toast and nothing is pending', (tester) async {
      final locked = fixtureEvent(
        id: 'pd-ro',
        title: 'Holiday',
        startsAt: fixtureDay(0, 12),
        endsAt: fixtureDay(0, 13),
        isWritable: false,
      );
      final f = await _mount(tester, events: [_a, locked]);

      f.start(locked);
      await f.settleToast(tester);

      expect(f.events.pendingDeleteId, isNull);
      expect(find.text(_l10n.eventDeleteFailed), findsOneWidget);
      expect(find.text(_l10n.eventDeletedToast), findsNothing);
      expect(f.container.read(eventUndoToastProvider), isNull);
      expect(f.inState('pd-ro'), isTrue);
      await drainEventsTimers(tester, f.container);
    });
  });

  group('A11Y-SYS-4/5 persistent toasts', () {
    for (final mode in const ['Always show navigation', 'screen reader']) {
      testWidgets('with $mode there is no timer: the Undo toast is still '
          'pending after 60 s, with a 48 dp Dismiss', (tester) async {
        final f = await _mount(
          tester,
          persistent: mode == 'Always show navigation',
          screenReader: mode == 'screen reader',
        );
        f.start(_a);
        await f.settleToast(tester);

        await tester.pump(const Duration(seconds: 60));

        expect(f.events.pendingDeleteId, 'pd-a');
        expect(f.deletedIds, isEmpty);
        expect(f.toasts.visible, isTrue);
        expect(find.text(_l10n.eventDeletedToast), findsOneWidget);
        final dismiss = _button(_l10n.uiDismiss);
        expect(dismiss, findsOneWidget);
        expect(tester.getSize(dismiss).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(dismiss).width, greaterThanOrEqualTo(48));
        expect(f.log.entries, hasLength(1), reason: 'announced once');
        await drainEventsTimers(tester, f.container);
      });
    }

    testWidgets('Dismiss commits the delete', (tester) async {
      final f = await _mount(tester, persistent: true);
      f.start(_a);
      await f.settleToast(tester);
      await tester.pump(const Duration(seconds: 60));

      await tester.tap(_button(_l10n.uiDismiss));
      await tester.pump();
      await tester.pump(AppMotion.fast);

      expect(f.deletedIds, ['pd-a']);
      expect(f.events.pendingDeleteId, isNull);
      expect(find.text(_l10n.eventDeletedToast), findsNothing);
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('Undo still works and restores the event', (tester) async {
      final f = await _mount(tester, persistent: true);
      f.start(_a);
      await f.settleToast(tester);
      await tester.pump(const Duration(seconds: 60));

      await tester.tap(_button(_l10n.eventUndoAction));
      await tester.pump();

      expect(f.inState('pd-a'), isTrue);
      expect(f.deletedIds, isEmpty);
      await tester.pump(const Duration(seconds: 10));
      expect(f.deletedIds, isEmpty);
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('a later toast waits behind the Undo toast and never '
        'replaces it (that would commit the delete without the user)', (
      tester,
    ) async {
      final f = await _mount(tester, persistent: true);
      f.start(_a);
      await f.settleToast(tester);

      f.toasts.show(kind: AppStatusKind.info, text: 'Place saved');
      await tester.pump(const Duration(seconds: 60));

      expect(find.text('Place saved'), findsNothing, reason: 'queued');
      expect(find.text(_l10n.eventDeletedToast), findsOneWidget);
      expect(f.events.pendingDeleteId, 'pd-a');
      expect(f.deletedIds, isEmpty);

      // After the user acts the queued toast shows.
      await tester.tap(_button(_l10n.eventUndoAction));
      await tester.pump();
      await tester.pump(AppMotion.fast + _ms(50));
      expect(find.text('Place saved'), findsOneWidget);
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('a second delete still commits the first while toasts are '
        'persistent, and the second toast stays', (tester) async {
      final f = await _mount(tester, persistent: true);
      f.start(_a);
      await f.settleToast(tester);

      f.start(_b);
      await tester.pump();
      await tester.pump(AppMotion.fast + _ms(50));
      await tester.pump(AppMotion.medium);
      await tester.pump(const Duration(seconds: 60));

      expect(f.deletedIds, ['pd-a']);
      expect(f.events.pendingDeleteId, 'pd-b');
      expect(find.text(_l10n.eventDeletedToast), findsOneWidget);
      await drainEventsTimers(tester, f.container);
    });

    testWidgets('without the flag a later toast does not wait: it follows '
        'after the Undo toast\'s full time', (tester) async {
      final f = await _mount(tester);
      f.start(_a);
      await f.settleToast(tester);
      f.toasts.show(kind: AppStatusKind.info, text: 'Place saved');

      await tester.pump(_ms(4000));
      expect(find.text('Place saved'), findsNothing);
      expect(f.deletedIds, isEmpty, reason: 'not replaced early');
      await tester.pump(_ms(1500));
      expect(f.deletedIds, ['pd-a']);
      await tester.pump(AppMotion.fast + _ms(50));
      expect(find.text('Place saved'), findsOneWidget);
      await drainEventsTimers(tester, f.container);
    });
  });
}
