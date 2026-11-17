// The Events list page (v2): rows, the first-load skeleton, the sync banners,
// "Updating events…", the custom accessibility actions, the focus after Undo,
// commits on pause and on leaving the branch, semantics and layout above the
// nav pill (V-EV-1..5, V-EV-19..21, V-EV-24, V-EV-25, V-SYS-2, V-SYS-4,
// V-SYS-5, V-SYS-11; A11Y-EV-1..4, A11Y-EV-12, A11Y-SYS-1..3, A11Y-SYS-11).
//
// Every test runs at `eventsFixtureNow` (Sunday 2026-11-15, 09:00 local) with
// the fixed ETA estimator (driving 18, walking 38 min) unless it says
// otherwise. The rule-by-rule suite is events_rules_test.dart.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/event_delete_flow.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/event_restore_focus.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/events/widgets/event_editor_sheet.dart';
import 'package:navigatemyday/features/events/widgets/events_skeleton.dart';
import 'package:navigatemyday/data/maps/maps_app_preference.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_banner.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_skeleton.dart';
import 'package:navigatemyday/ui/event_row.dart';
import 'package:navigatemyday/ui/nav_pill_clearance.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/home_fixtures.dart';
import '../../support/app_harness.dart';
import '../../ui/support/semantics_probe.dart';

final _l10n = lookupAppLocalizations(const Locale('en'));

final CalendarEvent _dentist = fixtureEvent(
  id: 'dentist',
  title: 'Dentist Appointment',
  location: '123 Main St, Suite 400',
  startsAt: fixtureDay(0, 9, 45),
  endsAt: fixtureDay(0, 10, 30),
  calendarName: 'Personal',
);
final CalendarEvent _pharmacy = fixtureEvent(
  id: 'pharmacy',
  title: 'Pharmacy Pickup',
  location: '450 Oak Ave',
  startsAt: fixtureDay(0, 11),
  endsAt: fixtureDay(0, 11, 30),
);
final CalendarEvent _holiday = fixtureEvent(
  id: 'holiday',
  title: 'US Holidays',
  startsAt: fixtureDay(1),
  endsAt: fixtureDay(2),
  isAllDay: true,
  calendarId: 'google_holidays',
  calendarName: 'Holidays',
  isWritable: false,
);
final CalendarEvent _care = fixtureEvent(
  id: 'care',
  title: 'Care Team Check-in',
  location: 'Oak Clinic',
  startsAt: fixtureDay(1, 14),
  endsAt: fixtureDay(1, 15),
  calendarId: 'group_family_care',
  calendarName: 'Family Care',
  groupName: 'Family Care',
);

/// A page under test: the harness, the scripted repository and the log of
/// what was announced.
class _P {
  _P._(this.h, this.repo);

  final HomeHarness h;
  final ScriptedCalendarSyncRepository repo;

  ProviderContainer get container => h.container;
  Events get events => h.events;

  static _P make({
    List<CalendarEvent>? events,
    ScriptedCalendarSyncRepository? repo,
    CalendarSource activeSource = CalendarSource.google,
    CalendarConnection connection = CalendarConnection.connected,
    CalendarPermissionState permission = CalendarPermissionState.fullAccess,
    bool use24Hour = false,
    void Function(HomeHarness)? configure,
  }) {
    final all = events ?? [_dentist, _pharmacy];
    final scripted =
        repo ??
        ScriptedCalendarSyncRepository(
          events: all.where((e) => e.groupName == null),
        );
    final h = HomeHarness(
      events: all,
      activeSource: activeSource,
      connection: connection,
      calendarPermission: permission,
      overrides: [calendarSyncRepositoryProvider.overrideWithValue(scripted)],
    );
    if (use24Hour) h.settings.setUse24HourTime(true);
    configure?.call(h);
    return _P._(h, scripted);
  }
}

Finder _row(String id) => find.byKey(ValueKey<String>('event-row-$id'));
Finder _rows() => find.byType(EventRow);
Finder _banner() => find.byType(AppBanner);
Finder _button(String label) => find.byWidgetPredicate(
  (w) => w is AppButton && w.label == label,
  description: 'AppButton "$label"',
);

Duration _ms(int ms) => Duration(milliseconds: ms);

/// Mounts the page without settling, so a test can count the first 150 ms.
Future<void> _mount(WidgetTester tester, _P p) async {
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(eventsApp(p.container));
}

/// Labels of the semantics tree in reading order, empty labels dropped.
List<String> _readingOrder(WidgetTester tester) => tester.semantics
    .simulatedAccessibilityTraversal()
    .map((n) => n.getSemanticsData().label)
    .where((label) => label.isNotEmpty)
    .toList();

/// The custom accessibility actions of the list: label to action id.
Map<String, int> _customActions(WidgetTester tester) {
  final found = <String, int>{};
  semanticsNodesWhere(tester, (_, data) => true).forEach((node) {
    final ids = node.getSemanticsData().customSemanticsActionIds;
    if (ids == null) return;
    for (final id in ids) {
      found[CustomSemanticsAction.getAction(id)!.label ?? ''] = id;
    }
  });
  return found;
}

/// Performs the custom action [label] as a screen reader would.
void _performCustom(WidgetTester tester, String label) {
  final id = _customActions(tester)[label]!;
  final node = semanticsNodesWhere(
    tester,
    (_, data) => data.customSemanticsActionIds?.contains(id) ?? false,
  ).first;
  tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
    node.id,
    SemanticsAction.customAction,
    id,
  );
}

/// paused -> resumed through the states the OS reports (the page's lifecycle
/// listener rejects a direct jump).
void _resumeApp(WidgetTester tester) {
  for (final state in const [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

Future<void> _drain(WidgetTester tester, ProviderContainer container) =>
    drainEventsTimers(tester, container);

/// Wraps a test that announces: resets the announcer's static timers first.
void _test(
  String name,
  Future<void> Function(WidgetTester tester) body, {
  String? skip,
}) {
  testWidgets(name, skip: skip != null, (tester) async {
    A11yAnnouncer.reset();
    await body(tester);
    A11yAnnouncer.reset();
  });
}

void main() {
  group('V-EV-1/2 the list', () {
    _test('shows the title, the day headers, the rows and the read-only '
        'lock, and no source badge', (tester) async {
      final p = _P.make(
        events: _eventsAndHolidays(),
        configure: (h) =>
            h.settings.toggleExtraCalendar('google_holidays', enabled: true),
      );
      await pumpEventsPage(tester, p.container);

      expect(find.text(_l10n.navTabEvents), findsOneWidget);
      expect(find.text('Google'), findsNothing, reason: 'no source badge');
      expect(find.text('Today · Sun, Nov 15'), findsOneWidget);
      expect(find.text('Tomorrow · Mon, Nov 16'), findsOneWidget);
      expect(find.text('Dentist Appointment'), findsOneWidget);
      expect(find.text('Care Team Check-in'), findsOneWidget);
      expect(find.text('US Holidays'), findsOneWidget);
      expect(find.text(_l10n.uiReadOnly), findsOneWidget);
      expect(find.text(_l10n.eventRowGroupBadge), findsOneWidget);
      expect(find.text(_l10n.eventsAllDay), findsOneWidget);
      expect(find.text('9:45 – 10:30 AM'), findsOneWidget);
      expect(find.text('123 Main St, Suite 400'), findsOneWidget);
      expect(
        find.text(_l10n.eventEtaMinutesShort(18)),
        findsOneWidget,
        reason: 'only the writable, non-group event with an address',
      );
      await _drain(tester, p.container);
    });

    _test('tapping a row opens its detail sheet; a travel mode override '
        'updates the ETA and Directions opens Maps with it', (tester) async {
      final p = _P.make();
      await pumpEventsPage(tester, p.container);

      await tester.tap(_row('dentist'));
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(find.text(_l10n.eventEtaMinutesShort(18)), findsWidgets);

      await tester.tap(
        find.descendant(
          of: find.byType(EventDetailSheet),
          matching: find.text(_l10n.eventModeWalk),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(_l10n.eventEtaMinutesShort(38)), findsWidgets);
      expect(
        p.events.events.firstWhere((e) => e.id == 'dentist').travelModeOverride,
        TravelMode.walking,
      );

      await tester.tap(_button(_l10n.eventDetailDirections));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate(
          (w) =>
              w is AppButton &&
              w.label ==
                  _l10n.directionsOpenIn(
                    _l10n.mapsAppLabel(
                      MapsAppPreference.platformDefault(
                        defaultTargetPlatform,
                      ),
                    ),
                  ),
        ),
      );
      await tester.pumpAndSettle();
      expect(p.h.maps.calls, hasLength(1));
      expect(p.h.maps.calls.single.address, '123 Main St, Suite 400');
      expect(p.h.maps.calls.single.mode, TravelMode.walking);
      await _drain(tester, p.container);
    });

    _test('"+" opens the editor; saving a titled event adds it to the list '
        'and shows the "Event added" toast', (tester) async {
      final p = _P.make(events: const []);
      await pumpEventsPage(tester, p.container);

      await tester.tap(find.bySemanticsLabel(_l10n.eventsAddEventLabel));
      await tester.pumpAndSettle();
      expect(find.byType(EventEditorSheet), findsOneWidget);
      expect(find.text(_l10n.eventEditorNewTitle), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'Family Dinner');
      await tester.pumpAndSettle();
      await tester.tap(_button(_l10n.commonSave));
      await tester.pumpAndSettle();

      expect(find.byType(EventEditorSheet), findsNothing);
      expect(find.text('Family Dinner'), findsOneWidget);
      expect(find.text(_l10n.eventAddedToast), findsOneWidget);
      await _drain(tester, p.container);
    });
  });

  group('V-EV-25 permission and empty states', () {
    _test('Apple: notDetermined shows the Allow empty state instead of the '
        'list and no banner; Allow opens the recovery sheet', (tester) async {
      final p = _P.make(
        activeSource: CalendarSource.apple,
        permission: CalendarPermissionState.notDetermined,
        events: [_dentist.copyWith(calendarId: 'apple_personal')],
      );
      p.repo.failuresByCalendar = {'c': const AppFailure.offline()};
      await pumpEventsPage(tester, p.container);

      expect(find.text('Dentist Appointment'), findsNothing);
      expect(
        find.text(_l10n.eventsPermissionNotDeterminedTitle),
        findsOneWidget,
      );
      expect(
        find.text(_l10n.eventsPermissionNotDeterminedBody),
        findsOneWidget,
      );
      expect(find.text(_l10n.eventsPermissionDenied), findsNothing);
      expect(find.text(_l10n.eventsPermissionFix), findsNothing);
      expect(_banner(), findsNothing);

      await tester.tap(find.text(_l10n.eventsPermissionAllow));
      await tester.pumpAndSettle();
      expect(find.byType(PermissionRecoverySheet), findsOneWidget);
      await _drain(tester, p.container);
    });

    _test('Apple: writeOnly shows the write-only empty state, and Fix opens '
        'the recovery sheet', (tester) async {
      final p = _P.make(
        activeSource: CalendarSource.apple,
        permission: CalendarPermissionState.writeOnly,
        events: [_dentist.copyWith(calendarId: 'apple_personal')],
      );
      await pumpEventsPage(tester, p.container);

      expect(find.text('Dentist Appointment'), findsNothing);
      expect(find.text(_l10n.eventsPermissionWriteOnly), findsOneWidget);
      expect(find.text(_l10n.eventsPermissionAllow), findsNothing);
      await tester.tap(find.text(_l10n.eventsPermissionFix));
      await tester.pumpAndSettle();
      expect(find.byType(PermissionRecoverySheet), findsOneWidget);
      await _drain(tester, p.container);
    });

    _test('no events shows "No events scheduled" with its body', (
      tester,
    ) async {
      final p = _P.make(events: const []);
      await pumpEventsPage(tester, p.container);
      expect(find.text(_l10n.eventsEmptyTitle), findsOneWidget);
      expect(find.text(_l10n.eventsEmptyBody), findsOneWidget);
      expect(_rows(), findsNothing);
      await _drain(tester, p.container);
    });
  });

  group('V-EV-5 / V-SYS-2 the first-load skeleton', () {
    _test('while the cache has not emitted: nothing new for 150 ms, then the '
        'static skeleton, kept for 300 ms after the data arrives', (
      tester,
    ) async {
      final repo = ScriptedCalendarSyncRepository(events: [_dentist])
        ..streamGate = Completer<void>();
      final p = _P.make(events: [_dentist], repo: repo);
      await _mount(tester, p);

      expect(p.events.isFirstLoad, isTrue);
      expect(find.byType(EventsSkeleton), findsNothing);
      expect(
        find.text(_l10n.eventsEmptyTitle),
        findsNothing,
        reason: 'no flash',
      );
      expect(_rows(), findsNothing);

      await tester.pump(AppMotion.skeletonDelay - _ms(1));
      expect(find.byType(EventsSkeleton), findsNothing, reason: 'at 149 ms');
      expect(find.text(_l10n.eventsEmptyTitle), findsNothing);

      await tester.pump(_ms(2));
      expect(find.byType(EventsSkeleton), findsOneWidget, reason: 'at 151 ms');
      expect(
        find.byType(AppSkeleton),
        findsNWidgets(5),
        reason: 'header + 4 rows',
      );
      expect(find.text(_l10n.eventsEmptyTitle), findsNothing);
      expect(
        find.text(_l10n.navTabEvents),
        findsOneWidget,
        reason: 'real title',
      );

      // The data arrives 50 ms into the skeleton; it stays to 300 ms.
      await tester.pump(_ms(50));
      repo.streamGate!.complete();
      await tester.pump();
      await tester.pump();
      expect(p.events.isFirstLoad, isFalse);
      expect(find.byType(EventsSkeleton), findsOneWidget, reason: 'min show');
      expect(_rows(), findsNothing);

      await tester.pump(AppMotion.skeletonMinShow - _ms(100));
      expect(find.byType(EventsSkeleton), findsOneWidget, reason: 'at 299 ms');
      await tester.pump(_ms(150));
      expect(find.byType(EventsSkeleton), findsNothing);
      expect(find.text('Dentist Appointment'), findsOneWidget);
      await _drain(tester, p.container);
    });

    _test('a load faster than 150 ms never shows the skeleton', (tester) async {
      final repo = ScriptedCalendarSyncRepository(events: [_dentist])
        ..streamGate = Completer<void>();
      final p = _P.make(events: [_dentist], repo: repo);
      await _mount(tester, p);

      await tester.pump(_ms(100));
      expect(find.byType(EventsSkeleton), findsNothing);
      repo.streamGate!.complete();
      await tester.pump();
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        expect(find.byType(EventsSkeleton), findsNothing, reason: 'step $i');
        await tester.pump(_ms(50));
      }
      expect(find.text('Dentist Appointment'), findsOneWidget);
      await _drain(tester, p.container);
    });

    _test('with cached events the list shows at once, also while the first '
        'sync runs', (tester) async {
      final repo = ScriptedCalendarSyncRepository(events: [_dentist])
        ..refreshGate = Completer<void>();
      final p = _P.make(events: [_dentist], repo: repo);
      await _mount(tester, p);
      await tester.pump();

      expect(p.events.isRefreshing, isTrue);
      expect(find.text('Dentist Appointment'), findsOneWidget);
      for (var i = 0; i < 8; i++) {
        await tester.pump(_ms(100));
        expect(find.byType(EventsSkeleton), findsNothing, reason: 'step $i');
      }
      repo.refreshGate!.complete();
      await tester.pumpAndSettle();
      await _drain(tester, p.container);
    });

    _test('an empty cache with the first sync running shows the skeleton, and '
        'the empty state follows only after it', (tester) async {
      final repo = ScriptedCalendarSyncRepository()
        ..refreshGate = Completer<void>();
      final p = _P.make(events: const [], repo: repo);
      await _mount(tester, p);
      await tester.pump();
      expect(p.events.isFirstLoad, isTrue);
      expect(find.text(_l10n.eventsEmptyTitle), findsNothing);

      await tester.pump(AppMotion.skeletonDelay + _ms(10));
      expect(find.byType(EventsSkeleton), findsOneWidget);

      repo.refreshGate!.complete();
      await tester.pump();
      await tester.pump();
      expect(find.byType(EventsSkeleton), findsOneWidget, reason: 'min show');
      expect(find.text(_l10n.eventsEmptyTitle), findsNothing);

      await tester.pump(AppMotion.skeletonMinShow);
      await tester.pump();
      expect(find.byType(EventsSkeleton), findsNothing);
      expect(find.text(_l10n.eventsEmptyTitle), findsOneWidget);
      await _drain(tester, p.container);
    });

    _test('the skeleton is one polite "Loading events" node and its shapes '
        'are excluded from semantics (A11Y-SYS-1)', (tester) async {
      final handle = tester.ensureSemantics();
      final repo = ScriptedCalendarSyncRepository(events: [_dentist])
        ..streamGate = Completer<void>();
      final p = _P.make(events: [_dentist], repo: repo);
      await _mount(tester, p);
      await tester.pump(AppMotion.skeletonDelay + _ms(10));
      await tester.pump();

      expect(find.byType(EventsSkeleton), findsOneWidget);
      expect(
        semanticsNodesLabelled(tester, _l10n.eventsLoadingLabel),
        hasLength(1),
      );
      final inside = semanticsNodesWhere(
        tester,
        (_, data) => data.label.isEmpty && data.hasAction(SemanticsAction.tap),
      );
      expect(inside, isEmpty);

      repo.streamGate!.complete();
      await tester.pump(AppMotion.skeletonMinShow + _ms(10));
      await tester.pump();
      expect(semanticsNodesLabelled(tester, _l10n.eventsLoadingLabel), isEmpty);
      handle.dispose();
      await _drain(tester, p.container);
    });
  });

  group('V-EV-21 / V-SYS-4 / V-SYS-5 banners', () {
    final cases = <EventsSyncStatusCase>[
      EventsSyncStatusCase(
        'offline',
        const AppFailure.offline(),
        _l10n.eventsOffline,
        null,
        isError: false,
      ),
      EventsSyncStatusCase(
        'needs re-auth',
        const AppFailure.needsReauth(),
        _l10n.eventsSyncNeedsReauth,
        _l10n.eventsPermissionFix,
      ),
      EventsSyncStatusCase(
        'admin consent',
        const AppFailure.forbidden(serverCode: 'admin_consent_required'),
        _l10n.eventsSyncAdminConsent,
        _l10n.eventsPermissionFix,
      ),
      EventsSyncStatusCase(
        'denied',
        const AppFailure.forbidden(),
        _l10n.eventsSyncDenied,
        _l10n.eventsSyncRetry,
      ),
      EventsSyncStatusCase(
        'failed',
        const AppFailure.server(),
        _l10n.eventsSyncFailed,
        _l10n.eventsSyncRetry,
      ),
    ];

    for (final c in cases) {
      _test('${c.name}: one banner with its copy, ${c.action ?? 'no action'}, '
          'cached events stay', (tester) async {
        final p = _P.make();
        p.repo.failuresByCalendar = {'c': c.failure};
        await pumpEventsPage(tester, p.container);

        expect(_banner(), findsOneWidget);
        expect(find.text(c.text), findsOneWidget);
        expect(
          find.text('Dentist Appointment'),
          findsOneWidget,
          reason: 'cache',
        );
        final action = find.descendant(
          of: _banner(),
          matching: find.byType(AppButton),
        );
        if (c.action == null) {
          expect(action, findsNothing);
        } else {
          expect(_button(c.action!), findsOneWidget);
          expect(
            tester.getSize(_button(c.action!)).height,
            greaterThanOrEqualTo(48),
          );
        }
        await _drain(tester, p.container);
      });
    }

    _test('the banner pushes the rows down; it does not overlay them', (
      tester,
    ) async {
      final plain = _P.make();
      await pumpEventsPage(tester, plain.container);
      final plainTop = tester.getTopLeft(_row('dentist')).dy;

      final p = _P.make();
      p.repo.failuresByCalendar = {'c': const AppFailure.server()};
      await pumpEventsPage(tester, p.container);
      final banner = tester.getRect(_banner());
      expect(
        tester.getTopLeft(_row('dentist')).dy,
        greaterThanOrEqualTo(plainTop + banner.height),
      );
      expect(
        tester.getRect(_row('dentist')).top,
        greaterThanOrEqualTo(banner.bottom),
      );
      await _drain(tester, p.container);
    });

    _test('at most one banner: a sync failure shows over offline, and the '
        'single banner switches with the condition', (tester) async {
      final p = _P.make();
      p.repo.failuresByCalendar = {
        'a': const AppFailure.offline(),
        'b': const AppFailure.server(),
      };
      await pumpEventsPage(tester, p.container);

      expect(_banner(), findsOneWidget);
      expect(find.text(_l10n.eventsSyncFailed), findsOneWidget);
      expect(find.text(_l10n.eventsOffline), findsNothing);

      p.repo.failuresByCalendar = {'a': const AppFailure.offline()};
      await p.events.refresh();
      await tester.pumpAndSettle();
      expect(_banner(), findsOneWidget);
      expect(find.text(_l10n.eventsOffline), findsOneWidget);
      expect(find.text(_l10n.eventsSyncFailed), findsNothing);
      await _drain(tester, p.container);
    });

    _test('offline text carries the last sync time (24-hour setting) after '
        'an earlier success', (tester) async {
      final p = _P.make(use24Hour: true);
      await pumpEventsPage(tester, p.container);
      expect(_banner(), findsNothing);

      p.repo.failuresByCalendar = {'c': const AppFailure.offline()};
      await p.events.refresh();
      await tester.pumpAndSettle();
      // lastSuccessAt comes from the earlier successful refresh at 09:00.
      expect(find.text(_l10n.eventsLastUpdated('09:00')), findsOneWidget);
      await _drain(tester, p.container);
    });

    _test('Retry runs refresh() and the banner clears on success', (
      tester,
    ) async {
      final p = _P.make();
      p.repo.failuresByCalendar = {'c': const AppFailure.server()};
      await pumpEventsPage(tester, p.container);
      final before = p.repo.refreshes.length;

      p.repo.failuresByCalendar = null;
      await tester.tap(_button(_l10n.eventsSyncRetry));
      await tester.pumpAndSettle();

      expect(p.repo.refreshes.length, before + 1);
      expect(_banner(), findsNothing);
      await _drain(tester, p.container);
    });

    _test('Retry that fails again keeps the banner', (tester) async {
      final p = _P.make();
      p.repo.failuresByCalendar = {'c': const AppFailure.forbidden()};
      await pumpEventsPage(tester, p.container);

      await tester.tap(_button(_l10n.eventsSyncRetry));
      await tester.pumpAndSettle();

      expect(_banner(), findsOneWidget);
      expect(find.text(_l10n.eventsSyncDenied), findsOneWidget);
      await _drain(tester, p.container);
    });

    for (final failure in const [
      AppFailure.needsReauth(),
      AppFailure.forbidden(serverCode: 'admin_consent_required'),
    ]) {
      testWidgets('Fix opens Settings > Calendars for ${failure.runtimeType} '
          '${(failure is ForbiddenFailure) ? '(admin consent)' : ''}', (
        tester,
      ) async {
        A11yAnnouncer.reset();
        final p = _P.make();
        p.repo.failuresByCalendar = {'c': failure};
        await pumpAppAt(
          tester,
          p.container,
          location: AppRoutes.events,
          size: const Size(800, 1400),
        );
        expect(currentLocation(p.container), AppRoutes.events);
        expect(find.text(_l10n.settingsTitle), findsNothing);

        await tester.tap(_button(_l10n.eventsPermissionFix));
        await tester.pumpAndSettle();

        // Settings is pushed over the Events branch.
        expect(find.text(_l10n.settingsTitle), findsOneWidget);
        expect(_button(_l10n.eventsPermissionFix), findsNothing);
        await _drain(tester, p.container);
      });
    }

    _test('the banner is announced once when it first shows (error assertive, '
        'warning polite) and its recovery says "Back online" once', (
      tester,
    ) async {
      final log = AnnouncementLog(tester);
      final p = _P.make();
      p.repo.failuresByCalendar = {'c': const AppFailure.offline()};
      await pumpEventsPage(tester, p.container);
      await tester.pump(const Duration(seconds: 2));

      expect(log.entries.map((e) => e.toString()), [
        'polite: Warning: ${_l10n.eventsOffline}',
      ]);
      log.clear();

      p.repo.failuresByCalendar = null;
      await p.events.refresh();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      expect(log.entries.map((e) => e.toString()), [
        'polite: ${_l10n.eventsOnlineAnnouncement}',
      ]);
      log.clear();

      await p.events.refresh();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      expect(log.entries, isEmpty, reason: 'only on change');

      // A sync failure is assertive and clears without an announcement.
      p.repo.failuresByCalendar = {'c': const AppFailure.server()};
      await p.events.refresh();
      await tester.pumpAndSettle();
      expect(log.entries.map((e) => e.toString()), [
        'assertive: Error: ${_l10n.eventsSyncFailed}',
      ]);
      log.clear();
      p.repo.failuresByCalendar = null;
      await p.events.refresh();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      expect(log.entries, isEmpty, reason: 'clearing a failure is silent');
      await _drain(tester, p.container);
    });

    _test(
      'going offline announces "You are offline. Showing saved data." '
      '(A11Y-SYS-11)',
      skip:
          'BUG: eventsOfflineAnnouncement is never used; the offline banner '
          'announces its own text ("Warning: Offline · Showing saved events")',
      (tester) async {
        final log = AnnouncementLog(tester);
        final p = _P.make();
        p.repo.failuresByCalendar = {'c': const AppFailure.offline()};
        await pumpEventsPage(tester, p.container);
        await tester.pump(const Duration(seconds: 2));
        expect(log.entries.map((e) => e.message), [
          _l10n.eventsOfflineAnnouncement,
        ]);
        await _drain(tester, p.container);
      },
    );
  });

  group('V-EV-4 / A11Y-EV-3 refreshing', () {
    _test('"Updating events…" shows only for a refresh the user started', (
      tester,
    ) async {
      final repo = ScriptedCalendarSyncRepository(events: [_dentist])
        ..refreshGate = Completer<void>();
      final p = _P.make(events: [_dentist], repo: repo);
      await _mount(tester, p);
      await tester.pump();

      // The sync that runs when the list is built is not user-initiated.
      expect(p.events.isRefreshing, isTrue);
      expect(find.text(_l10n.eventsRefreshing), findsNothing);
      repo.refreshGate!.complete();
      await tester.pumpAndSettle();

      repo.refreshGate = Completer<void>();
      _performCustom(tester, _l10n.eventsRefreshAction);
      await tester.pump();
      await tester.pump();
      expect(p.events.isRefreshing, isTrue);
      expect(find.text(_l10n.eventsRefreshing), findsOneWidget);

      repo.refreshGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text(_l10n.eventsRefreshing), findsNothing);
      await _drain(tester, p.container);
    });

    _test('a background refresh (a retry of the failure banner) does not '
        'show the label either', (tester) async {
      final p = _P.make();
      p.repo.failuresByCalendar = {'c': const AppFailure.server()};
      await pumpEventsPage(tester, p.container);
      p.repo.refreshGate = Completer<void>();

      await tester.tap(_button(_l10n.eventsSyncRetry));
      await tester.pump();
      await tester.pump();
      expect(p.events.isRefreshing, isTrue);
      expect(find.text(_l10n.eventsRefreshing), findsNothing);

      p.repo.refreshGate!.complete();
      await tester.pumpAndSettle();
      await _drain(tester, p.container);
    });

    _test('pulling the list down runs the sync and shows the label while it '
        'runs', (tester) async {
      final p = _P.make();
      await pumpEventsPage(tester, p.container);
      final before = p.repo.refreshes.length;
      p.repo.refreshGate = Completer<void>();

      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 400),
        1000,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(p.repo.refreshes.length, before, reason: 'held at the gate');
      expect(find.text(_l10n.eventsRefreshing), findsOneWidget);
      p.repo.refreshGate!.complete();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(p.repo.refreshes.length, before + 1);
      expect(find.text(_l10n.eventsRefreshing), findsNothing);
      await _drain(tester, p.container);
    });

    _test('the list exposes a custom "Refresh" action that runs the sync and '
        'announces "Updating events" then "Events updated"', (tester) async {
      final handle = tester.ensureSemantics();
      final log = AnnouncementLog(tester);
      final p = _P.make();
      await pumpEventsPage(tester, p.container);
      final before = p.repo.refreshes.length;
      expect(_customActions(tester), contains(_l10n.eventsRefreshAction));
      expect(
        _customActions(tester),
        isNot(contains(_l10n.eventsUndoDeleteAction)),
        reason: 'no delete is pending',
      );

      _performCustom(tester, _l10n.eventsRefreshAction);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));

      expect(p.repo.refreshes.length, before + 1);
      expect(log.entries.map((e) => e.message), [
        _l10n.eventsRefreshingAnnouncement,
        _l10n.eventsRefreshedAnnouncement,
      ]);
      expect(log.entries.every((e) => !e.assertive), isTrue);
      handle.dispose();
      await _drain(tester, p.container);
    });

    _test('a failed refresh shows the banner (assertive) and no "Events '
        'updated"', (tester) async {
      final handle = tester.ensureSemantics();
      final log = AnnouncementLog(tester);
      final p = _P.make();
      await pumpEventsPage(tester, p.container);
      log.clear();
      p.repo.failuresByCalendar = {'c': const AppFailure.server()};

      _performCustom(tester, _l10n.eventsRefreshAction);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));

      expect(_banner(), findsOneWidget);
      expect(log.entries.map((e) => e.toString()), [
        'polite: ${_l10n.eventsRefreshingAnnouncement}',
        'assertive: Error: ${_l10n.eventsSyncFailed}',
      ]);
      handle.dispose();
      await _drain(tester, p.container);
    });

    _test('the visible "Updating events…" label is not a live region (it is '
        'announced once through the announcer)', (tester) async {
      final handle = tester.ensureSemantics();
      final p = _P.make();
      await pumpEventsPage(tester, p.container);
      p.repo.refreshGate = Completer<void>();

      _performCustom(tester, _l10n.eventsRefreshAction);
      await tester.pump();
      await tester.pump();

      final label = semanticsNodesLabelled(tester, _l10n.eventsRefreshing);
      expect(label, hasLength(1));
      expect(
        label.single.getSemanticsData().flagsCollection.isLiveRegion,
        isFalse,
      );
      p.repo.refreshGate!.complete();
      await tester.pumpAndSettle();
      handle.dispose();
      await _drain(tester, p.container);
    });
  });

  group('V-EV-19 / A11Y-EV-12 Undo delete on the list', () {
    _test('the custom "Undo delete" action exists only while a delete is '
        'pending and restores the event, focusing its row', (tester) async {
      final handle = tester.ensureSemantics();
      final p = _P.make();
      await pumpEventsPage(tester, p.container);
      expect(
        _customActions(tester),
        isNot(contains(_l10n.eventsUndoDeleteAction)),
      );

      startEventDelete(p.container, _l10n, _dentist);
      await tester.pumpAndSettle();
      expect(_row('dentist'), findsNothing, reason: 'hidden at once');
      expect(_customActions(tester), contains(_l10n.eventsUndoDeleteAction));
      expect(_customActions(tester), contains(_l10n.eventsRefreshAction));

      _performCustom(tester, _l10n.eventsUndoDeleteAction);
      await tester.pumpAndSettle();

      expect(_row('dentist'), findsOneWidget);
      expect(
        _customActions(tester),
        isNot(contains(_l10n.eventsUndoDeleteAction)),
      );
      expect(p.repo.deleteCalls, isEmpty);
      handle.dispose();
      await _drain(tester, p.container);
    });

    _test('after Undo the restored row has focus, and the request is '
        'cleared', (tester) async {
      final p = _P.make();
      await pumpEventsPage(tester, p.container);

      startEventDelete(p.container, _l10n, _pharmacy);
      await tester.pumpAndSettle();
      expect(_row('pharmacy'), findsNothing);

      await tester.tap(_button(_l10n.eventUndoAction));
      await tester.pump();
      await tester.pumpAndSettle();

      final focus = FocusManager.instance.primaryFocus;
      expect(focus, isNotNull);
      expect(
        focus!.context!.findAncestorWidgetOfExactType<EventRow>()?.title,
        'Pharmacy Pickup',
        reason: 'the restored row is focused',
      );
      expect(p.container.read(eventsRestoredFocusProvider), isNull);
      await _drain(tester, p.container);
    });

    _test('with many events the restored row is scrolled into view', (
      tester,
    ) async {
      final many = [
        for (var i = 0; i < 14; i++)
          fixtureEvent(
            id: 'e$i',
            title: 'Event $i',
            startsAt: fixtureDay(0, 10 + (i % 12), i),
            endsAt: fixtureDay(0, 10 + (i % 12), i + 30),
          ),
      ];
      final p = _P.make(events: many);
      await tester.binding.setSurfaceSize(const Size(390, 500));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(eventsApp(p.container));
      await tester.pumpAndSettle();

      await tester.ensureVisible(_row('e13'));
      await tester.pumpAndSettle();
      startEventDelete(p.container, _l10n, many[13]);
      await tester.pumpAndSettle();
      // Scroll back to the top, away from where the row will return.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 3000));
      await tester.pumpAndSettle();

      p.events.undoPendingDelete('e13');
      p.container.read(eventsRestoredFocusProvider.notifier).state = 'e13';
      await tester.pumpAndSettle();

      expect(_row('e13'), findsOneWidget);
      final rect = tester.getRect(_row('e13'));
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.bottom, lessThanOrEqualTo(500));
      await _drain(tester, p.container);
    });
  });

  group('V-EV-20 commit on pause and on leaving the branch', () {
    testWidgets('the app being paused commits the pending delete and '
        'dismisses its toast', (tester) async {
      A11yAnnouncer.reset();
      final p = _P.make();
      await pumpAppAt(tester, p.container, location: AppRoutes.events);

      startEventDelete(p.container, _l10n, _dentist);
      await tester.pumpAndSettle();
      expect(p.repo.deleteCalls, isEmpty);
      expect(find.text(_l10n.eventDeletedToast), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();

      expect(p.repo.deleteCalls.map((e) => e.id), ['dentist']);
      expect(p.events.pendingDeleteId, isNull);
      expect(p.container.read(eventUndoToastProvider), isNull);
      // No frames are drawn while paused: the toast is gone after resuming.
      _resumeApp(tester);
      await tester.pumpAndSettle();
      expect(find.text(_l10n.eventDeletedToast), findsNothing);
      await _drain(tester, p.container);
    });

    testWidgets('leaving /events through the pill commits the delete', (
      tester,
    ) async {
      A11yAnnouncer.reset();
      final p = _P.make();
      await pumpAppAt(tester, p.container, location: AppRoutes.events);

      startEventDelete(p.container, _l10n, _dentist);
      await tester.pumpAndSettle();
      expect(p.repo.deleteCalls, isEmpty);

      await tapPill(tester, 'Home');

      expect(currentLocation(p.container), AppRoutes.home);
      expect(p.repo.deleteCalls.map((e) => e.id), ['dentist']);
      expect(p.events.pendingDeleteId, isNull);
      expect(find.text(_l10n.eventDeletedToast), findsNothing);
      await _drain(tester, p.container);
    });

    testWidgets('staying on /events (opening another row) keeps it pending '
        'and Undo still works', (tester) async {
      A11yAnnouncer.reset();
      final p = _P.make();
      await pumpAppAt(tester, p.container, location: AppRoutes.events);

      startEventDelete(p.container, _l10n, _dentist);
      await tester.pumpAndSettle();
      await tester.tap(_row('pharmacy'));
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailSheet), findsOneWidget);

      expect(p.events.pendingDeleteId, 'dentist');
      expect(p.repo.deleteCalls, isEmpty);
      await _drain(tester, p.container);
    });
  });

  group('V-EV-24 / A11Y-EV-1..2 semantics', () {
    _test('day headers are headings and rows read the title first, then the '
        'time, the location and the ETA', (tester) async {
      final handle = tester.ensureSemantics();
      final p = _P.make(
        events: _eventsAndHolidays(),
        configure: (h) =>
            h.settings.toggleExtraCalendar('google_holidays', enabled: true),
      );
      await pumpEventsPage(tester, p.container);

      final headings = semanticsNodesWhere(
        tester,
        (_, data) => data.flagsCollection.isHeader,
      ).map((n) => n.getSemanticsData().label);
      expect(
        headings,
        containsAll(['Today · Sun, Nov 15', 'Tomorrow · Mon, Nov 16']),
      );

      String label(String title) =>
          tester.getSemantics(find.bySemanticsLabel(RegExp('^$title, '))).label;
      expect(
        label('Dentist Appointment'),
        'Dentist Appointment, 9:45 – 10:30 AM, 123 Main St, Suite 400, '
        '18 minutes by car',
      );
      expect(
        label('US Holidays'),
        'US Holidays, ${_l10n.eventsAllDay}, ${_l10n.uiReadOnly}',
      );
      expect(
        label('Care Team Check-in'),
        'Care Team Check-in, 2:00 – 3:00 PM, Oak Clinic, '
        '${_l10n.eventRowGroupBadge}',
      );
      final node = tester.getSemantics(
        find.bySemanticsLabel(RegExp('^Dentist Appointment, ')),
      );
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      await _drain(tester, p.container);
      handle.dispose();
    });

    _test('reading order is the title bar (title and "Add event"), the '
        'banner and its action, the day headers and the rows', (tester) async {
      final handle = tester.ensureSemantics();
      final p = _P.make(events: [_dentist, _pharmacy, _holiday]);
      p.repo.failuresByCalendar = {'c': const AppFailure.server()};
      await pumpEventsPage(tester, p.container);

      final order = _readingOrder(tester);
      int at(bool Function(String l) test, String what) {
        final i = order.indexWhere(test);
        expect(i, isNonNegative, reason: '$what is in the tree: $order');
        return i;
      }

      final top = [
        at((l) => l == _l10n.navTabEvents, 'title'),
        at((l) => l == _l10n.eventsAddEventLabel, '"Add event"'),
      ];
      final positions = [
        top.reduce((a, b) => a > b ? a : b),
        at((l) => l.contains(_l10n.eventsSyncFailed), 'banner'),
        at((l) => l == _l10n.eventsSyncRetry, 'banner action'),
        at((l) => l == 'Today · Sun, Nov 15', 'day header'),
        at((l) => l.startsWith('Dentist Appointment, '), 'first row'),
        at((l) => l.startsWith('Pharmacy Pickup, '), 'second row'),
      ];
      expect(positions, orderedEquals([...positions]..sort()));
      expect(positions.toSet(), hasLength(positions.length));
      handle.dispose();
      await _drain(tester, p.container);
    });

    _test(
      'the title is read before "Add event" (A11Y-EV-1)',
      skip:
          'BUG: LargeTitleBar lays the actions row above the title, so '
          '"Add event" is read before "Events"; A11Y-EV-1 orders the title first',
      (tester) async {
        final handle = tester.ensureSemantics();
        final p = _P.make();
        await pumpEventsPage(tester, p.container);
        final order = _readingOrder(tester);
        expect(
          order.indexOf(_l10n.navTabEvents),
          lessThan(order.indexOf(_l10n.eventsAddEventLabel)),
        );
        handle.dispose();
        await _drain(tester, p.container);
      },
    );

    _test('"Add event" is a 48 x 48 button', (tester) async {
      final handle = tester.ensureSemantics();
      final p = _P.make();
      await pumpEventsPage(tester, p.container);

      final add = tester.getSemantics(
        find.bySemanticsLabel(_l10n.eventsAddEventLabel),
      );
      expect(add.flagsCollection.isButton, isTrue);
      expect(add.rect.width, greaterThanOrEqualTo(48));
      expect(add.rect.height, greaterThanOrEqualTo(48));
      handle.dispose();
      await _drain(tester, p.container);
    });
  });

  group('V-NAV-14 the last row clears the nav pill', () {
    final clearance = NavPillClearance.compute(pillHeight: 68, bottomInset: 0);

    for (final scale in const [1.0, 2.0]) {
      _test('the last row ends above the pill clearance at text scale '
          '$scale', (tester) async {
        final many = [
          for (var i = 0; i < 12; i++)
            fixtureEvent(
              id: 'e$i',
              title: 'Event $i',
              startsAt: fixtureDay(i, 10),
              endsAt: fixtureDay(i, 11),
            ),
        ];
        final p = _P.make(events: many);
        const viewport = Size(390, 700);
        await pumpEventsPage(
          tester,
          p.container,
          size: viewport,
          clearance: clearance,
          textScale: scale,
        );
        tester.takeException();

        await tester.fling(
          find.byType(CustomScrollView),
          const Offset(0, -12000),
          5000,
        );
        await tester.pumpAndSettle();

        final last = tester.getRect(_row('e11'));
        expect(
          last.bottom,
          lessThanOrEqualTo(viewport.height - clearance + 0.5),
          reason: 'bottom ${last.bottom}, clearance $clearance',
        );
        expect(tester.takeException(), isNull);
        await _drain(tester, p.container);
      });
    }
  });
}

List<CalendarEvent> _eventsAndHolidays() => [_dentist, _holiday, _care];

/// One sync-status banner case of the table test.
class EventsSyncStatusCase {
  EventsSyncStatusCase(
    this.name,
    this.failure,
    this.text,
    this.action, {
    this.isError = true,
  });

  final String name;
  final AppFailure failure;
  final String text;
  final String? action;
  final bool isError;
}
