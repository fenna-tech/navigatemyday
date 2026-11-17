// Events accessibility (v2): the tap-target, label and contrast guidelines on
// every list state at 1.0 and 2.0 text scale (A11Y-GLB-6, A11Y-GLB-7,
// A11Y-EV-1..4), 48 dp targets in the detail and editor sheets, the Maps-failed
// SnackBar above the detail sheet, sheet dismissal and the header at 2.0 on
// 320 dp.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/maps/maps_app_preference.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/features/events/event_delete_flow.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/events/widgets/event_editor_sheet.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/sheet_container.dart';
import 'package:navigatemyday/ui/app_button.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/home_fixtures.dart';

final _l10n = lookupAppLocalizations(const Locale('en'));

final CalendarEvent _visit = fixtureEvent(
  id: 'visit',
  title: 'Dentist Visit',
  location: '1 Main St',
  startsAt: fixtureDay(0, 10),
  endsAt: fixtureDay(0, 11),
);
final CalendarEvent _holiday = fixtureEvent(
  id: 'holiday',
  title: 'US Holidays',
  startsAt: fixtureDay(1),
  endsAt: fixtureDay(2),
  isAllDay: true,
  calendarId: 'google_holidays',
  isWritable: false,
);
final CalendarEvent _group = fixtureEvent(
  id: 'care',
  title: 'Care Team Check-in',
  location: 'Oak Clinic',
  startsAt: fixtureDay(1, 14),
  endsAt: fixtureDay(1, 15),
  calendarId: 'group_family_care',
  calendarName: 'Family Care',
  groupName: 'Family Care',
);

late FakeMapsLauncher _maps;
late HomeHarness _h;
late ScriptedCalendarSyncRepository _repo;

/// Builds the harness (events [events], an optional [prepare] before the first
/// frame) and mounts the Events page.
Future<void> _pump(
  WidgetTester tester, {
  List<CalendarEvent>? events,
  double width = 390,
  double height = 1400,
  double textScale = 1.0,
  CalendarSource source = CalendarSource.google,
  CalendarPermissionState permission = CalendarPermissionState.fullAccess,
  void Function(ScriptedCalendarSyncRepository repo)? prepare,
}) async {
  A11yAnnouncer.reset();
  _maps = FakeMapsLauncher(result: false);
  final all = events ?? [_visit];
  _repo = ScriptedCalendarSyncRepository(
    events: all.where((e) => e.groupName == null),
  );
  prepare?.call(_repo);
  _h = HomeHarness(
    events: all,
    maps: _maps,
    activeSource: source,
    calendarPermission: permission,
    configure: (settings) =>
        settings.toggleExtraCalendar('google_holidays', enabled: true),
    overrides: [calendarSyncRepositoryProvider.overrideWithValue(_repo)],
  );
  await pumpEventsPage(
    tester,
    _h.container,
    size: Size(width, height),
    textScale: textScale,
  );
}

Finder _row(String id) => find.byKey(ValueKey<String>('event-row-$id'));

/// "Open in <app>" for the app the test platform resolves to.
String _openIn() => _l10n.directionsOpenIn(
  _l10n.mapsAppLabel(MapsAppPreference.platformDefault(defaultTargetPlatform)),
);

Finder _button(String label) => find.byWidgetPredicate(
  (w) => w is AppButton && w.label == label,
  description: 'AppButton "$label"',
);

/// Wide surface: the test font (Ahem) is far wider than the real one, so a
/// phone width would make the sheet taller than the screen and scrollable.
Future<void> _openDetail(WidgetTester tester) async {
  await _pump(tester, width: 800, height: 2000);
  await tester.tap(_row('visit'));
  await tester.pumpAndSettle();
}

Future<void> _openEditor(WidgetTester tester) async {
  await _openDetail(tester);
  await tester.ensureVisible(_button(_l10n.eventDetailEdit));
  await tester.tap(_button(_l10n.eventDetailEdit));
  await tester.pumpAndSettle();
}

void _expectAtLeast48(WidgetTester tester, Finder f) {
  expect(f, findsOneWidget);
  final size = tester.getSize(f);
  expect(size.width, greaterThanOrEqualTo(AppSizes.minTapTarget));
  expect(size.height, greaterThanOrEqualTo(AppSizes.minTapTarget));
}

Future<void> _guidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

/// A test that clears the announcer's and the toasts' timers at its end.
void _test(String name, Future<void> Function(WidgetTester tester) body) {
  testWidgets(name, (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await body(tester);
    } finally {
      handle.dispose();
    }
    await drainEventsTimers(tester, _h.container);
  });
}

void main() {
  group('Events list guidelines at 1.0 and 2.0 text scale', () {
    final states = <String, Future<void> Function(WidgetTester, double)>{
      'default with rows and every badge': (tester, scale) =>
          _pump(tester, events: [_visit, _holiday, _group], textScale: scale),
      'empty': (tester, scale) =>
          _pump(tester, events: const [], textScale: scale),
      'sync-failed banner with Retry': (tester, scale) => _pump(
        tester,
        textScale: scale,
        prepare: (r) => r.failuresByCalendar = {'c': const AppFailure.server()},
      ),
      're-auth banner with Fix': (tester, scale) => _pump(
        tester,
        textScale: scale,
        prepare: (r) =>
            r.failuresByCalendar = {'c': const AppFailure.needsReauth()},
      ),
      'offline banner': (tester, scale) => _pump(
        tester,
        textScale: scale,
        prepare: (r) =>
            r.failuresByCalendar = {'c': const AppFailure.offline()},
      ),
      'permission denied (Apple)': (tester, scale) => _pump(
        tester,
        textScale: scale,
        source: CalendarSource.apple,
        permission: CalendarPermissionState.denied,
      ),
      'permission not determined (Apple)': (tester, scale) => _pump(
        tester,
        textScale: scale,
        source: CalendarSource.apple,
        permission: CalendarPermissionState.notDetermined,
      ),
    };
    for (final scale in const [1.0, 2.0]) {
      for (final entry in states.entries) {
        _test('${entry.key} at $scale: 48 dp targets (Android and iOS), '
            'labelled targets, text contrast, no overflow', (tester) async {
          await entry.value(tester, scale);
          await _guidelines(tester);
          expect(tester.takeException(), isNull);
        });
      }

      _test('the Undo toast after a delete at $scale meets the guidelines', (
        tester,
      ) async {
        await _pump(tester, events: [_visit, _holiday], textScale: scale);
        startEventDelete(_h.container, _l10n, _visit);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text(_l10n.eventDeletedToast), findsOneWidget);

        await _guidelines(tester);
        expect(tester.takeException(), isNull);
      });
    }

    _test('with "Always show navigation" the Undo toast has a 48 dp Dismiss', (
      tester,
    ) async {
      A11yAnnouncer.reset();
      _repo = ScriptedCalendarSyncRepository(events: [_visit]);
      _h = HomeHarness(
        events: [_visit],
        overrides: [calendarSyncRepositoryProvider.overrideWithValue(_repo)],
      );
      await pumpEventsPage(
        tester,
        _h.container,
        size: const Size(390, 1400),
        persistentToasts: true,
      );
      startEventDelete(_h.container, _l10n, _visit);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final dismiss = _button(_l10n.uiDismiss);
      _expectAtLeast48(tester, dismiss);
      _expectAtLeast48(tester, _button(_l10n.eventUndoAction));
      await _guidelines(tester);
    });

    _test('the skeleton is not a tap target and is labelled once', (
      tester,
    ) async {
      await _pump(tester, prepare: (r) => r.streamGate = Completer<void>());
      await tester.pump(const Duration(milliseconds: 200));
      await _guidelines(tester);
      expect(find.bySemanticsLabel(_l10n.eventsLoadingLabel), findsOneWidget);
    });
  });

  group('Event detail sheet tap targets', () {
    _test('meet the Android and iOS tap target guidelines', (tester) async {
      await _openDetail(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });

    _test('Close, Edit and Delete are at least 48 dp', (tester) async {
      await _openDetail(tester);
      _expectAtLeast48(tester, find.byTooltip(_l10n.commonClose));
      _expectAtLeast48(tester, _button(_l10n.eventDetailEdit));
      await tester.ensureVisible(_button(_l10n.eventDetailDelete));
      _expectAtLeast48(tester, _button(_l10n.eventDetailDelete));
      _expectAtLeast48(tester, _button(_l10n.eventDetailDirections));
    });
  });

  group('Event editor sheet tap targets', () {
    _test('meet the Android and iOS tap target guidelines', (tester) async {
      await _openEditor(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });

    _test('Cancel, Save and the clear-location icon are at least 48 dp', (
      tester,
    ) async {
      await _openEditor(tester);
      _expectAtLeast48(tester, _button(_l10n.commonSave));
      _expectAtLeast48(tester, _button(_l10n.commonCancel));
      // The clear icon shows while the location field has focus and text.
      await tester.tap(find.byType(TextField).at(1));
      await tester.pumpAndSettle();
      final clear = find.ancestor(
        of: find.byIcon(AppIcons.clear.regular),
        matching: find.byType(SizedBox),
      );
      expect(clear, findsWidgets);
      final size = tester.getSize(clear.first);
      expect(size.width, greaterThanOrEqualTo(AppSizes.minTapTarget));
      expect(size.height, greaterThanOrEqualTo(AppSizes.minTapTarget));
    });

    _test('the date and time chips have a 48 dp hit area', (tester) async {
      await _openEditor(tester);
      final chips = find.bySemanticsLabel(RegExp('^(Start|End) (date|time), '));
      expect(chips, findsNWidgets(4));
      for (var i = 0; i < 4; i++) {
        expect(
          tester.getSize(chips.at(i)).height,
          greaterThanOrEqualTo(AppSizes.minTapTarget),
        );
      }
    });
  });

  group('Event detail sheet Maps failure', () {
    _test('V-DIR-8: a failed launch from the detail shows the error toast, not '
        'a SnackBar', (tester) async {
      await _openDetail(tester);
      await tester.ensureVisible(_button(_l10n.eventDetailDirections));
      await tester.tap(_button(_l10n.eventDetailDirections));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is AppButton && w.label == _openIn(),
        ),
      );
      await tester.pumpAndSettle();

      expect(_maps.calls, isNotEmpty);
      expect(find.byType(SnackBar), findsNothing);
      expect(
        _h.container.read(toastControllerProvider).current?.text,
        _l10n.mapsOpenFailed,
      );
      expect(find.byType(EventDetailSheet), findsOneWidget);
      _h.container.read(toastControllerProvider).clear();
      await tester.pump(const Duration(seconds: 6));
    });
  });

  group('Event detail sheet dismissal', () {
    _test('a tap outside the sheet closes it', (tester) async {
      await _openDetail(tester);
      expect(find.byType(EventDetailSheet), findsOneWidget);
      await tester.tapAt(const Offset(400, 30));
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailSheet), findsNothing);
    });

    _test('a drag down closes it', (tester) async {
      await _openDetail(tester);
      // From the grabber: the content below it scrolls on a tall sheet (the
      // test font is far wider than the real one).
      final rect = tester.getRect(find.byType(SheetContainer));
      final top = Offset(rect.center.dx, rect.top);
      await tester.flingFrom(
        top + const Offset(0, 12),
        const Offset(0, 900),
        2000,
      );
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailSheet), findsNothing);
    });

    _test('a tap inside the sheet content keeps it open', (tester) async {
      await _openDetail(tester);
      await tester.tap(find.text(_l10n.eventDetailModeTitle));
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailSheet), findsOneWidget);
    });
  });

  group('Event detail sheet semantics', () {
    _test('adds no unlabeled sheet-wide tap node and keeps Close reachable', (
      tester,
    ) async {
      await _openDetail(tester);

      final offenders = <String>[];
      void walk(SemanticsNode node) {
        final data = node.getSemanticsData();
        final isTap = data.hasAction(SemanticsAction.tap);
        final unlabeled =
            data.label.isEmpty && data.value.isEmpty && data.hint.isEmpty;
        // A node as wide as the screen (the sheet and its backdrop are).
        if (isTap && unlabeled && node.rect.width >= 800) {
          offenders.add('$node');
        }
        node.visitChildren((c) {
          walk(c);
          return true;
        });
      }

      walk(tester.getSemantics(find.byType(EventDetailSheet)));
      expect(offenders, isEmpty);

      final close = find.byTooltip(_l10n.commonClose);
      expect(close, findsOneWidget);
      expect(tester.getSemantics(close).tooltip, _l10n.commonClose);
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailSheet), findsNothing);
    });
  });

  group('Events header at a 2.0 text scale on 320 dp', () {
    _test('shows the l10n title in at most 2 lines and a 48 dp add button', (
      tester,
    ) async {
      await _pump(tester, width: 320, textScale: 2.0);
      final title = find.text(_l10n.navTabEvents);
      expect(title, findsOneWidget);
      final paragraph = tester.renderObject<RenderParagraph>(title);
      expect(
        paragraph
            .getBoxesForSelection(
              TextSelection(
                baseOffset: 0,
                extentOffset: _l10n.navTabEvents.length,
              ),
            )
            .length,
        lessThanOrEqualTo(2),
      );

      final add = find.ancestor(
        of: find.byIcon(AppIcons.add.regular),
        matching: find.byType(SizedBox),
      );
      final size = tester.getSize(add.first);
      expect(size.width, greaterThanOrEqualTo(AppSizes.minTapTarget));
      expect(size.height, greaterThanOrEqualTo(AppSizes.minTapTarget));
      expect(tester.takeException(), isNull);
    });
  });

  group('Event editor sheet', () {
    _test('opens from the detail sheet', (tester) async {
      await _openEditor(tester);
      expect(find.byType(EventEditorSheet), findsOneWidget);
    });
  });
}
