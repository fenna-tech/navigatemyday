// Rule tests for the Events editor sheet: docs/design/v2/spec.md section 5.3
// (V-EV-11..V-EV-18, V-EV-23, V-EV-24), the old rules R14, R16, R17, R27,
// R29-R36, R40-R42 as changed in section 5.4, and A11Y-EV-7..A11Y-EV-11
// (docs/design/v2/a11y.md section 4.4).
//
// The platform date pickers are tested per platform with the theme's
// `platform` (V-EV-14): iOS shows a `CupertinoDatePicker` with Cancel and
// Done, Android the Material dialogs.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/fakes/fake_address_search.dart';
import 'package:navigatemyday/data/fakes/fake_location_service.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/location/location_service.dart';
import 'package:navigatemyday/data/location/location_service_provider.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/models/address_models.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/events/widgets/event_editor_sheet.dart';
import 'package:navigatemyday/features/events/widgets/now_refresher.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_switch.dart';
import 'package:navigatemyday/ui/app_toast.dart';
import 'package:navigatemyday/ui/color_dot.dart';
import 'package:navigatemyday/ui/event_row.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';
import 'package:navigatemyday/ui/suggestion_row.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/home_fixtures.dart';
import '../../support/calendar_test_overrides.dart';
import '../../ui/support/semantics_probe.dart';

// --------------------------------------------------------------------------
// Fixtures
// --------------------------------------------------------------------------

/// 09:45 to 10:30 today on the "Personal" calendar.
CalendarEvent get _dentist => fixtureEvent(
  id: 'dentist',
  title: 'Dentist Appointment',
  location: '123 Main St, Suite 400',
  startsAt: fixtureDay(0, 9, 45),
  endsAt: fixtureDay(0, 10, 30),
  calendarName: 'Personal',
);

/// A repository whose writes can be held back and counted.
class _GatedRepository extends SyncFakeCalendarSyncRepository {
  _GatedRepository();

  int writeCalls = 0;
  Completer<void>? gate;

  Future<void> _enter() async {
    writeCalls++;
    final pending = gate;
    if (pending != null) await pending.future;
  }

  @override
  Future<Result<CalendarEvent, AppFailure>> createEvent(
    CalendarSource source,
    CalendarEvent event,
  ) async {
    await _enter();
    return super.createEvent(source, event);
  }

  @override
  Future<Result<CalendarEvent, AppFailure>> updateEvent(
    CalendarEvent event,
  ) async {
    await _enter();
    return super.updateEvent(event);
  }
}

// --------------------------------------------------------------------------
// Harness
// --------------------------------------------------------------------------

final List<HomeHarness> _live = <HomeHarness>[];

HomeHarness _harness({
  List<CalendarEvent>? events,
  _GatedRepository? repository,
  void Function(SettingsNotifier settings)? configure,
  AddressSearch? search,
  LocationService? location,
}) {
  final list = events ?? [_dentist];
  final h = HomeHarness(
    events: list,
    configure: configure,
    search: search,
    overrides: [
      if (repository != null)
        calendarSyncRepositoryProvider.overrideWithValue(repository),
      if (location != null) locationServiceProvider.overrideWithValue(location),
    ],
  );
  _live.add(h);
  return h;
}

ToastController _toasts(HomeHarness h) =>
    h.container.read(toastControllerProvider);

/// A widget test with the semantics tree on that leaves no timer behind: the
/// toast countdown and the announcer's dedupe timers are cleared before the
/// framework checks them (it checks before `addTearDown` callbacks run).
void _widgets(
  String description,
  Future<void> Function(WidgetTester tester) body, {
  String? skip,
}) {
  if (skip != null) {
    test(description, () {}, skip: skip);
    return;
  }
  testWidgets(description, (tester) async {
    _live.clear();
    A11yAnnouncer.reset();
    final handle = tester.ensureSemantics();
    try {
      await body(tester);
    } finally {
      for (final h in _live) {
        h.container.read(toastControllerProvider).clear();
      }
      _live.clear();
      A11yAnnouncer.reset();
      handle.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    }
  });
}

/// Pumps the Events page on a phone-sized surface with the toast host the app
/// mounts above its navigator. [platform] picks the date pickers.
Future<void> _pump(
  WidgetTester tester,
  HomeHarness h, {
  TargetPlatform platform = TargetPlatform.android,
  double textScale = 1.0,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final toasts = _toasts(h);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: h.container,
      child: MaterialApp(
        theme: AppTheme.light.copyWith(platform: platform),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) =>
            ToastHost(controller: toasts, child: child!),
        home: const NowRefresher(child: EventsPage()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Opens the create editor from the "+" button.
Future<void> _openCreate(WidgetTester tester, HomeHarness h) async {
  await tester.tap(find.byIcon(AppIcons.add.regular));
  await tester.pumpAndSettle();
  expect(find.byType(EventEditorSheet), findsOneWidget);
}

/// Opens the edit editor of [title] through its detail sheet.
Future<void> _openEdit(WidgetTester tester, HomeHarness h, String title) async {
  await tester.tap(
    find.ancestor(of: find.text(title), matching: find.byType(EventRow)).first,
  );
  await tester.pumpAndSettle();
  await _tapButton(tester, 'Edit');
  expect(find.byType(EventEditorSheet), findsOneWidget);
}

/// Closes the detail sheet by tapping the scrim above it.
Future<void> _dismissDetail(WidgetTester tester) async {
  await tester.tapAt(const Offset(195, 8));
  await tester.pumpAndSettle();
}

Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is AppButton && w.label == label);

Future<void> _tapButton(WidgetTester tester, String label) async {
  await tester.ensureVisible(_button(label).last);
  await tester.tap(_button(label).last);
  await tester.pumpAndSettle();
}

Finder get _editor => find.byType(EventEditorSheet);

Finder _inEditor(Finder f) => find.descendant(of: _editor, matching: f);

Finder get _titleField => find.byType(TextField).at(0);

Finder get _locationField => find.byType(TextField).at(1);

Future<void> _enterTitle(WidgetTester tester, String text) async {
  await tester.enterText(_titleField, text);
  await tester.pump();
}

bool _saveEnabled(WidgetTester tester) =>
    tester.widget<AppButton>(_button('Save')).onPressed != null;

SemanticsData _data(WidgetTester tester, Finder finder) =>
    tester.getSemantics(finder).getSemanticsData();

/// A date or time chip by its spoken label ("Start date, Sun, Nov 15").
Finder _chip(Pattern label) => find.bySemanticsLabel(label);

Future<void> _tapChip(WidgetTester tester, String label) async {
  await tester.ensureVisible(_chip(label).first);
  await tester.tap(_chip(label).first);
  await tester.pumpAndSettle();
}

/// True when the primary focus sits inside the chip named [label].
bool _focusIsOnChip(String label) {
  final context = FocusManager.instance.primaryFocus?.context;
  if (context == null) return false;
  var found = false;
  context.visitAncestorElements((element) {
    final widget = element.widget;
    if (widget is Semantics && widget.properties.label == label) {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

/// Moves the Cupertino picker to [value] and taps its Done.
Future<void> _cupertinoDone(WidgetTester tester, DateTime value) async {
  tester
      .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
      .onDateTimeChanged(value);
  await tester.pump();
  await tester.tap(_button('Done'));
  await tester.pumpAndSettle();
}

/// Surface for the text scale 2.0 tests: the test font (Ahem) is about twice
/// as wide as the real fonts, so Cancel and Save at 2.0 need more than 390 dp
/// to stay on one row; with a real font they fit a 390 dp phone.
const Size _largeTextSize = Size(480, 844);

CalendarEvent _byId(HomeHarness h, String id) =>
    h.events.events.firstWhere((e) => e.id == id);

CalendarEvent _byTitle(HomeHarness h, String title) =>
    h.events.events.firstWhere((e) => e.title == title);

Future<void> _checkGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

/// Creates an event through the UI: title, optional location, optional
/// destination name, optional mode label, then Save.
Future<void> _createViaUi(
  WidgetTester tester,
  HomeHarness h, {
  required String title,
  String? location,
  String? destination,
  String? mode,
}) async {
  await _openCreate(tester, h);
  await _enterTitle(tester, title);
  if (location != null) {
    await tester.enterText(_locationField, location);
    await tester.pump();
  }
  if (destination != null) {
    await tester.ensureVisible(find.bySemanticsLabel(RegExp('^Calendar, ')));
    await tester.tap(find.bySemanticsLabel(RegExp('^Calendar, ')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(destination).last);
    await tester.pumpAndSettle();
  }
  if (mode != null) {
    await tester.ensureVisible(_inEditor(find.text(mode)));
    await tester.tap(_inEditor(find.text(mode)), warnIfMissed: false);
    await tester.pumpAndSettle();
  }
  await _tapButton(tester, 'Save');
}

void main() {
  // ---------------------------------------------------------------------
  group('V-EV-11: no all-day toggle, no Notes', () {
    _widgets('V-EV-11: the create editor has no All day toggle and no Notes '
        'field', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);

      expect(_inEditor(find.byType(Switch)), findsNothing);
      expect(_inEditor(find.byType(CupertinoSwitch)), findsNothing);
      expect(_inEditor(find.byType(AppSwitch)), findsNothing);
      expect(_inEditor(find.textContaining('All day')), findsNothing);
      expect(_inEditor(find.textContaining('Notes')), findsNothing);
      // Title and Location are the only editable fields of a new event.
      expect(_inEditor(find.byType(TextField)), findsNWidgets(2));
    });

    _widgets('V-EV-11/R17: an existing all-day event shows date-only chips, '
        'no toggle, and stays all-day with the same dates when saved', (
      tester,
    ) async {
      final h = _harness(events: [writableAllDayEvent]);
      await _pump(tester, h);
      await _openEdit(tester, h, 'Writable All Day');

      expect(_inEditor(find.byType(Switch)), findsNothing);
      expect(_inEditor(find.byType(AppSwitch)), findsNothing);
      // Start and the last day covered (inclusive end, stored exclusive).
      expect(_chip('Start date, Mon, Nov 23'), findsOneWidget);
      expect(_chip('End date, Mon, Nov 23'), findsOneWidget);
      expect(_chip(RegExp(r'^(Start|End) time')), findsNothing);
      expect(_inEditor(find.textContaining('12:00 AM')), findsNothing);

      await _tapButton(tester, 'Save');
      final saved = _byId(h, 'writable-all-day');
      expect(saved.isAllDay, isTrue);
      expect(saved.startsAt, writableAllDayEvent.startsAt);
      expect(saved.endsAt, writableAllDayEvent.endsAt);
    });

    test('R16: all-day events use local start dates and exclusive end '
        'dates', () {
      final h = _harness(events: [writableAllDayEvent]);
      final event = _byId(h, 'writable-all-day');
      expect(event.isAllDay, isTrue);
      expect(event.startsAt, fixtureDay(8));
      expect(event.endsAt, fixtureDay(9));
      expect(event.startsAt.isUtc, isFalse);
      expect(event.endsAt.isUtc, isFalse);
      expect(h.events.formatTimeRange(event), 'All day');
    });

    _widgets('R17: all-day date pickers are date-only and a start moved past '
        'the end keeps whole days', (tester) async {
      final h = _harness(events: [writableAllDayEvent]);
      await _pump(tester, h, platform: TargetPlatform.iOS);
      await _openEdit(tester, h, 'Writable All Day');

      await _tapChip(tester, 'Start date, Mon, Nov 23');
      final picker = tester.widget<CupertinoDatePicker>(
        find.byType(CupertinoDatePicker),
      );
      expect(picker.mode, CupertinoDatePickerMode.date);
      await _cupertinoDone(tester, DateTime(2026, 11, 26, 13, 0));

      // The one-day span is kept: the last day covered is the new start day.
      expect(_chip('Start date, Thu, Nov 26'), findsOneWidget);
      expect(_chip('End date, Thu, Nov 26'), findsOneWidget);

      await _tapButton(tester, 'Save');
      final saved = _byId(h, 'writable-all-day');
      expect(saved.isAllDay, isTrue);
      expect(saved.startsAt, DateTime(2026, 11, 26));
      expect(saved.endsAt, DateTime(2026, 11, 27));
    });

    _widgets('R17/R32: picking an all-day start on the stored end moves the '
        'end to start + 1 day, never zero days', (tester) async {
      final h = _harness(events: [writableAllDayEvent]);
      await _pump(tester, h, platform: TargetPlatform.iOS);
      await _openEdit(tester, h, 'Writable All Day');

      // Nov 24 is the stored (exclusive) end of the Nov 23 event.
      await _tapChip(tester, 'Start date, Mon, Nov 23');
      await _cupertinoDone(tester, DateTime(2026, 11, 24));
      expect(_chip('Start date, Tue, Nov 24'), findsOneWidget);
      expect(_chip('End date, Tue, Nov 24'), findsOneWidget);

      await _tapButton(tester, 'Save');
      final saved = _byId(h, 'writable-all-day');
      expect(saved.startsAt, DateTime(2026, 11, 24));
      expect(saved.endsAt, DateTime(2026, 11, 25));
    });

    _widgets('R17/R32: picking an all-day start past the end keeps a '
        'multi-day span', (tester) async {
      final threeDay = fixtureEvent(
        id: 'three-day',
        title: 'Three Day',
        startsAt: fixtureDay(8),
        endsAt: fixtureDay(11),
        isAllDay: true,
      );
      final h = _harness(events: [threeDay]);
      await _pump(tester, h, platform: TargetPlatform.iOS);
      await _openEdit(tester, h, 'Three Day');
      expect(_chip('Start date, Mon, Nov 23'), findsOneWidget);
      expect(_chip('End date, Wed, Nov 25'), findsOneWidget);

      await _tapChip(tester, 'Start date, Mon, Nov 23');
      await _cupertinoDone(tester, DateTime(2026, 11, 26));
      expect(_chip('Start date, Thu, Nov 26'), findsOneWidget);
      expect(_chip('End date, Sat, Nov 28'), findsOneWidget);

      await _tapButton(tester, 'Save');
      final saved = _byId(h, 'three-day');
      expect(saved.startsAt, DateTime(2026, 11, 26));
      expect(saved.endsAt, DateTime(2026, 11, 29));
    });

    _widgets('R17: the all-day end picker starts on the last day, cannot go '
        'before the start, and saves an exclusive end', (tester) async {
      final h = _harness(events: [writableAllDayEvent]);
      await _pump(tester, h, platform: TargetPlatform.iOS);
      await _openEdit(tester, h, 'Writable All Day');

      await _tapChip(tester, 'End date, Mon, Nov 23');
      final picker = tester.widget<CupertinoDatePicker>(
        find.byType(CupertinoDatePicker),
      );
      expect(picker.mode, CupertinoDatePickerMode.date);
      expect(picker.initialDateTime, DateTime(2026, 11, 23));
      expect(picker.minimumDate, DateTime(2026, 11, 23));
      await _cupertinoDone(tester, DateTime(2026, 11, 25));
      expect(_chip('Start date, Mon, Nov 23'), findsOneWidget);
      expect(_chip('End date, Wed, Nov 25'), findsOneWidget);

      await _tapButton(tester, 'Save');
      final saved = _byId(h, 'writable-all-day');
      expect(saved.startsAt, DateTime(2026, 11, 23));
      expect(saved.endsAt, DateTime(2026, 11, 26));
    });

    _widgets('R17/R32: an all-day last day before the start moves the start '
        'to that day', (tester) async {
      final h = _harness(events: [writableAllDayEvent]);
      await _pump(tester, h, platform: TargetPlatform.iOS);
      await _openEdit(tester, h, 'Writable All Day');

      await _tapChip(tester, 'End date, Mon, Nov 23');
      // Bypasses the picker's minimum date, as a defensive check.
      await _cupertinoDone(tester, DateTime(2026, 11, 21));
      expect(_chip('Start date, Sat, Nov 21'), findsOneWidget);
      expect(_chip('End date, Sat, Nov 21'), findsOneWidget);

      await _tapButton(tester, 'Save');
      final saved = _byId(h, 'writable-all-day');
      expect(saved.startsAt, DateTime(2026, 11, 21));
      expect(saved.endsAt, DateTime(2026, 11, 22));
    });

    _widgets('R17/R31: saving an all-day event whose end equals or precedes '
        'its start ends it the next day at midnight', (tester) async {
      final zero = fixtureEvent(
        id: 'zero-day',
        title: 'Zero Day',
        startsAt: fixtureDay(8),
        endsAt: fixtureDay(8),
        isAllDay: true,
      );
      final backwards = fixtureEvent(
        id: 'backwards',
        title: 'Backwards All Day',
        startsAt: fixtureDay(8),
        endsAt: fixtureDay(7),
        isAllDay: true,
      );
      final h = _harness(events: [zero, backwards]);
      await _pump(tester, h);

      await _openEdit(tester, h, 'Zero Day');
      // The last day shown is never before the start day.
      expect(_chip('End date, Mon, Nov 23'), findsOneWidget);
      await _tapButton(tester, 'Save');
      expect(_byId(h, 'zero-day').endsAt, fixtureDay(9));
      await _dismissDetail(tester);

      await _openEdit(tester, h, 'Backwards All Day');
      await _tapButton(tester, 'Save');
      final saved = _byId(h, 'backwards');
      expect(saved.startsAt, fixtureDay(8));
      expect(saved.endsAt, fixtureDay(9));
    });
  });

  // ---------------------------------------------------------------------
  group('V-EV-12: Save needs a title', () {
    _widgets('V-EV-12/R29: Save is disabled until the trimmed title is '
        'non-empty, with no error text', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);

      expect(_saveEnabled(tester), isFalse);
      // A tap does nothing, and no inline error appears.
      await tester.tap(_button('Save'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(_editor, findsOneWidget);
      expect(find.textContaining('required'), findsNothing);
      expect(find.textContaining('Event title is required'), findsNothing);
      expect(h.events.events, isEmpty);

      await _enterTitle(tester, '   ');
      expect(_saveEnabled(tester), isFalse, reason: 'blank is not a title');

      await _enterTitle(tester, 'a');
      expect(_saveEnabled(tester), isTrue);

      await _enterTitle(tester, '');
      expect(_saveEnabled(tester), isFalse);
      expect(find.textContaining('Event title is required'), findsNothing);
    });

    _widgets('V-EV-12: the Title label shows "Required" and a disabled Save '
        'speaks "Add a title to save"', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);

      expect(_inEditor(find.text('Required')), findsOneWidget);
      final save = _data(tester, _button('Save'));
      expect(save.flagsCollection.isEnabled.name, 'isFalse');
      expect(save.hint, 'Add a title to save');

      await _enterTitle(tester, 'Lunch');
      final enabled = _data(tester, _button('Save'));
      expect(enabled.flagsCollection.isEnabled.name, 'isTrue');
      expect(enabled.hint, isEmpty);
    });

    _widgets('V-EV-12/R30: the title is stored trimmed', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _createViaUi(tester, h, title: '  Lunch  ');

      expect(_editor, findsNothing);
      expect(h.events.events.single.title, 'Lunch');
    });

    _widgets('R30: the location is stored null when blank and trimmed '
        'otherwise', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _createViaUi(tester, h, title: 'Blank', location: '   ');
      await _createViaUi(tester, h, title: 'Real', location: ' 12 Elm St ');
      await _createViaUi(tester, h, title: 'None');

      expect(_byTitle(h, 'Blank').location, isNull);
      expect(_byTitle(h, 'Real').location, '12 Elm St');
      expect(_byTitle(h, 'None').location, isNull);
    });
  });

  // ---------------------------------------------------------------------
  group('V-EV-13: end before start is fixed silently', () {
    _widgets('V-EV-13/R31: saving moves an end before the start to start + '
        '45 min; an equal start and end is allowed; no message', (
      tester,
    ) async {
      final h = _harness(events: [endBeforeStartEvent, zeroDurationEvent]);
      await _pump(tester, h);

      await _openEdit(tester, h, 'End Before Start');
      expect(find.textContaining('must be after'), findsNothing);
      await _tapButton(tester, 'Save');
      expect(
        _byId(h, 'end-before-start').endsAt,
        endBeforeStartEvent.startsAt.add(const Duration(minutes: 45)),
      );
      expect(find.textContaining('must be after'), findsNothing);
      await _dismissDetail(tester);

      await _openEdit(tester, h, 'Zero Duration');
      await _tapButton(tester, 'Save');
      final zero = _byId(h, 'zero-duration');
      expect(zero.endsAt, zero.startsAt);
    });

    _widgets('V-EV-13/R32: Done applies the picked time with start/end '
        'coupling and the event changes only on Save', (tester) async {
      final h = _harness(events: [locatedEvent]);
      await _pump(tester, h, platform: TargetPlatform.iOS);
      await _openEdit(tester, h, 'Located Event');
      expect(_chip('Start time, 10:00 AM'), findsOneWidget);
      expect(_chip('End time, 11:00 AM'), findsOneWidget);

      // Start moved past the end: the end keeps the previous 1 hour.
      await _tapChip(tester, 'Start time, 10:00 AM');
      tester
          .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
          .onDateTimeChanged(DateTime(2000, 1, 1, 12, 0));
      await tester.pump();
      // Still a draft in the picker: the chip is unchanged.
      expect(_chip('Start time, 10:00 AM'), findsOneWidget);
      await tester.tap(_button('Done'));
      await tester.pumpAndSettle();
      expect(_chip('Start time, 12:00 PM'), findsOneWidget);
      expect(_chip('End time, 1:00 PM'), findsOneWidget);
      // Not saved yet.
      expect(_byId(h, 'located').startsAt, locatedEvent.startsAt);

      // End moved before the start: the start becomes end - 45 minutes.
      await _tapChip(tester, 'End time, 1:00 PM');
      await _cupertinoDone(tester, DateTime(2000, 1, 1, 11, 0));
      expect(_chip('Start time, 10:15 AM'), findsOneWidget);
      expect(_chip('End time, 11:00 AM'), findsOneWidget);

      await _tapButton(tester, 'Save');
      final saved = _byId(h, 'located');
      expect(saved.startsAt, DateTime(2026, 11, 22, 10, 15).toUtc());
      expect(saved.endsAt, DateTime(2026, 11, 22, 11, 0).toUtc());
      expect(find.textContaining('must be after'), findsNothing);
    });
  });

  // ---------------------------------------------------------------------
  group('V-EV-14: chips and native pickers', () {
    _widgets('V-EV-14/R27: a new event starts at the next whole hour of now '
        'and lasts 45 minutes; the chips read "Start date, ..." and '
        '"Start time, ..."', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);

      expect(_chip('Start date, Sun, Nov 15'), findsOneWidget);
      expect(_chip('Start time, 10:00 AM'), findsOneWidget);
      expect(_chip('End date, Sun, Nov 15'), findsOneWidget);
      expect(_chip('End time, 10:45 AM'), findsOneWidget);
      // The visible text is the chip's own value.
      expect(_inEditor(find.text('10:00 AM')), findsOneWidget);
      expect(_inEditor(find.text('10:45 AM')), findsOneWidget);
    });

    _widgets('R27: 23:30 rolls the default start over to the next day at '
        '00:00', (tester) async {
      final h = HomeHarness(
        events: const [],
        now: DateTime(2026, 11, 15, 23, 30),
      );
      _live.add(h);
      await _pump(tester, h);
      await _openCreate(tester, h);

      expect(_chip('Start date, Mon, Nov 16'), findsOneWidget);
      expect(_chip('Start time, 12:00 AM'), findsOneWidget);
      expect(_chip('End time, 12:45 AM'), findsOneWidget);
    });

    _widgets('R14: the chips and the pickers use the 24-hour setting', (
      tester,
    ) async {
      final h = _harness(
        events: const [],
        configure: (s) => s.setUse24HourTime(true),
      );
      await _pump(tester, h, platform: TargetPlatform.iOS);
      await _openCreate(tester, h);

      expect(_chip('Start time, 10:00'), findsOneWidget);
      expect(_chip('End time, 10:45'), findsOneWidget);
      await _tapChip(tester, 'End time, 10:45');
      final picker = tester.widget<CupertinoDatePicker>(
        find.byType(CupertinoDatePicker),
      );
      expect(picker.mode, CupertinoDatePickerMode.time);
      expect(picker.use24hFormat, isTrue);
    });

    _widgets('R14: with the 12-hour setting the time picker is 12-hour', (
      tester,
    ) async {
      final h = _harness(events: const []);
      await _pump(tester, h, platform: TargetPlatform.iOS);
      await _openCreate(tester, h);

      await _tapChip(tester, 'Start time, 10:00 AM');
      expect(
        tester
            .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
            .use24hFormat,
        isFalse,
      );
    });

    for (final platform in [TargetPlatform.iOS, TargetPlatform.macOS]) {
      _widgets('V-EV-14: on ${platform.name} the chips open a '
          'CupertinoDatePicker with Cancel and Done (date, then time)', (
        tester,
      ) async {
        final h = _harness(events: const []);
        await _pump(tester, h, platform: platform);
        await _openCreate(tester, h);

        await _tapChip(tester, 'Start date, Sun, Nov 15');
        var picker = tester.widget<CupertinoDatePicker>(
          find.byType(CupertinoDatePicker),
        );
        expect(picker.mode, CupertinoDatePickerMode.date);
        expect(find.byType(DatePickerDialog), findsNothing);
        for (final label in ['Done', 'Cancel']) {
          expect(_button(label), findsWidgets, reason: label);
        }
        await tester.tap(_button('Cancel').last);
        await tester.pumpAndSettle();
        expect(find.byType(CupertinoDatePicker), findsNothing);

        await _tapChip(tester, 'End time, 10:45 AM');
        picker = tester.widget<CupertinoDatePicker>(
          find.byType(CupertinoDatePicker),
        );
        expect(picker.mode, CupertinoDatePickerMode.time);
        expect(find.byType(TimePickerDialog), findsNothing);
      });
    }

    _widgets('V-EV-14: the picker\'s Cancel and Done are 48 dp high', (
      tester,
    ) async {
      final h = _harness(events: const []);
      await _pump(tester, h, platform: TargetPlatform.iOS);
      await _openCreate(tester, h);
      await _tapChip(tester, 'Start date, Sun, Nov 15');

      for (final label in ['Done']) {
        expect(
          tester.getSize(_button(label)).height,
          greaterThanOrEqualTo(48),
          reason: label,
        );
      }
      expect(
        tester.getSize(_button('Cancel').last).height,
        greaterThanOrEqualTo(48),
      );
    });

    _widgets('V-EV-14/R32: on iOS Done commits the picked value to the chip, '
        'Cancel reverts that picker session, and focus returns to the chip', (
      tester,
    ) async {
      final h = _harness(events: const []);
      await _pump(tester, h, platform: TargetPlatform.iOS);
      await _openCreate(tester, h);

      // Cancel: the picked value is dropped.
      await _tapChip(tester, 'Start time, 10:00 AM');
      tester
          .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
          .onDateTimeChanged(DateTime(2000, 1, 1, 11, 0));
      await tester.pump();
      await tester.tap(_button('Cancel').last);
      await tester.pumpAndSettle();
      expect(_chip('Start time, 10:00 AM'), findsOneWidget);
      expect(_chip('End time, 10:45 AM'), findsOneWidget);
      expect(_focusIsOnChip('Start time, 10:00 AM'), isTrue);

      // Done: the chip takes the value and the end follows (R32).
      await _tapChip(tester, 'Start time, 10:00 AM');
      await _cupertinoDone(tester, DateTime(2000, 1, 1, 11, 0));
      expect(_chip('Start time, 11:00 AM'), findsOneWidget);
      expect(_chip('End time, 11:45 AM'), findsOneWidget);
      expect(_focusIsOnChip('Start time, 11:00 AM'), isTrue);
      // Nothing is saved until Save.
      expect(h.events.events, isEmpty);
    });

    _widgets('V-EV-14: on iOS a date pick changes only the day and keeps the '
        'time', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h, platform: TargetPlatform.iOS);
      await _openCreate(tester, h);

      await _tapChip(tester, 'Start date, Sun, Nov 15');
      await _cupertinoDone(tester, DateTime(2026, 11, 20, 3, 33));

      expect(_chip('Start date, Fri, Nov 20'), findsOneWidget);
      expect(_chip('Start time, 10:00 AM'), findsOneWidget);
      expect(_chip('End date, Fri, Nov 20'), findsOneWidget);
      expect(_chip('End time, 10:45 AM'), findsOneWidget);
    });

    _widgets('R32: Cancel in the editor discards applied picker changes', (
      tester,
    ) async {
      final h = _harness(events: [locatedEvent]);
      await _pump(tester, h, platform: TargetPlatform.iOS);
      await _openEdit(tester, h, 'Located Event');
      await _tapChip(tester, 'Start time, 10:00 AM');
      await _cupertinoDone(tester, DateTime(2000, 1, 1, 12, 0));

      await _tapButton(tester, 'Cancel');
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(_button('Discard'));
      await tester.pumpAndSettle();

      expect(_editor, findsNothing);
      expect(_byId(h, 'located'), locatedEvent);
    });

    _widgets('V-EV-14: on Android the date chip opens the Material date '
        'picker; OK commits the day, Cancel keeps it', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);

      await _tapChip(tester, 'Start date, Sun, Nov 15');
      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(find.byType(CupertinoDatePicker), findsNothing);
      await tester.tap(find.text('20'));
      await tester.pump();
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsNothing);
      expect(_chip('Start date, Sun, Nov 15'), findsOneWidget);
      expect(_focusIsOnChip('Start date, Sun, Nov 15'), isTrue);

      await _tapChip(tester, 'Start date, Sun, Nov 15');
      await tester.tap(find.text('20'));
      await tester.pump();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(_chip('Start date, Fri, Nov 20'), findsOneWidget);
      // The end follows the start (R32); the times are unchanged.
      expect(_chip('End date, Fri, Nov 20'), findsOneWidget);
      expect(_chip('Start time, 10:00 AM'), findsOneWidget);
      expect(h.events.events, isEmpty, reason: 'nothing saved until Save');
    });

    _widgets('V-EV-14: on Android the time chip opens the Material time '
        'picker; keyboard entry and OK commit the time, Cancel keeps it', (
      tester,
    ) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);

      await _tapChip(tester, 'Start time, 10:00 AM');
      expect(find.byType(TimePickerDialog), findsOneWidget);
      expect(find.byType(CupertinoDatePicker), findsNothing);
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      expect(_chip('Start time, 10:00 AM'), findsOneWidget);
      expect(_focusIsOnChip('Start time, 10:00 AM'), isTrue);

      await _tapChip(tester, 'Start time, 10:00 AM');
      // Keyboard entry is supported (V-EV-14).
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(TimePickerDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.at(0), '11');
      await tester.pump();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(_chip('Start time, 11:00 AM'), findsOneWidget);
      expect(_chip('End time, 11:45 AM'), findsOneWidget);
      expect(h.events.events, isEmpty, reason: 'nothing saved until Save');
    });

    _widgets('V-EV-14: the chips have a 48 dp hit area and sit on the same '
        'row as their label, then stack under it at large text', (
      tester,
    ) async {
      final h = _harness(events: const []);
      await _pump(tester, h, size: const Size(800, 844));
      await _openCreate(tester, h);

      for (final label in [
        'Start date, Sun, Nov 15',
        'Start time, 10:00 AM',
        'End date, Sun, Nov 15',
        'End time, 10:45 AM',
      ]) {
        expect(
          tester.getSize(_chip(label).first).height,
          greaterThanOrEqualTo(48),
          reason: label,
        );
      }
      final starts = tester.getRect(_inEditor(find.text('Starts')));
      final chip = tester.getRect(_chip('Start date, Sun, Nov 15').first);
      expect(
        (chip.center.dy - starts.center.dy).abs(),
        lessThan(24),
        reason: 'same row at scale 1.0',
      );
    });

    _widgets('V-EV-14: at text scale 2.0 the chips stack under their label', (
      tester,
    ) async {
      final h = _harness(events: const []);
      await _pump(tester, h, textScale: 2.0, size: _largeTextSize);
      await _openCreate(tester, h);

      final starts = tester.getRect(_inEditor(find.text('Starts')));
      final chip = tester.getRect(_chip('Start date, Sun, Nov 15').first);
      expect(chip.top, greaterThanOrEqualTo(starts.bottom - 1));
      expect(tester.takeException(), isNull);
    });
  });

  // ---------------------------------------------------------------------
  group('V-EV-15: calendar field', () {
    _widgets('V-EV-15/R33: on create the field lists the writable calendars '
        'with their color dot, the primary first, then the group', (
      tester,
    ) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);

      // The selected destination is the first (primary).
      final field = find.bySemanticsLabel('Calendar, Primary');
      expect(field, findsOneWidget);
      await tester.ensureVisible(field);
      await tester.tap(field);
      await tester.pumpAndSettle();

      expect(find.byType(ColorDot), findsWidgets);
      final names = ['Primary', 'Family', 'Family Care'];
      final tops = [
        for (final n in names) tester.getTopLeft(find.text(n).last).dy,
      ];
      expect(tops, [...tops]..sort(), reason: 'primary first, group last');
      // The group destination is tagged.
      expect(find.text('Group'), findsOneWidget);
      // Choosing one changes the field.
      await tester.tap(find.text('Family').last);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Calendar, Family'), findsOneWidget);
    });

    test('R33: destinations are the primary and extra writable calendars '
        'then the group; the group id follows the assisted group', () async {
      final h = _harness(events: const []);
      await h.ready();
      h.settings.toggleExtraCalendar('google_family', enabled: false);
      var d = h.events.writableDestinations;
      expect(d.map((e) => e.id), ['google_primary', 'group_family_care']);
      expect(d.last.isGroup, isTrue);
      expect(d.last.name, 'Family Care');

      h.settings.setAssistedGroupId('group-42');
      d = h.events.writableDestinations;
      expect(d.last.id, 'group-42');
    });

    test('R33: the Apple source lists the primary (Personal) before the '
        'extras (Work)', () async {
      final h = _harness(events: const []);
      await h.ready();
      h.settings.setActiveSource(CalendarSource.apple);
      final d = h.events.writableDestinations;
      expect(d.map((e) => e.name), ['Personal', 'Work', 'Family Care']);
      expect(d.map((e) => e.isGroup), [false, false, true]);
    });

    _widgets('V-EV-15/R34: on edit the field is read-only (no caret) and '
        'shows the event\'s own calendar', (tester) async {
      final h = _harness();
      await _pump(tester, h);
      await _openEdit(tester, h, 'Dentist Appointment');

      final calendar = tester.widget<TextField>(find.byType(TextField).at(2));
      expect(calendar.readOnly, isTrue);
      expect(calendar.controller!.text, 'Personal');
      // Tapping it opens no picker.
      await tester.ensureVisible(find.byType(TextField).at(2));
      await tester.tap(find.byType(TextField).at(2), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(SheetWithActions), findsNothing);
      expect(find.text('Family Care'), findsNothing);
    });

    _widgets('R34: an event keeps its own calendar and only that one is '
        'offered (group event, other calendar, unlisted calendar)', (
      tester,
    ) async {
      final family = fixtureEvent(
        id: 'family',
        title: 'Family Event',
        startsAt: fixtureDay(1, 10, 0),
        endsAt: fixtureDay(1, 11, 0),
        calendarId: 'google_family',
        calendarName: 'Family',
      );
      final unlisted = fixtureEvent(
        id: 'unlisted',
        title: 'Unlisted Event',
        startsAt: fixtureDay(2, 10, 0),
        endsAt: fixtureDay(2, 11, 0),
        calendarId: 'google_holidays',
        calendarName: 'Holidays',
      );
      final h = _harness(
        events: [groupLocatedEvent, family, unlisted],
        configure: (s) =>
            s.toggleExtraCalendar('google_holidays', enabled: true),
      );
      await _pump(tester, h);

      Future<void> expectCalendar(String row, String name) async {
        await _openEdit(tester, h, row);
        expect(
          tester
              .widget<TextField>(find.byType(TextField).at(2))
              .controller!
              .text,
          name,
          reason: row,
        );
        await _tapButton(tester, 'Cancel');
        expect(_editor, findsNothing, reason: row);
        await _dismissDetail(tester);
        expect(find.byType(EventDetailSheet), findsNothing, reason: row);
      }

      await expectCalendar('Group Located', 'Family Care');
      await expectCalendar('Family Event', 'Family');
      await expectCalendar('Unlisted Event', 'Holidays');
    });

    _widgets('R35: a new event gets the id its provider assigns (calendar) '
        'or one generated in the app (group), is writable, and takes its '
        'destination\'s color and group', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);

      await _createViaUi(tester, h, title: 'Plain');
      var e = _byTitle(h, 'Plain');
      expect(e.id, startsWith('demo-google-'));
      expect(e.isWritable, isTrue);
      expect(e.calendarId, 'google_primary');
      expect(e.calendarName, 'Primary');
      expect(e.colorValue, 0xFF2563EB);
      expect(e.groupName, isNull);
      expect(e.travelModeOverride, isNull);

      await _createViaUi(
        tester,
        h,
        title: 'Family cal',
        location: '5 Elm St',
        destination: 'Family',
        mode: 'Walk',
      );
      e = _byTitle(h, 'Family cal');
      expect(e.id, startsWith('demo-google-'));
      expect(e.calendarId, 'google_family');
      expect(e.colorValue, 0xFF8B5CF6);
      expect(e.travelModeOverride, TravelMode.walking);
      expect(e.groupName, isNull);

      await _createViaUi(
        tester,
        h,
        title: 'Group ev',
        location: '5 Elm St',
        destination: 'Family Care',
      );
      e = _byTitle(h, 'Group ev');
      // A group event stays local, with an id generated in the app.
      expect(e.id, startsWith('event-'));
      expect(e.calendarId, 'group_family_care');
      expect(e.groupName, 'Family Care');
      expect(e.colorValue, 0xFF0D9488);
    });

    _widgets('R36: editing keeps the id, all-day flag, writability and '
        'destination; events never move calendars', (tester) async {
      final h = _harness(events: [groupLocatedEvent]);
      await _pump(tester, h);

      await _openEdit(tester, h, 'Group Located');
      await _enterTitle(tester, 'Renamed');
      await _tapButton(tester, 'Save');
      var e = _byId(h, 'group-located');
      expect(e.title, 'Renamed');
      expect(e.id, 'group-located');
      expect(e.isAllDay, isFalse);
      expect(e.isWritable, isTrue);
      expect(e.groupName, 'Family Care');
      expect(e.calendarId, 'group_family_care');

      // The editor returns to the updated detail; edit again unchanged.
      expect(find.byType(EventDetailSheet), findsOneWidget);
      await _tapButton(tester, 'Edit');
      expect(
        tester.widget<TextField>(find.byType(TextField).at(2)).controller!.text,
        'Family Care',
      );
      await _tapButton(tester, 'Save');
      e = _byId(h, 'group-located');
      expect(e.groupName, 'Family Care');
      expect(e.calendarId, 'group_family_care');

      // updateEvent with an unknown id changes nothing and fails.
      final result = await h.events.updateEvent(
        groupLocatedEvent.copyWith(id: 'unknown'),
      );
      expect(result, isA<Err<CalendarEvent, AppFailure>>());
      expect(h.events.events.where((x) => x.id == 'unknown'), isEmpty);
    });

    _widgets('B14-T6: editing the title keeps the coordinates; retyping the '
        'same place keeps them; a new location text clears them', (
      tester,
    ) async {
      final coords = fixtureEvent(
        id: 'coords',
        title: 'Coords Event',
        location: '123 Main St',
        startsAt: fixtureDay(6, 10, 0),
        endsAt: fixtureDay(6, 11, 0),
        latitude: 41.9,
        longitude: 12.5,
      );
      final h = _harness(events: [coords]);
      await _pump(tester, h);

      // (a) Title only: the coordinates are kept.
      await _openEdit(tester, h, 'Coords Event');
      await _enterTitle(tester, 'Coords Renamed');
      await _tapButton(tester, 'Save');
      var saved = _byId(h, 'coords');
      expect(saved.title, 'Coords Renamed');
      expect(saved.latitude, 41.9);
      expect(saved.longitude, 12.5);

      // (c) The same place, typed again with only whitespace changed: kept.
      expect(find.byType(EventDetailSheet), findsOneWidget);
      await _tapButton(tester, 'Edit');
      await tester.enterText(_locationField, '  123 Main St ');
      await tester.pump();
      await _tapButton(tester, 'Save');
      saved = _byId(h, 'coords');
      expect(saved.latitude, 41.9);
      expect(saved.longitude, 12.5);

      // (b) A different place: the old coordinates are cleared.
      expect(find.byType(EventDetailSheet), findsOneWidget);
      await _tapButton(tester, 'Edit');
      await tester.enterText(_locationField, '9 Oak Ave');
      await tester.pump();
      await _tapButton(tester, 'Save');
      saved = _byId(h, 'coords');
      expect(saved.latitude, isNull);
      expect(saved.longitude, isNull);
      expect(saved.location, '9 Oak Ave');
      expect(saved.etaDestination, '9 Oak Ave');
    });

    _widgets('R40: a group-destination event is a local tag kept in the '
        'events state', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _createViaUi(
        tester,
        h,
        title: 'Shared',
        destination: 'Family Care',
      );

      final e = _byTitle(h, 'Shared');
      expect(e.groupName, 'Family Care');
      expect(e.calendarId, 'group_family_care');
      expect(find.text('Group'), findsOneWidget);
    });

    _widgets('R42: timed starts and ends are stored as UTC instants', (
      tester,
    ) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _createViaUi(tester, h, title: 'Utc check');

      final e = _byTitle(h, 'Utc check');
      expect(e.startsAt.isUtc, isTrue);
      expect(e.endsAt.isUtc, isTrue);
      expect(e.startsAt, DateTime(2026, 11, 15, 10).toUtc());
      expect(e.endsAt, DateTime(2026, 11, 15, 10, 45).toUtc());
    });
  });

  // ---------------------------------------------------------------------
  group('V-EV-16: location suggestions', () {
    _widgets('V-EV-16/R41: from 2 characters, saved places come first, then '
        'provider suggestions, de-duplicated; choosing one fills only the '
        'location text', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);

      await tester.enterText(_locationField, 'o');
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SuggestionRow), findsNothing);

      await tester.enterText(_locationField, 'Oak');
      await tester.pump();
      // The saved address matches at once; provider suggestions follow the
      // 300 ms debounce (P-R52).
      expect(find.text('450 Oak Ave'), findsOneWidget);
      expect(find.text('450 Oak Ave, Boston, MA'), findsNothing);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(find.text('450 Oak Ave'), findsOneWidget);
      expect(find.text('450 Oak Ave, Boston, MA'), findsOneWidget);
      expect(
        find.byType(SuggestionRow).evaluate().length,
        lessThanOrEqualTo(4),
      );

      final titleBefore = tester
          .widget<TextField>(_titleField)
          .controller!
          .text;
      await tester.tap(find.text('450 Oak Ave, Boston, MA'));
      await tester.pump();
      expect(
        tester.widget<TextField>(_locationField).controller!.text,
        '450 Oak Ave, Boston, MA',
      );
      expect(
        tester.widget<TextField>(_titleField).controller!.text,
        titleBefore,
        reason: 'only the location text changes',
      );
      expect(find.byType(SuggestionRow), findsNothing);
      // Let the suggestion timers end.
      await tester.pump(const Duration(seconds: 2));
    });

    _widgets('V-EV-16: saved-place suggestions appear without another '
        'listener keeping places alive', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);

      // The editor alone keeps the saved places loaded while it is open.
      expect(h.container.read(placeEntriesProvider.exists), isTrue);
      expect(
        h.container.read(placeEntriesProvider).value,
        isNotNull,
        reason: 'the saved places finished loading while the editor was open',
      );

      await tester.enterText(_locationField, 'Oak');
      await tester.pump();
      // Saved places match at once, before the provider debounce.
      expect(find.text('450 Oak Ave'), findsOneWidget);
      expect(
        tester.widget<TextField>(_locationField).controller!.text,
        'Oak',
        reason: 'the field keeps its text',
      );
      // Let the suggestion timers end.
      await tester.pump(const Duration(seconds: 2));
    });
  });

  group('P-R59, P-R60: nearby suggestions and the full address', () {
    _widgets('P-R59: suggestions are asked for near the user', (tester) async {
      final search = FakeAddressSearch();
      final h = _harness(
        events: const [],
        search: search,
        location: FakeLocationService(),
      );
      await _pump(tester, h);
      await _openCreate(tester, h);

      await tester.enterText(_locationField, 'Oak');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      final fixed = FakeLocationService.fixed;
      expect(search.suggestCalls.last.near, (
        latitude: fixed.latitude,
        longitude: fixed.longitude,
      ));
      await tester.pump(const Duration(seconds: 2));
    });

    _widgets('P-R59: without a position suggestions still come, unbiased', (
      tester,
    ) async {
      final search = FakeAddressSearch();
      final h = _harness(
        events: const [],
        search: search,
        location: FakeLocationService()..position = null,
      );
      await _pump(tester, h);
      await _openCreate(tester, h);

      await tester.enterText(_locationField, 'Oak');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(search.suggestCalls.last.near, isNull);
      expect(find.text('450 Oak Ave, Boston, MA'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
    });

    _widgets('P-R60: choosing a business swaps in its name and full address', (
      tester,
    ) async {
      final search = _BusinessSearch();
      final h = _harness(events: const [], search: search);
      await _pump(tester, h);
      await _openCreate(tester, h);

      await tester.enterText(_locationField, 'Pizza');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      await tester.tap(find.text(_BusinessSearch.suggestion));
      await tester.pump();
      await tester.pump();
      expect(search.detailsCalls.single.placeId, 'fake-place-0');
      expect(
        tester.widget<TextField>(_locationField).controller!.text,
        'Pizza Pizza, 1150 Dundas St, London, ON N5W 3A7, Canada',
      );
      await tester.pump(const Duration(seconds: 2));
    });

    _widgets('P-R60: typing before Details answers keeps the typed text', (
      tester,
    ) async {
      final search = _BusinessSearch()..delay = const Duration(seconds: 1);
      final h = _harness(events: const [], search: search);
      await _pump(tester, h);
      await _openCreate(tester, h);

      await tester.enterText(_locationField, 'Pizza');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text(_BusinessSearch.suggestion));
      await tester.pump();
      await tester.enterText(_locationField, 'My own text');
      await tester.pump(const Duration(seconds: 2));
      expect(
        tester.widget<TextField>(_locationField).controller!.text,
        'My own text',
      );
      await tester.pump(const Duration(seconds: 2));
    });

    _widgets('P-R60: a Details failure keeps the suggestion text', (
      tester,
    ) async {
      final search = _BusinessSearch()
        ..detailsFailure = const AppFailure.offline();
      final h = _harness(events: const [], search: search);
      await _pump(tester, h);
      await _openCreate(tester, h);

      await tester.enterText(_locationField, 'Pizza');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      await tester.tap(find.text(_BusinessSearch.suggestion));
      await tester.pump();
      await tester.pump();
      expect(
        tester.widget<TextField>(_locationField).controller!.text,
        _BusinessSearch.suggestion,
      );
      await tester.pump(const Duration(seconds: 2));
    });
  });

  // ---------------------------------------------------------------------
  group('V-EV-17: saving', () {
    _widgets('V-EV-17: creating shows the "Event added" toast and closes '
        'the sheet; editing shows no toast and returns to the updated '
        'detail', (tester) async {
      final h = _harness();
      await _pump(tester, h);

      await _createViaUi(tester, h, title: 'Lunch');
      expect(_editor, findsNothing);
      expect(_toasts(h).current?.text, 'Event added');
      expect(_toasts(h).current?.kind.name, 'success');
      expect(find.text('Event added'), findsOneWidget);
      _toasts(h).clear();
      await tester.pumpAndSettle();
      expect(_toasts(h).current, isNull);

      await _openEdit(tester, h, 'Dentist Appointment');
      await _enterTitle(tester, 'Dentist Appointment 2');
      await _tapButton(tester, 'Save');
      expect(_editor, findsNothing);
      expect(_toasts(h).current, isNull);
      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(EventDetailSheet),
          matching: find.text('Dentist Appointment 2'),
        ),
        findsOneWidget,
      );
    });

    _widgets('V-EV-17: while saving Save shows a spinner, Cancel is disabled '
        'and the fields turn read-only; a second tap saves nothing again', (
      tester,
    ) async {
      final repo = _GatedRepository();
      final h = _harness(events: const [], repository: repo);
      await _pump(tester, h);
      await _openCreate(tester, h);
      await _enterTitle(tester, 'Lunch');
      repo.gate = Completer<void>();

      await tester.tap(_button('Save'));
      await tester.pump();

      expect(
        find.descendant(
          of: _button('Save'),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<AppButton>(_button('Cancel')).onPressed,
        isNull,
        reason: 'Cancel is disabled while saving',
      );
      expect(tester.widget<TextField>(_titleField).readOnly, isTrue);
      await tester.tap(_button('Save'), warnIfMissed: false);
      await tester.pump();
      expect(repo.writeCalls, 1);
      expect(_editor, findsOneWidget);

      repo.gate!.complete();
      await tester.pumpAndSettle();
      expect(_editor, findsNothing);
      expect(repo.writeCalls, 1);
      expect(_toasts(h).current?.text, 'Event added');
    });

    _widgets('V-EV-17: a failed save shows "Couldn\'t save this event. Try '
        'again." above the fields, announces it assertively and re-enables '
        'the buttons', (tester) async {
      final log = AnnouncementLog(tester);
      final repo = _GatedRepository();
      repo.writeFailure = const AppFailure.offline();
      final h = _harness(events: const [], repository: repo);
      await _pump(tester, h);
      await _openCreate(tester, h);
      await _enterTitle(tester, 'Lunch');

      await _tapButton(tester, 'Save');

      const message = "Couldn't save this event. Try again.";
      expect(_inEditor(find.text(message)), findsOneWidget);
      expect(_editor, findsOneWidget);
      expect(_saveEnabled(tester), isTrue);
      expect(tester.widget<AppButton>(_button('Cancel')).onPressed, isNotNull);
      expect(_toasts(h).current, isNull, reason: 'no toast on failure');
      // The message sits above the Title field.
      expect(
        tester.getTopLeft(_inEditor(find.text(message))).dy,
        lessThan(tester.getTopLeft(_titleField).dy),
      );
      final assertive = log.entries.where((e) => e.assertive).toList();
      expect(assertive.map((e) => e.message), [message]);
      expect(_data(tester, _button('Save')).value, isEmpty);
    });

    _widgets('V-EV-17: a forbidden save says the calendar is read-only', (
      tester,
    ) async {
      final repo = _GatedRepository();
      repo.writeFailure = const AppFailure.forbidden();
      final h = _harness(events: const [], repository: repo);
      await _pump(tester, h);
      await _openCreate(tester, h);
      await _enterTitle(tester, 'Lunch');

      await _tapButton(tester, 'Save');

      expect(
        _inEditor(find.text('This calendar is read-only.')),
        findsOneWidget,
      );
    });
  });

  // ---------------------------------------------------------------------
  group('V-EV-18: discard guard', () {
    _widgets('V-EV-18: an untouched editor closes at once on Cancel', (
      tester,
    ) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);

      await _tapButton(tester, 'Cancel');

      expect(find.text('Discard changes?'), findsNothing);
      expect(_editor, findsNothing);
    });

    _widgets('V-EV-18: an untouched editor closes at once on back', (
      tester,
    ) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Discard changes?'), findsNothing);
      expect(_editor, findsNothing);
    });

    _widgets('V-EV-18: Cancel with unsaved changes asks "Discard changes?"; '
        'Keep editing returns to the editor with the text; Discard closes '
        'it', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);
      await _enterTitle(tester, 'Lunch');

      await _tapButton(tester, 'Cancel');
      expect(find.text('Discard changes?'), findsOneWidget);
      expect(
        find.text('Your changes to this event will be lost.'),
        findsOneWidget,
      );
      expect(_button('Discard'), findsOneWidget);
      expect(_button('Keep editing'), findsOneWidget);

      await tester.tap(_button('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      expect(_editor, findsOneWidget);
      expect(tester.widget<TextField>(_titleField).controller!.text, 'Lunch');

      await _tapButton(tester, 'Cancel');
      await tester.tap(_button('Discard'));
      await tester.pumpAndSettle();
      expect(_editor, findsNothing);
      expect(find.byType(EventDetailSheet), findsNothing);
      expect(h.events.events, isEmpty);
    });

    _widgets('V-EV-18: on back with unsaved changes the sheet asks; back '
        'again equals Keep editing', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);
      await _enterTitle(tester, 'Lunch');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      expect(_editor, findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      expect(_editor, findsOneWidget);
    });

    _widgets('V-EV-18: Escape and the scrim also go through the guard', (
      tester,
    ) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);
      await _enterTitle(tester, 'Lunch');

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(_button('Keep editing'));
      await tester.pumpAndSettle();

      await tester.tapAt(const Offset(195, 8));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      expect(_editor, findsOneWidget);
    });

    _widgets('V-EV-18: swiping the sheet down with unsaved changes asks '
        'first; a clean editor closes', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);
      await _enterTitle(tester, 'Lunch');

      await tester.drag(find.text('New event'), const Offset(0, 200));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      expect(_editor, findsOneWidget);
      await tester.tap(_button('Keep editing'));
      await tester.pumpAndSettle();

      await _enterTitle(tester, '');
      await tester.drag(find.text('New event'), const Offset(0, 200));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      expect(_editor, findsNothing);
    });

    _widgets('V-EV-18: on edit, Discard returns to the detail with the event '
        'unchanged', (tester) async {
      final h = _harness();
      await _pump(tester, h);
      await _openEdit(tester, h, 'Dentist Appointment');
      await _enterTitle(tester, 'Changed');

      await _tapButton(tester, 'Cancel');
      await tester.tap(_button('Discard'));
      await tester.pumpAndSettle();

      expect(_editor, findsNothing);
      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(_byId(h, 'dentist').title, 'Dentist Appointment');
    });

    _widgets('V-EV-18: changing only the travel mode or the calendar counts '
        'as a change; reverting the title does not', (tester) async {
      final h = _harness();
      await _pump(tester, h);
      await _openEdit(tester, h, 'Dentist Appointment');

      // Retyping the same title is not a change.
      await _enterTitle(tester, 'Dentist Appointment');
      await tester.ensureVisible(_inEditor(find.text('Walk')));
      await tester.tap(_inEditor(find.text('Walk')), warnIfMissed: false);
      await tester.pumpAndSettle();
      await _tapButton(tester, 'Cancel');
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(_button('Discard'));
      await tester.pumpAndSettle();
      expect(_editor, findsNothing);
    });
  });

  // ---------------------------------------------------------------------
  group('V-EV-23: header', () {
    _widgets('V-EV-23: at scale 1.0 Cancel and Save are 48 high on one row '
        'with the title between them', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);

      final cancel = tester.getRect(_button('Cancel'));
      final save = tester.getRect(_button('Save'));
      final title = tester.getRect(find.text('New event'));
      expect(cancel.height, greaterThanOrEqualTo(48));
      expect(save.height, greaterThanOrEqualTo(48));
      expect(cancel.left, lessThan(title.left));
      expect(save.right, greaterThan(title.right));
      expect((cancel.center.dy - save.center.dy).abs(), lessThan(1));
      expect((title.center.dy - cancel.center.dy).abs(), lessThan(24));
    });

    _widgets('V-EV-23: at scale 2.0 the title moves under the buttons, Save '
        'is on screen and the header stays pinned while the body scrolls', (
      tester,
    ) async {
      final h = _harness(events: const []);
      await _pump(tester, h, textScale: 2.0, size: _largeTextSize);
      await _openCreate(tester, h);

      Rect save() => tester.getRect(_button('Save'));
      expect(save().top, greaterThanOrEqualTo(0));
      expect(save().bottom, lessThanOrEqualTo(844));
      expect(save().right, lessThanOrEqualTo(480));
      final cancel = tester.getRect(_button('Cancel'));
      expect(cancel.height, greaterThanOrEqualTo(48));
      expect(save().height, greaterThanOrEqualTo(48));
      expect((cancel.center.dy - save().center.dy).abs(), lessThan(1));
      final title = tester.getRect(find.text('New event'));
      expect(title.top, greaterThanOrEqualTo(cancel.bottom - 1));

      // The body scrolls; the header does not.
      final before = save();
      final titleFieldBefore = tester.getTopLeft(_titleField).dy;
      final body = find
          .descendant(of: _editor, matching: find.byType(SingleChildScrollView))
          .first;
      final scrollable = find
          .descendant(of: body, matching: find.byType(Scrollable))
          .first;
      await tester.drag(body, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(
        tester.state<ScrollableState>(scrollable).position.pixels,
        greaterThan(0),
        reason: 'the body is taller than the screen at 2.0',
      );
      expect(save(), before, reason: 'the header is pinned');
      expect(
        tester.getTopLeft(_titleField).dy,
        lessThan(titleFieldBefore),
        reason: 'the body scrolled',
      );
      expect(tester.takeException(), isNull);
    });

    _widgets('V-EV-23: with the keyboard up Save stays in the header, on '
        'screen', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h, textScale: 2.0, size: _largeTextSize);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await _openCreate(tester, h);
      await tester.enterText(_titleField, 'Lunch');
      await tester.pumpAndSettle();

      final save = tester.getRect(_button('Save'));
      expect(save.top, greaterThanOrEqualTo(0));
      expect(save.bottom, lessThanOrEqualTo(844 - 300));
      expect(_saveEnabled(tester), isTrue);
      expect(tester.takeException(), isNull);
    });
  });

  // ---------------------------------------------------------------------
  group('V-EV-24 and A11Y-EV-7..11: semantics', () {
    _widgets('V-EV-24: the editor is a modal route labelled with its title '
        '("New event" or "Edit event")', (tester) async {
      final h = _harness();
      await _pump(tester, h);
      await _openCreate(tester, h);

      List<SemanticsNode> routes(String label) => semanticsNodesWhere(
        tester,
        (_, d) =>
            d.flagsCollection.namesRoute &&
            d.flagsCollection.scopesRoute &&
            d.label == label,
      );
      expect(routes('New event'), hasLength(1));
      await _tapButton(tester, 'Cancel');

      await _openEdit(tester, h, 'Dentist Appointment');
      expect(routes('Edit event'), hasLength(1));
    });

    _widgets('V-EV-24/A11Y-EV-7: Save exposes its disabled state until the '
        'title is filled; Title is labelled "Title, required"', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);

      expect(
        _data(tester, _button('Save')).flagsCollection.isEnabled.name,
        'isFalse',
      );
      expect(
        _data(tester, _button('Cancel')).flagsCollection.isEnabled.name,
        'isTrue',
      );
      final title = _data(tester, _titleField);
      expect(title.label, contains('Title'));
      expect(title.label.toLowerCase(), contains('required'));
      expect(title.flagsCollection.isTextField, isTrue);
    });

    _widgets('A11Y-EV-7: the reading order is Cancel, title, Save, Title, '
        'Location, Starts, Ends, Calendar, Travel mode', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);

      final labels = [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          node.getSemanticsData().label,
      ];
      final parts = [
        'Cancel',
        'New event',
        'Save',
        'Title',
        'Location',
        'Start date',
        'End date',
        'Calendar',
        'Travel mode',
      ];
      final indexes = [
        for (final p in parts) labels.indexWhere((l) => l.contains(p)),
      ];
      expect(indexes, everyElement(isNonNegative), reason: '$labels');
      for (var i = 1; i < indexes.length; i++) {
        expect(
          indexes[i],
          greaterThan(indexes[i - 1]),
          reason: '${parts[i]} after ${parts[i - 1]} in $labels',
        );
      }
    });

    _widgets('A11Y-EV-8: each chip is a button with its spoken label and a '
        'contained visible text', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);

      for (final label in [
        'Start date, Sun, Nov 15',
        'Start time, 10:00 AM',
        'End date, Sun, Nov 15',
        'End time, 10:45 AM',
      ]) {
        final data = _data(tester, _chip(label).first);
        expect(data.flagsCollection.isButton, isTrue, reason: label);
        expect(data.flagsCollection.isEnabled.name, 'isTrue', reason: label);
        expect(data.label, label);
      }
      // Done announces nothing: the chip label updates instead.
      expect(
        semanticsNodesWhere(tester, (_, d) => d.label == '10:00 AM'),
        isEmpty,
        reason: 'the visible chip text is inside the chip node',
      );
    });

    _widgets('A11Y-EV-9: on create the Calendar field is a labelled button '
        '("Calendar, Primary"); on edit it is a read-only text field', (
      tester,
    ) async {
      final h = _harness();
      await _pump(tester, h);
      await _openCreate(tester, h);
      final picker = _data(tester, find.bySemanticsLabel('Calendar, Primary'));
      expect(picker.flagsCollection.isButton, isTrue);
      await _tapButton(tester, 'Cancel');

      await _openEdit(tester, h, 'Dentist Appointment');
      final field = _data(tester, find.byType(TextField).at(2));
      expect(field.flagsCollection.isTextField, isTrue);
      expect(field.flagsCollection.isReadOnly, isTrue);
    });

    _widgets('A11Y-EV-11: while saving Save keeps its semantics with a '
        'busy value and Cancel is disabled', (tester) async {
      final repo = _GatedRepository();
      final h = _harness(events: const [], repository: repo);
      await _pump(tester, h);
      await _openCreate(tester, h);
      await _enterTitle(tester, 'Lunch');
      repo.gate = Completer<void>();

      await tester.tap(_button('Save'));
      await tester.pump();

      final save = _data(tester, _button('Save'));
      expect(save.value, 'Loading', reason: 'the busy state is spoken');
      expect(save.flagsCollection.isEnabled.name, 'isTrue');
      expect(
        _data(tester, _button('Cancel')).flagsCollection.isEnabled.name,
        'isFalse',
      );

      repo.gate!.complete();
      await tester.pumpAndSettle();
    });

    _widgets('the editor meets the tap target, label and contrast guidelines '
        'at scale 1.0', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h);
      await _openCreate(tester, h);

      await _checkGuidelines(tester);
    });

    _widgets('the editor meets the guidelines and does not overflow at text '
        'scale 2.0', (tester) async {
      final h = _harness(events: const []);
      await _pump(tester, h, textScale: 2.0, size: _largeTextSize);
      await _openCreate(tester, h);

      expect(tester.takeException(), isNull);
      await _checkGuidelines(tester);
    });
  });

  // ---------------------------------------------------------------------
  // DST transition days (R27, R32, R42). The process timezone is fixed by the
  // TZ environment variable at launch and cannot be changed in-process (see
  // event_utc_storage_test.dart). The expectations below hold in every zone;
  // under a US zone (e.g. `TZ=America/New_York flutter test`) the instants
  // fall on the 2026 spring-forward (Mar 8) and fall-back (Nov 1) nights, and
  // the exact UTC instants are checked as well.
  group('R27/R42: DST transition days', () {
    /// Whether the local zone follows the US Eastern 2026 DST transitions.
    bool easternDst() =>
        DateTime.utc(2026, 3, 8, 6, 30).toLocal().timeZoneOffset ==
            const Duration(hours: -5) &&
        DateTime.utc(2026, 3, 8, 7, 30).toLocal().timeZoneOffset ==
            const Duration(hours: -4) &&
        DateTime.utc(2026, 11, 1, 5, 30).toLocal().timeZoneOffset ==
            const Duration(hours: -4) &&
        DateTime.utc(2026, 11, 1, 6, 30).toLocal().timeZoneOffset ==
            const Duration(hours: -5);

    /// Creates an event at [now] with the default times and returns it.
    Future<CalendarEvent> createAt(WidgetTester tester, DateTime now) async {
      final h = HomeHarness(events: const [], now: now);
      _live.add(h);
      await _pump(tester, h);
      await _createViaUi(tester, h, title: 'DST Default');
      return _byTitle(h, 'DST Default');
    }

    void expectNextWholeHour(CalendarEvent saved, DateTime now) {
      expect(saved.startsAt.isUtc, isTrue);
      expect(saved.endsAt.isUtc, isTrue);
      expect(saved.startsAt.isAfter(now), isTrue);
      expect(
        saved.startsAt.difference(now),
        lessThanOrEqualTo(const Duration(hours: 1)),
      );
      expect(saved.startsAt.toLocal().minute, 0);
      expect(
        saved.endsAt.difference(saved.startsAt),
        const Duration(minutes: 45),
      );
    }

    _widgets('R27: on the spring-forward night the default start is the '
        'next whole hour that exists (01:30 EST -> 03:00 EDT)', (tester) async {
      final now = DateTime.utc(2026, 3, 8, 6, 30);
      final saved = await createAt(tester, now);

      expectNextWholeHour(saved, now);
      if (easternDst()) {
        expect(saved.startsAt, DateTime.utc(2026, 3, 8, 7));
        expect(saved.endsAt, DateTime.utc(2026, 3, 8, 7, 45));
      }
    });

    _widgets('R27: on the fall-back night the default start is the next '
        'whole hour, the repeated 01:00 (01:30 EDT -> 01:00 EST)', (
      tester,
    ) async {
      final now = DateTime.utc(2026, 11, 1, 5, 30);
      final saved = await createAt(tester, now);

      expectNextWholeHour(saved, now);
      if (easternDst()) {
        expect(saved.startsAt, DateTime.utc(2026, 11, 1, 6));
        expect(saved.endsAt, DateTime.utc(2026, 11, 1, 6, 45));
      }
    });

    for (final (name, from, to, expectedUtc) in [
      (
        'spring-forward',
        DateTime(2026, 3, 7, 10),
        DateTime(2026, 3, 8),
        DateTime.utc(2026, 3, 8, 14),
      ),
      (
        'fall-back',
        DateTime(2026, 10, 31, 10),
        DateTime(2026, 11, 1),
        DateTime.utc(2026, 11, 1, 15),
      ),
    ]) {
      _widgets('R32/R42: moving a timed event onto the $name day keeps its '
          'wall-clock time and its one-hour length, stored as UTC', (
        tester,
      ) async {
        final event = fixtureEvent(
          id: 'dst',
          title: 'DST Edit',
          startsAt: from,
          endsAt: from.add(const Duration(hours: 1)),
        );
        final h = HomeHarness(
          events: [event],
          now: from.subtract(const Duration(hours: 1)),
        );
        _live.add(h);
        await _pump(tester, h, platform: TargetPlatform.iOS);
        await _openEdit(tester, h, 'DST Edit');

        await _tapChip(tester, 'Start date, ${_dateLabel(from)}');
        await _cupertinoDone(tester, to);
        await _tapButton(tester, 'Save');

        final saved = _byId(h, 'dst');
        expect(saved.startsAt.isUtc, isTrue);
        expect(saved.endsAt.isUtc, isTrue);
        final local = saved.startsAt.toLocal();
        expect(
          [local.year, local.month, local.day, local.hour, local.minute],
          [to.year, to.month, to.day, 10, 0],
        );
        expect(
          saved.endsAt.difference(saved.startsAt),
          const Duration(hours: 1),
        );
        if (easternDst()) {
          expect(saved.startsAt, expectedUtc);
          expect(saved.endsAt, expectedUtc.add(const Duration(hours: 1)));
        }
      });
    }
  });
}

/// "Sat, Mar 7" as the date chips read it (en).
String _dateLabel(DateTime d) => DateFormat('EEE, MMM d', 'en').format(d);

/// One business suggestion whose Details answer is its street address.
class _BusinessSearch extends FakeAddressSearch {
  _BusinessSearch() : super(addresses: const [suggestion]);

  static const String suggestion = 'Pizza Pizza, Dundas Street, London, ON';

  @override
  Future<Result<AddressDetails, AppFailure>> details(
    String placeId, {
    required String sessionToken,
    String? languageCode,
    CancelToken? cancelToken,
  }) async {
    final result = await super.details(
      placeId,
      sessionToken: sessionToken,
      languageCode: languageCode,
      cancelToken: cancelToken,
    );
    return result.map(
      (d) => d.copyWith(
        formattedAddress: '1150 Dundas St, London, ON N5W 3A7, Canada',
      ),
    );
  }
}
