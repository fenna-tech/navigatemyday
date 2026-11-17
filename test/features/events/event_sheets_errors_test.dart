// Save and delete failures are shown inline in the editor and detail sheets
// (a SnackBar would sit behind the modal sheet), and Save is disabled while a
// save runs.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';

const _saveFailed =
    "Couldn't save the event. Check your connection and try again.";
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
    overrides: [
      ...fxPlacesOverrides(),
      ...fxSettingsOverrides(settings: fxDemoSettings()),
      clockProvider.overrideWithValue(FixedClock(eventsFixtureNow)),
      ...fxCalendar(repository: _repository).overrides,
    ],
  );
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
        home: const EventsPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) =>
    _tap(tester, find.text(text));

Future<void> _openNewEvent(
  WidgetTester tester, {
  String title = 'New one',
}) async {
  await _tap(tester, find.byIcon(AppIcons.add.regular));
  await tester.enterText(find.byType(TextField).first, title);
  await tester.pumpAndSettle();
}

Future<void> _openEditor(WidgetTester tester) async {
  await _tapText(tester, 'Dentist Visit');
  await _tapText(tester, 'Edit');
}

Finder get _saveButton => find.ancestor(
  of: find.text('Save'),
  matching: find.byType(CupertinoButton),
);

bool _saveEnabled(WidgetTester tester) =>
    tester.widget<CupertinoButton>(_saveButton).onPressed != null;

Finder get _deleteButton => find.ancestor(
  of: find.text('Delete event'),
  matching: find.byType(CupertinoButton),
);

bool _deleteEnabled(WidgetTester tester) =>
    tester.widget<CupertinoButton>(_deleteButton).onPressed != null;

Finder _inEditor(Finder f) =>
    find.descendant(of: find.byType(EventEditorSheet), matching: f);

Finder _inDetail(Finder f) =>
    find.descendant(of: find.byType(EventDetailSheet), matching: f);

void main() {
  group('EventEditorSheet save errors', () {
    testWidgets('a failed create shows the message inline, keeps the sheet '
        'open and shows no SnackBar', (tester) async {
      await _pumpPage(tester);
      _repository.writeFailure = const AppFailure.offline();
      await _openNewEvent(tester);

      await _tapText(tester, 'Save');

      expect(_inEditor(find.text(_saveFailed)), findsOneWidget);
      expect(find.byType(EventEditorSheet), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(_saveEnabled(tester), isTrue);
      expect(_repository.events.map((e) => e.title), ['Dentist Visit']);
    });

    for (final failure in [
      const AppFailure.timeout(),
      const AppFailure.server(),
      const AppFailure.unauthorized(),
      const AppFailure.unknown(),
    ]) {
      testWidgets('${failure.runtimeType} shows the generic save message', (
        tester,
      ) async {
        await _pumpPage(tester);
        _repository.writeFailure = failure;
        await _openNewEvent(tester);
        await _tapText(tester, 'Save');
        expect(_inEditor(find.text(_saveFailed)), findsOneWidget);
        expect(_inEditor(find.text(_readOnly)), findsNothing);
      });
    }

    testWidgets('a forbidden save says the calendar is read-only', (
      tester,
    ) async {
      await _pumpPage(tester);
      _repository.writeFailure = const AppFailure.forbidden();
      await _openNewEvent(tester);

      await _tapText(tester, 'Save');

      expect(_inEditor(find.text(_readOnly)), findsOneWidget);
      expect(_inEditor(find.text(_saveFailed)), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a failed update of an existing event shows the message '
        'inline too', (tester) async {
      await _pumpPage(tester);
      await _openEditor(tester);
      _repository.writeFailure = const AppFailure.offline();

      await _tapText(tester, 'Save');

      expect(_inEditor(find.text(_saveFailed)), findsOneWidget);
      expect(find.byType(EventEditorSheet), findsOneWidget);
      expect(_repository.events.single.title, 'Dentist Visit');
    });

    testWidgets('trying again clears the message and closes the sheet on '
        'success', (tester) async {
      await _pumpPage(tester);
      _repository.writeFailure = const AppFailure.offline();
      await _openNewEvent(tester);
      await _tapText(tester, 'Save');
      expect(_inEditor(find.text(_saveFailed)), findsOneWidget);

      _repository.writeFailure = null;
      await _tapText(tester, 'Save');

      expect(find.byType(EventEditorSheet), findsNothing);
      expect(find.text(_saveFailed), findsNothing);
      expect(find.text('New one'), findsOneWidget);
    });

    testWidgets('the message goes away while the next save runs', (
      tester,
    ) async {
      await _pumpPage(tester);
      _repository.writeFailure = const AppFailure.offline();
      await _openNewEvent(tester);
      await _tapText(tester, 'Save');
      expect(_inEditor(find.text(_saveFailed)), findsOneWidget);

      _repository.writeFailure = null;
      _repository.gate = Completer<void>();
      await tester.tap(find.text('Save'));
      await tester.pump();

      expect(find.text(_saveFailed), findsNothing);
      _repository.gate!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('the message is announced (live region)', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpPage(tester);
      _repository.writeFailure = const AppFailure.offline();
      await _openNewEvent(tester);
      await _tapText(tester, 'Save');

      final node = tester.getSemantics(find.text(_saveFailed));
      expect(node.flagsCollection.isLiveRegion, isTrue);
      handle.dispose();
    });

    testWidgets(
      'a blank title makes no provider call and shows no save failure',
      (tester) async {
        await _pumpPage(tester);
        await _tap(tester, find.byIcon(AppIcons.add.regular));
        await _tapText(tester, 'Save');

        expect(find.text(_saveFailed), findsNothing);
        expect(_repository.writeCalls, 0);
        expect(find.byType(EventEditorSheet), findsOneWidget);
      },
    );
  });

  group('EventEditorSheet Save while saving', () {
    testWidgets('is disabled while the save runs, and a second tap does not '
        'save twice', (tester) async {
      await _pumpPage(tester);
      _repository.gate = Completer<void>();
      await _openNewEvent(tester);

      await tester.tap(find.text('Save'));
      await tester.pump();

      expect(_saveEnabled(tester), isFalse);
      await tester.tap(find.text('Save'), warnIfMissed: false);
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

    testWidgets('is enabled again after a failed save', (tester) async {
      await _pumpPage(tester);
      _repository.gate = Completer<void>();
      _repository.writeFailure = const AppFailure.offline();
      await _openNewEvent(tester);

      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(_saveEnabled(tester), isFalse);

      _repository.gate!.complete();
      await tester.pumpAndSettle();

      expect(_saveEnabled(tester), isTrue);
      expect(_inEditor(find.text(_saveFailed)), findsOneWidget);
    });

    testWidgets('a group event saves without a provider call and closes', (
      tester,
    ) async {
      await _pumpPage(tester);
      await _tap(tester, find.byIcon(AppIcons.add.regular));
      await tester.enterText(find.byType(TextField).first, 'Care visit');
      await tester.pumpAndSettle();
      await _tapText(tester, 'Destination');
      await _tapText(tester, 'Family Care');
      _repository.writeFailure = const AppFailure.offline();

      await _tapText(tester, 'Save');

      expect(find.byType(EventEditorSheet), findsNothing);
      expect(_repository.writeCalls, 0);
      expect(find.text('Care visit'), findsOneWidget);
    });
  });

  group('EventDetailSheet delete errors', () {
    Future<void> openDetail(WidgetTester tester) async {
      await _tapText(tester, 'Dentist Visit');
    }

    Future<void> confirmDelete(WidgetTester tester) async {
      await _tapText(tester, 'Delete event');
      await tester.tap(
        find.descendant(
          of: find.byType(CupertinoAlertDialog),
          matching: find.text('Delete'),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a failed delete shows the message inline, keeps the sheet '
        'and the event, and no SnackBar', (tester) async {
      await _pumpPage(tester);
      await openDetail(tester);
      _repository.writeFailure = const AppFailure.offline();

      await confirmDelete(tester);

      expect(_inDetail(find.text(_deleteFailed)), findsOneWidget);
      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(_repository.events, hasLength(1));
    });

    testWidgets('a forbidden delete says the calendar is read-only', (
      tester,
    ) async {
      await _pumpPage(tester);
      await openDetail(tester);
      _repository.writeFailure = const AppFailure.forbidden();

      await confirmDelete(tester);

      expect(_inDetail(find.text(_readOnly)), findsOneWidget);
      expect(_inDetail(find.text(_deleteFailed)), findsNothing);
      expect(_deleteEnabled(tester), isTrue);
    });

    testWidgets('trying again clears the message and closes the sheet', (
      tester,
    ) async {
      await _pumpPage(tester);
      await openDetail(tester);
      _repository.writeFailure = const AppFailure.offline();
      await confirmDelete(tester);
      expect(_inDetail(find.text(_deleteFailed)), findsOneWidget);

      _repository.writeFailure = null;
      await confirmDelete(tester);

      expect(find.byType(EventDetailSheet), findsNothing);
      expect(find.text('Dentist Visit'), findsNothing);
      expect(_repository.events, isEmpty);
    });

    testWidgets('cancelling the confirmation shows no message and makes no '
        'call', (tester) async {
      await _pumpPage(tester);
      await openDetail(tester);

      await _tapText(tester, 'Delete event');
      await tester.tap(
        find.descendant(
          of: find.byType(CupertinoAlertDialog),
          matching: find.text('Cancel'),
        ),
      );
      await tester.pumpAndSettle();

      expect(_repository.writeCalls, 0);
      expect(find.text(_deleteFailed), findsNothing);
      expect(find.byType(EventDetailSheet), findsOneWidget);
    });

    testWidgets('the delete message is announced (live region)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pumpPage(tester);
      await openDetail(tester);
      _repository.writeFailure = const AppFailure.offline();
      await confirmDelete(tester);

      final node = tester.getSemantics(find.text(_deleteFailed));
      expect(node.flagsCollection.isLiveRegion, isTrue);
      handle.dispose();
    });
  });

  group('EventDetailSheet Delete while deleting', () {
    Finder dialogAction(String label) => find.descendant(
      of: find.byType(CupertinoAlertDialog),
      matching: find.text(label),
    );

    testWidgets('is disabled while the delete runs, and a second tap opens no '
        'dialog and deletes once', (tester) async {
      await _pumpPage(tester);
      await _tapText(tester, 'Dentist Visit');
      _repository.gate = Completer<void>();

      await _tapText(tester, 'Delete event');
      await tester.tap(dialogAction('Delete'));
      // Let the dialog close while the delete stays gated.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(CupertinoAlertDialog), findsNothing);

      expect(_repository.writeCalls, 1);
      expect(_deleteEnabled(tester), isFalse);

      await tester.tap(find.text('Delete event'), warnIfMissed: false);
      await tester.pump();
      expect(find.byType(CupertinoAlertDialog), findsNothing);
      expect(_repository.writeCalls, 1);

      _repository.gate!.complete();
      await tester.pumpAndSettle();

      expect(_repository.writeCalls, 1);
      expect(find.byType(EventDetailSheet), findsNothing);
      expect(_repository.events, isEmpty);
    });

    testWidgets('is disabled while the confirmation dialog is open', (
      tester,
    ) async {
      await _pumpPage(tester);
      await _tapText(tester, 'Dentist Visit');

      await _tapText(tester, 'Delete event');

      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      expect(_deleteEnabled(tester), isFalse);
      expect(_repository.writeCalls, 0);
    });

    testWidgets('cancelling the confirmation enables Delete again', (
      tester,
    ) async {
      await _pumpPage(tester);
      await _tapText(tester, 'Dentist Visit');
      await _tapText(tester, 'Delete event');

      await tester.tap(dialogAction('Cancel'));
      await tester.pumpAndSettle();

      expect(_deleteEnabled(tester), isTrue);
      expect(_repository.writeCalls, 0);

      // A fresh tap opens the dialog again.
      await _tapText(tester, 'Delete event');
      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    });

    testWidgets('a forbidden result shows the read-only message and enables '
        'Delete again', (tester) async {
      await _pumpPage(tester);
      await _tapText(tester, 'Dentist Visit');
      _repository.gate = Completer<void>();
      _repository.writeFailure = const AppFailure.forbidden();

      await _tapText(tester, 'Delete event');
      await tester.tap(dialogAction('Delete'));
      // Let the dialog close while the delete stays gated.
      await tester.pump(const Duration(milliseconds: 500));
      expect(_deleteEnabled(tester), isFalse);

      _repository.gate!.complete();
      await tester.pumpAndSettle();

      expect(_inDetail(find.text(_readOnly)), findsOneWidget);
      expect(_inDetail(find.text(_deleteFailed)), findsNothing);
      expect(_deleteEnabled(tester), isTrue);
      expect(find.byType(EventDetailSheet), findsOneWidget);
    });

    testWidgets('another failure shows the delete-failed message and enables '
        'Delete again', (tester) async {
      await _pumpPage(tester);
      await _tapText(tester, 'Dentist Visit');
      _repository.gate = Completer<void>();
      _repository.writeFailure = const AppFailure.offline();

      await _tapText(tester, 'Delete event');
      await tester.tap(dialogAction('Delete'));
      // Let the dialog close while the delete stays gated.
      await tester.pump(const Duration(milliseconds: 500));
      expect(_deleteEnabled(tester), isFalse);

      _repository.gate!.complete();
      await tester.pumpAndSettle();

      expect(_inDetail(find.text(_deleteFailed)), findsOneWidget);
      expect(_inDetail(find.text(_readOnly)), findsNothing);
      expect(_deleteEnabled(tester), isTrue);
    });
  });
}
