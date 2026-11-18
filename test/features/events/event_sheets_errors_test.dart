// Save and delete failures in the v2 Events sheets.
//
// A save failure is shown inline in the editor (a SnackBar would sit behind
// the modal sheet) and announced assertively; Save shows a spinner and Cancel
// is disabled while it runs (V-EV-17, A11Y-EV-11). A delete is delayed with
// Undo (V-EV-19/V-EV-20): the sheets close at once, and a failed commit
// restores the event and shows the error toast.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/events/widgets/event_editor_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_toast.dart';
import 'package:navigatemyday/ui/event_row.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';
import '../../ui/support/semantics_probe.dart';
import '../../support/override_utils.dart';

const _saveFailed = "Couldn't save this event. Try again.";
const _readOnly = 'This calendar is read-only.';
const _deleteFailed = "Couldn't delete the event. Try again.";

/// The fake repository with a counter and a gate on every write.
class _GatedRepository extends FakeCalendarSyncRepository {
  _GatedRepository({super.events});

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

  @override
  Future<Result<void, AppFailure>> deleteEvent(CalendarEvent event) async {
    await _enter();
    return super.deleteEvent(event);
  }
}

late _GatedRepository _repository;
late ToastController _toastController;

/// A widget test that leaves no timer behind: the toast countdown and the
/// announcer's dedupe timers are cleared before the framework checks them (it
/// checks before `addTearDown` callbacks run).
void _widgets(
  String description,
  Future<void> Function(WidgetTester tester) body,
) {
  testWidgets(description, (tester) async {
    A11yAnnouncer.reset();
    try {
      await body(tester);
    } finally {
      _toastController.clear();
      A11yAnnouncer.reset();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    }
  });
}

Future<void> _pumpPage(WidgetTester tester) async {
  _repository = _GatedRepository(
    events: [
      fixtureEvent(
        id: 'visit',
        title: 'Dentist Visit',
        startsAt: fixtureDay(0, 10),
        endsAt: fixtureDay(0, 11),
      ),
    ],
  );
  final container = ProviderContainer(
    overrides: dedupeOverrides([
      ...fxPlacesOverrides(),
      ...fxSettingsOverrides(settings: fxDemoSettings()),
      clockProvider.overrideWithValue(FixedClock(eventsFixtureNow)),
      ...fxCalendar(repository: _repository).overrides,
    ]),
    retry: noProviderRetry,
  );
  addTearDown(container.dispose);
  _toastController = container.read(toastControllerProvider);
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) =>
            ToastHost(controller: _toastController, child: child!),
        home: const EventsPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.tap(finder.first, warnIfMissed: false);
  await tester.pumpAndSettle();
}

Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is AppButton && w.label == label);

Future<void> _tapButton(WidgetTester tester, String label) =>
    _tap(tester, _button(label).last);

Future<void> _openNewEvent(
  WidgetTester tester, {
  String title = 'New one',
}) async {
  await _tap(tester, find.byIcon(AppIcons.add.regular));
  await tester.enterText(find.byType(TextField).first, title);
  await tester.pumpAndSettle();
}

Future<void> _openDetail(WidgetTester tester) => _tap(
  tester,
  find.ancestor(
    of: find.text('Dentist Visit'),
    matching: find.byType(EventRow),
  ),
);

Future<void> _openEditor(WidgetTester tester) async {
  await _openDetail(tester);
  await _tapButton(tester, 'Edit');
}

bool _saveEnabled(WidgetTester tester) =>
    tester.widget<AppButton>(_button('Save')).onPressed != null;

Finder _inEditor(Finder f) =>
    find.descendant(of: find.byType(EventEditorSheet), matching: f);

/// Delete from the detail: Delete, then the confirm sheet's "Delete event".
Future<void> _confirmDelete(WidgetTester tester) async {
  await _tapButton(tester, 'Delete');
  await _tapButton(tester, 'Delete event');
}

/// Lets the Undo toast run out (5 s) so the delete commits.
Future<void> _letDeleteCommit(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpAndSettle();
}

void main() {
  group('EventEditorSheet save errors', () {
    _widgets('a failed create shows the message inline, keeps the sheet '
        'open and shows no SnackBar', (tester) async {
      await _pumpPage(tester);
      _repository.writeFailure = const AppFailure.offline();
      await _openNewEvent(tester);

      await _tapButton(tester, 'Save');

      expect(_inEditor(find.text(_saveFailed)), findsOneWidget);
      expect(find.byType(EventEditorSheet), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(_saveEnabled(tester), isTrue);
      expect(_repository.events.map((e) => e.title), ['Dentist Visit']);
    });

    for (final failure in [
      const AppFailure.offline(),
      const AppFailure.timeout(),
      const AppFailure.server(),
      const AppFailure.unauthorized(),
      const AppFailure.unknown(),
    ]) {
      _widgets('${failure.runtimeType} shows the generic save message', (
        tester,
      ) async {
        await _pumpPage(tester);
        _repository.writeFailure = failure;
        await _openNewEvent(tester);
        await _tapButton(tester, 'Save');
        expect(_inEditor(find.text(_saveFailed)), findsOneWidget);
        expect(_inEditor(find.text(_readOnly)), findsNothing);
      });
    }

    _widgets('a forbidden save says the calendar is read-only', (tester) async {
      await _pumpPage(tester);
      _repository.writeFailure = const AppFailure.forbidden();
      await _openNewEvent(tester);

      await _tapButton(tester, 'Save');

      expect(_inEditor(find.text(_readOnly)), findsOneWidget);
      expect(_inEditor(find.text(_saveFailed)), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    _widgets('a failed update of an existing event shows the message inline '
        'too', (tester) async {
      await _pumpPage(tester);
      await _openEditor(tester);
      _repository.writeFailure = const AppFailure.offline();

      await _tapButton(tester, 'Save');

      expect(_inEditor(find.text(_saveFailed)), findsOneWidget);
      expect(find.byType(EventEditorSheet), findsOneWidget);
      expect(_repository.events.single.title, 'Dentist Visit');
    });

    _widgets('trying again clears the message and closes the sheet on '
        'success', (tester) async {
      await _pumpPage(tester);
      _repository.writeFailure = const AppFailure.offline();
      await _openNewEvent(tester);
      await _tapButton(tester, 'Save');
      expect(_inEditor(find.text(_saveFailed)), findsOneWidget);

      _repository.writeFailure = null;
      await _tapButton(tester, 'Save');

      expect(find.byType(EventEditorSheet), findsNothing);
      expect(find.text(_saveFailed), findsNothing);
      expect(find.text('New one'), findsOneWidget);
      expect(_toastController.current?.text, 'Event added');
    });

    _widgets('the message goes away while the next save runs', (tester) async {
      await _pumpPage(tester);
      _repository.writeFailure = const AppFailure.offline();
      await _openNewEvent(tester);
      await _tapButton(tester, 'Save');
      expect(_inEditor(find.text(_saveFailed)), findsOneWidget);

      _repository.writeFailure = null;
      _repository.gate = Completer<void>();
      await tester.tap(_button('Save'));
      await tester.pump();

      expect(find.text(_saveFailed), findsNothing);
      _repository.gate!.complete();
      await tester.pumpAndSettle();
    });

    _widgets('the message is announced assertively', (tester) async {
      final log = AnnouncementLog(tester);
      await _pumpPage(tester);
      _repository.writeFailure = const AppFailure.offline();
      await _openNewEvent(tester);
      await _tapButton(tester, 'Save');

      final assertive = log.entries.where((e) => e.assertive).toList();
      expect(assertive.map((e) => e.message), [_saveFailed]);
    });

    _widgets('a blank title disables Save, so no provider call is made and no '
        'save failure shows', (tester) async {
      await _pumpPage(tester);
      await _tap(tester, find.byIcon(AppIcons.add.regular));
      expect(_saveEnabled(tester), isFalse);
      await tester.tap(_button('Save'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.text(_saveFailed), findsNothing);
      expect(_repository.writeCalls, 0);
      expect(find.byType(EventEditorSheet), findsOneWidget);
    });
  });

  group('EventEditorSheet Save while saving', () {
    _widgets('Save shows a spinner and Cancel is disabled while the save '
        'runs, and a second tap does not save twice', (tester) async {
      await _pumpPage(tester);
      _repository.gate = Completer<void>();
      await _openNewEvent(tester);

      await tester.tap(_button('Save'));
      await tester.pump();

      expect(
        find.descendant(
          of: _button('Save'),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(tester.widget<AppButton>(_button('Save')).loading, isTrue);
      expect(tester.widget<AppButton>(_button('Cancel')).onPressed, isNull);
      await tester.tap(_button('Save'), warnIfMissed: false);
      await tester.pump();
      expect(_repository.writeCalls, 1);
      // Still open while it runs.
      expect(find.byType(EventEditorSheet), findsOneWidget);

      _repository.gate!.complete();
      await tester.pumpAndSettle();

      expect(_repository.writeCalls, 1);
      expect(find.byType(EventEditorSheet), findsNothing);
      expect(
        _repository.events.where((e) => e.title == 'New one'),
        hasLength(1),
      );
    });

    _widgets('Save is enabled again after a failed save', (tester) async {
      await _pumpPage(tester);
      _repository.gate = Completer<void>();
      _repository.writeFailure = const AppFailure.offline();
      await _openNewEvent(tester);

      await tester.tap(_button('Save'));
      await tester.pump();
      expect(tester.widget<AppButton>(_button('Save')).loading, isTrue);

      _repository.gate!.complete();
      await tester.pumpAndSettle();

      expect(tester.widget<AppButton>(_button('Save')).loading, isFalse);
      expect(_saveEnabled(tester), isTrue);
      expect(tester.widget<AppButton>(_button('Cancel')).onPressed, isNotNull);
      expect(_inEditor(find.text(_saveFailed)), findsOneWidget);
    });

    _widgets('a group event saves without a provider call and closes', (
      tester,
    ) async {
      await _pumpPage(tester);
      await _tap(tester, find.byIcon(AppIcons.add.regular));
      await tester.enterText(find.byType(TextField).first, 'Care visit');
      await tester.pumpAndSettle();
      await _tap(tester, find.bySemanticsLabel(RegExp('^Calendar, ')));
      await _tap(tester, find.text('Family Care').last);
      _repository.writeFailure = const AppFailure.offline();

      await _tapButton(tester, 'Save');

      expect(find.byType(EventEditorSheet), findsNothing);
      expect(_repository.writeCalls, 0);
      expect(find.text('Care visit'), findsOneWidget);
    });
  });

  group('EventDetailSheet delete (delayed, with Undo)', () {
    _widgets('confirming closes the sheet and hides the event at once without '
        'a provider call', (tester) async {
      await _pumpPage(tester);
      await _openDetail(tester);

      await _confirmDelete(tester);

      expect(find.byType(EventDetailSheet), findsNothing);
      expect(find.text('Dentist Visit'), findsNothing);
      expect(_toastController.current?.text, 'Event deleted');
      expect(_repository.writeCalls, 0, reason: 'committed after the toast');
      expect(_repository.events, hasLength(1));
    });

    _widgets('the delete is committed once, when the Undo toast ends', (
      tester,
    ) async {
      await _pumpPage(tester);
      await _openDetail(tester);
      await _confirmDelete(tester);

      await _letDeleteCommit(tester);

      expect(_repository.writeCalls, 1);
      expect(_repository.events, isEmpty);
      expect(find.text('Dentist Visit'), findsNothing);
      expect(find.text(_deleteFailed), findsNothing);
    });

    _widgets('Undo within the window brings the event back and makes no '
        'provider call', (tester) async {
      await _pumpPage(tester);
      await _openDetail(tester);
      await _confirmDelete(tester);

      await _tap(tester, find.text('Undo'));
      await _letDeleteCommit(tester);

      expect(find.text('Dentist Visit'), findsOneWidget);
      expect(_repository.writeCalls, 0);
      expect(_repository.events, hasLength(1));
    });

    _widgets('a failed commit restores the event and shows the error toast, '
        'not an inline message in the detail', (tester) async {
      await _pumpPage(tester);
      await _openDetail(tester);
      _repository.writeFailure = const AppFailure.offline();
      await _confirmDelete(tester);
      expect(find.text('Dentist Visit'), findsNothing);

      await _letDeleteCommit(tester);

      expect(find.text('Dentist Visit'), findsOneWidget);
      expect(find.text(_deleteFailed), findsOneWidget);
      expect(_toastController.current?.kind, AppStatusKind.error);
      expect(find.byType(EventDetailSheet), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(_repository.events, hasLength(1));
    });

    _widgets('a forbidden commit shows the same error toast and restores the '
        'event', (tester) async {
      await _pumpPage(tester);
      await _openDetail(tester);
      _repository.writeFailure = const AppFailure.forbidden();
      await _confirmDelete(tester);

      await _letDeleteCommit(tester);

      expect(find.text('Dentist Visit'), findsOneWidget);
      expect(find.text(_deleteFailed), findsOneWidget);
    });

    _widgets('the failed delete is announced with the error toast', (
      tester,
    ) async {
      final log = AnnouncementLog(tester);
      await _pumpPage(tester);
      await _openDetail(tester);
      _repository.writeFailure = const AppFailure.offline();
      await _confirmDelete(tester);
      log.clear();

      await _letDeleteCommit(tester);

      expect(
        log.entries.map((e) => e.message),
        contains('Error: $_deleteFailed'),
        reason: 'the error toast is announced with its kind',
      );
    });

    _widgets('cancelling the confirmation shows no message, makes no call and '
        'keeps the detail and the event', (tester) async {
      await _pumpPage(tester);
      await _openDetail(tester);

      await _tapButton(tester, 'Delete');
      expect(find.text('Delete event?'), findsOneWidget);
      await _tapButton(tester, 'Cancel');

      expect(_repository.writeCalls, 0);
      expect(find.text(_deleteFailed), findsNothing);
      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(_toastController.current, isNull);
      expect(_repository.events, hasLength(1));
      // A fresh tap opens the question again.
      await _tapButton(tester, 'Delete');
      expect(find.text('Delete event?'), findsOneWidget);
    });
  });
}
