// M15 Events a11y: 48 dp targets in the detail and editor sheets, the
// Maps-failed SnackBar above the detail sheet, and sheet dismissal.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/maps/maps_launcher_provider.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/events/widgets/event_editor_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import '../../fixtures/announce_fixtures.dart';
import '../../fixtures/events_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';

final _l10n = fxL10n();

late FakeMapsLauncher _maps;

Future<void> _pump(
  WidgetTester tester, {
  double width = 390,
  double textScale = 1.0,
}) async {
  _maps = FakeMapsLauncher(result: false);
  final repository = FakeCalendarSyncRepository(
    events: [
      fixtureEvent(
        id: 'visit',
        title: 'Dentist Visit',
        location: '1 Main St',
        startsAt: fixtureDay(0, 10),
        endsAt: fixtureDay(0, 11),
      ),
    ],
  );
  final container = ProviderContainer(
    overrides: [
      ...fxPlacesOverrides(),
      ...fxSettingsOverrides(settings: fxDemoSettings()),
      ...fxAnnounceOverrides(),
      mapsLauncherProvider.overrideWithValue(_maps),
      clockProvider.overrideWithValue(FixedClock(eventsFixtureNow)),
      ...fxCalendar(repository: repository).overrides,
    ],
  );
  addTearDown(container.dispose);
  tester.view.physicalSize = Size(width * 3, 2532);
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

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).first);
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

Future<void> _openDetail(WidgetTester tester) async {
  await _pump(tester);
  await _tapText(tester, 'Dentist Visit');
}

Future<void> _openEditor(WidgetTester tester) async {
  await _openDetail(tester);
  await _tapText(tester, 'Edit');
}

Finder _buttonWith(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(CupertinoButton));

void _expectAtLeast48(WidgetTester tester, Finder f) {
  expect(f, findsOneWidget);
  final size = tester.getSize(f);
  expect(size.width, greaterThanOrEqualTo(AppSizes.minTapTarget));
  expect(size.height, greaterThanOrEqualTo(AppSizes.minTapTarget));
}

void main() {
  group('Event detail sheet tap targets', () {
    testWidgets('meet the Android and iOS tap target guidelines', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _openDetail(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('Close, Edit and Delete are at least 48 dp', (tester) async {
      await _openDetail(tester);
      _expectAtLeast48(tester, _buttonWith('Close'));
      _expectAtLeast48(tester, _buttonWith('Edit'));
      await tester.ensureVisible(find.text('Delete event'));
      _expectAtLeast48(tester, _buttonWith('Delete event'));
    });
  });

  group('Event editor sheet tap targets', () {
    testWidgets('meet the Android and iOS tap target guidelines', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _openEditor(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('Save and the clear-location icon are at least 48 dp', (
      tester,
    ) async {
      await _openEditor(tester);
      _expectAtLeast48(tester, _buttonWith('Save'));
      final clear = find.ancestor(
        of: find.byIcon(AppIcons.clear.regular),
        matching: find.byType(SizedBox),
      );
      expect(clear, findsWidgets);
      final size = tester.getSize(clear.first);
      expect(size.width, greaterThanOrEqualTo(AppSizes.minTapTarget));
      expect(size.height, greaterThanOrEqualTo(AppSizes.minTapTarget));
    });
  });

  group('Event detail sheet Maps failure', () {
    testWidgets('shows the SnackBar above the open sheet, hit-testable', (
      tester,
    ) async {
      await _openDetail(tester);
      await tester.ensureVisible(find.text('Start directions'));
      await tester.tap(find.text('Start directions'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(_maps.calls, isNotEmpty);
      final text = find.text(_l10n.mapsOpenFailed);
      expect(text, findsOneWidget);
      expect(find.byType(EventDetailSheet), findsOneWidget);

      final target = tester.renderObject(text);
      final hit = tester.hitTestOnBinding(tester.getCenter(text));
      expect(
        hit.path.any((entry) => identical(entry.target, target)),
        isTrue,
        reason: 'the SnackBar text must be the hit target, not covered',
      );
    });
  });

  group('Event detail sheet dismissal', () {
    testWidgets('a tap outside the sheet closes it', (tester) async {
      await _openDetail(tester);
      expect(find.byType(EventDetailSheet), findsOneWidget);
      await tester.tapAt(const Offset(195, 30));
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailSheet), findsNothing);
    });

    testWidgets('a drag down closes it', (tester) async {
      await _openDetail(tester);
      await tester.fling(
        find.text('Travel mode override'),
        const Offset(0, 600),
        2000,
      );
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailSheet), findsNothing);
    });

    testWidgets('a tap inside the sheet content keeps it open', (tester) async {
      await _openDetail(tester);
      await tester.tap(find.text('Travel mode override'));
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailSheet), findsOneWidget);
      await tester.tapAt(tester.getCenter(find.byType(Divider).first));
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailSheet), findsOneWidget);
    });
  });

  group('Event detail sheet semantics', () {
    testWidgets('adds no unlabeled sheet-wide tap node and keeps Close '
        'reachable', (tester) async {
      final handle = tester.ensureSemantics();
      await _openDetail(tester);

      final offenders = <String>[];
      void walk(SemanticsNode node) {
        final data = node.getSemanticsData();
        final isTap = data.hasAction(SemanticsAction.tap);
        final unlabeled =
            data.label.isEmpty && data.value.isEmpty && data.hint.isEmpty;
        // A node as wide as the screen (the sheet and its backdrop are).
        if (isTap && unlabeled && node.rect.width >= 390) {
          offenders.add('$node');
        }
        node.visitChildren((c) {
          walk(c);
          return true;
        });
      }

      walk(tester.getSemantics(find.byType(EventDetailSheet)));
      expect(offenders, isEmpty);

      final close = find.bySemanticsLabel('Close');
      expect(close, findsOneWidget);
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailSheet), findsNothing);
      handle.dispose();
    });
  });

  group('Events header at a 2.0 text scale on 320 dp', () {
    testWidgets('shows the l10n title in at most 2 lines and a 48 dp add '
        'button', (tester) async {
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
    testWidgets('opens from the detail sheet', (tester) async {
      await _openEditor(tester);
      expect(find.byType(EventEditorSheet), findsOneWidget);
    });
  });
}
