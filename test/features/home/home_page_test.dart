import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/home/home_page.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/places/places_page.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';
import 'package:navigatemyday/main.dart';

void main() {
  group('HomePage & NavigateMyDayApp Widget Tests', () {
    testWidgets(
      'renders Next Up header, Route all (3) pill, and hero card with Dentist Appointment',
      (WidgetTester tester) async {
        await tester.pumpWidget(const NavigateMyDayApp());
        await tester.pumpAndSettle();

        expect(find.text('Next Up'), findsWidgets);
        expect(find.text('Route all (3)'), findsOneWidget);
        expect(find.text('Leave by 1:42 PM'), findsOneWidget);
        expect(find.text('Dentist Appointment'), findsOneWidget);
        expect(find.text('Start directions'), findsOneWidget);
      },
    );

    testWidgets(
      'renders LATER TODAY section with Pharmacy Pickup, Dinner with Alex, and Go buttons',
      (WidgetTester tester) async {
        await tester.pumpWidget(const NavigateMyDayApp());
        await tester.pumpAndSettle();

        expect(find.text('LATER TODAY'), findsOneWidget);
        expect(find.text('Pharmacy Pickup'), findsOneWidget);
        expect(find.text('Dinner with Alex'), findsOneWidget);
        expect(find.text('Go'), findsNWidgets(2));
      },
    );

    testWidgets(
      'tapping Start directions shows SnackBar starting directions confirmation',
      (WidgetTester tester) async {
        await tester.pumpWidget(const NavigateMyDayApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Start directions'));
        await tester.pump();

        expect(
          find.text('Starting directions to Dentist Appointment...'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'when HomeController.clearStopsForPreview() is called, renders You are all clear for today empty state',
      (WidgetTester tester) async {
        final controller = HomeController();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: HomePage(controller: controller),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verify initial stops present
        expect(find.text('Dentist Appointment'), findsOneWidget);
        expect(find.text('Route all (3)'), findsOneWidget);

        // Clear stops to trigger empty state
        controller.clearStopsForPreview();
        await tester.pumpAndSettle();

        expect(find.text("You're all clear for today"), findsOneWidget);
        expect(
          find.text("No remaining stops with addresses on today's schedule."),
          findsOneWidget,
        );
        expect(find.text('View Events'), findsOneWidget);
        expect(find.text('Saved Places'), findsOneWidget);
        expect(find.text('Dentist Appointment'), findsNothing);
        expect(find.text('Route all (3)'), findsNothing);
      },
    );

    testWidgets(
      'tapping Events, Places, Settings tabs in AppShell switches views cleanly',
      (WidgetTester tester) async {
        await tester.pumpWidget(const NavigateMyDayApp());
        await tester.pumpAndSettle();

        final indexedStackFinder = find.byType(IndexedStack);
        expect(indexedStackFinder, findsOneWidget);

        IndexedStack stack = tester.widget(indexedStackFinder);
        expect(stack.index, equals(0));

        // Switch to Events tab
        await tester.tap(find.widgetWithText(InkResponse, 'Events'));
        await tester.pumpAndSettle();

        stack = tester.widget(indexedStackFinder);
        expect(stack.index, equals(1));
        expect(
          find.byType(EventsPage),
          findsOneWidget,
        );

        // Switch to Places tab
        await tester.tap(find.widgetWithText(InkResponse, 'Places'));
        await tester.pumpAndSettle();

        stack = tester.widget(indexedStackFinder);
        expect(stack.index, equals(2));
        expect(
          find.byType(PlacesPage),
          findsOneWidget,
        );

        // Switch to Settings tab
        await tester.tap(find.widgetWithText(InkResponse, 'Settings'));
        await tester.pumpAndSettle();

        stack = tester.widget(indexedStackFinder);
        expect(stack.index, equals(3));
        expect(
          find.byType(SettingsPage),
          findsOneWidget,
        );

        // Switch back to Next Up tab
        await tester.tap(find.widgetWithText(InkResponse, 'Next Up'));
        await tester.pumpAndSettle();

        stack = tester.widget(indexedStackFinder);
        expect(stack.index, equals(0));
        expect(find.text('Dentist Appointment'), findsOneWidget);
      },
    );
  });
}
