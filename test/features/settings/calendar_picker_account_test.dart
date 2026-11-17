// The Calendars page's account state (V-SET-8, V-SET-9, V-SET-11): each
// connection state reads in its source row and selecting the row calls the
// right accounts method; "Disconnect <source>" asks first; the admin-consent
// line; the Apple access actions. (Before Settings v2 this was the account
// section of the calendar picker; the picker is now checkbox rows only.)
//
// The pages run inside the real app at `/home/settings/calendars`, so the
// toasts of a failed connect or disconnect show through the app's `ToastHost`.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/settings/pages/calendars_settings_page.dart';
import 'package:navigatemyday/features/settings/providers/calendar_access_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/app_radio_row.dart';

import '../../fixtures/settings_fixtures.dart';
import '../../support/app_harness.dart';
import '../../support/calendar_test_overrides.dart';
import 'support/settings_test_support.dart';

const _adminConsent = AppFailure.forbidden(
  serverCode: 'admin_consent_required',
);
const _adminConsentLine =
    'Your organization needs to approve NavigateMyDay. Ask your IT admin.';

/// The Calendars page over [connection] for [source], which is made the active
/// source. Starts at iOS (Apple Calendar exists there only).
Future<TestSettings> _pump(
  WidgetTester tester,
  CalendarSource source,
  CalendarConnection connection, {
  AppFailure? lastFailure,
  CalendarPermissionState permission = CalendarPermissionState.fullAccess,
  Size size = const Size(800, 1600),
  double textScale = 1.0,
}) async {
  final settings = TestSettings(
    settings: fxDemoSettings(activeSource: source),
    permissions: FakePermissionService(calendar: permission),
    calendar: fxCalendar(
      accounts: {
        ...fxConnectedAccounts(),
        source: fxStatus(source, connection, lastFailure: lastFailure),
      },
    ),
  );
  await pumpAppAt(
    tester,
    settings.container,
    location: AppRoutes.settingsCalendars,
    size: size,
    textScale: textScale,
  );
  expect(find.byType(CalendarsSettingsPage), findsOneWidget);
  return settings;
}

FakeCalendarAccounts _accounts(TestSettings s) => s.calendar.accounts;

Finder _pressableOf(String label) => find
    .ancestor(of: find.text(label), matching: find.byType(AppPressable))
    .first;

Finder _rowOf(String label) => find
    .ancestor(of: find.text(label), matching: find.byType(AppRadioRow))
    .first;

/// Lets the error toast (and its timer) run out: the app's toast controller
/// outlives the unmounted tree in these tests.
Future<void> _drainToasts(WidgetTester tester) =>
    tester.pump(const Duration(seconds: 30));

/// Taps the `AppButton` / text button whose label is [label].
Future<void> _tapLabel(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  group('Calendars page: Google and Microsoft account rows', () {
    testWidgetsOn(
      'V-SET-8: a signed-out source reads "Not connected"; selecting its row '
      'calls connect, then it is active and shows the account',
      (tester) async {
        final s = await _pump(
          tester,
          CalendarSource.google,
          CalendarConnection.signedOut,
        );
        expect(find.text('Not connected'), findsOneWidget);
        expect(find.text('Disconnect Google'), findsNothing);
        expect(find.text('Connect Google'), findsNothing);

        await _tapLabel(tester, 'Google');

        expect(_accounts(s).connectCalls, [CalendarSource.google]);
        expect(s.activeSource, CalendarSource.google);
        // Signed in: the account label and Disconnect replace the state.
        expect(find.text('Not connected'), findsNothing);
        expect(find.text('google@example.test'), findsOneWidget);
        expect(find.text('Disconnect Google'), findsOneWidget);
      },
    );

    testWidgetsOn(
      'V-SET-8: selecting a signed-out Microsoft row starts its sign-in',
      (tester) async {
        final s = await _pump(
          tester,
          CalendarSource.microsoft,
          CalendarConnection.signedOut,
        );
        await _tapLabel(tester, 'Microsoft');
        expect(_accounts(s).connectCalls, [CalendarSource.microsoft]);
        expect(s.activeSource, CalendarSource.microsoft);
      },
    );

    testWidgetsOn(
      'V-SET-8: while sign-in runs the row reads "Connecting…" and a second '
      'tap does not start another; then the account shows',
      (tester) async {
        final s = await _pump(
          tester,
          CalendarSource.google,
          CalendarConnection.signedOut,
        );
        _accounts(s).connectGate = Completer<void>();

        await tester.tap(find.text('Google'));
        await tester.pump();

        expect(find.text('Connecting…'), findsOneWidget);
        expect(find.text('Not connected'), findsNothing);
        expect(find.text('Disconnect Google'), findsNothing);
        // Busy: tapping it does not start another sign-in.
        await tester.tap(find.text('Google'));
        await tester.pump();
        expect(_accounts(s).connectCalls, hasLength(1));

        _accounts(s).connectGate!.complete();
        await tester.pumpAndSettle();
        expect(find.text('Connecting…'), findsNothing);
        expect(find.text('google@example.test'), findsOneWidget);
      },
    );

    testWidgetsOn(
      'V-SET-8: selecting a connected source makes it active without '
      'connecting, and each keeps its own state',
      (tester) async {
        final s = await _pump(
          tester,
          CalendarSource.google,
          CalendarConnection.signedOut,
        );
        await _tapLabel(tester, 'Microsoft');
        expect(s.activeSource, CalendarSource.microsoft);
        expect(_accounts(s).connectCalls, isEmpty);
        // Google is still signed out.
        expect(find.text('Not connected'), findsOneWidget);
        expect(find.text('microsoft@example.test'), findsOneWidget);
      },
    );

    testWidgetsOn('V-SET-9: a connected source shows its account label and '
        '"Disconnect <source>"', (tester) async {
      await _pump(tester, CalendarSource.google, CalendarConnection.connected);
      expect(find.text('google@example.test'), findsOneWidget);
      expect(find.text('Disconnect Google'), findsOneWidget);
      expect(find.text('Disconnect Microsoft'), findsOneWidget);
      // Apple has no in-app disconnect.
      expect(find.text('Disconnect Apple'), findsNothing);
      expect(find.text('Connect Google'), findsNothing);
    });

    testWidgetsOn(
      'V-SET-9: Disconnect asks first; Cancel keeps the account and does not '
      'call',
      (tester) async {
        final s = await _pump(
          tester,
          CalendarSource.google,
          CalendarConnection.connected,
        );
        await _tapLabel(tester, 'Disconnect Google');

        expect(find.text('Remove calendar account?'), findsOneWidget);
        expect(
          find.text(
            'Events from Google will disappear from NavigateMyDay. '
            'Nothing is deleted from your calendar.',
          ),
          findsOneWidget,
        );
        expect(_accounts(s).disconnectCalls, isEmpty);

        await tapAppButton(tester, 'Cancel');

        expect(find.text('Remove calendar account?'), findsNothing);
        expect(_accounts(s).disconnectCalls, isEmpty);
        expect(find.text('google@example.test'), findsOneWidget);
      },
    );

    testWidgetsOn(
      'V-SET-9: confirming Remove calls disconnect; the source then reads '
      '"Not connected" and its Disconnect action is gone',
      (tester) async {
        final s = await _pump(
          tester,
          CalendarSource.google,
          CalendarConnection.connected,
        );
        await _tapLabel(tester, 'Disconnect Google');
        await tapAppButton(tester, 'Remove');

        expect(_accounts(s).disconnectCalls, [CalendarSource.google]);
        expect(find.text('Not connected'), findsOneWidget);
        expect(find.text('google@example.test'), findsNothing);
        expect(find.text('Disconnect Google'), findsNothing);
      },
    );

    testWidgetsOn(
      'V-SET-9: a failed Disconnect shows the error toast and keeps the '
      'account',
      (tester) async {
        final s = await _pump(
          tester,
          CalendarSource.google,
          CalendarConnection.connected,
        );
        _accounts(s).disconnectResult = const Err(AppFailure.offline());

        await _tapLabel(tester, 'Disconnect Google');
        await tapAppButton(tester, 'Remove');

        expect(find.text("Couldn't disconnect. Try again."), findsOneWidget);
        expect(find.text('google@example.test'), findsOneWidget);
        await _drainToasts(tester);
      },
    );

    testWidgetsOn(
      'V-SET-8: a source that needs sign-in reads "Needs sign-in" and '
      'selecting its row signs in again',
      (tester) async {
        final s = await _pump(
          tester,
          CalendarSource.google,
          CalendarConnection.needsReauth,
        );
        expect(find.text('Needs sign-in'), findsOneWidget);
        // A Google/Microsoft account that needs sign-in can still be removed
        // (V-SET-9).
        expect(find.text('Disconnect Google'), findsOneWidget);
        expect(find.text('Connect Google'), findsNothing);

        await _tapLabel(tester, 'Google');
        expect(_accounts(s).connectCalls, [CalendarSource.google]);
      },
    );

    testWidgetsOn(
      'V-SET-11: needing sign-in because the organization has not approved '
      'the app also shows the admin-consent line',
      (tester) async {
        await _pump(
          tester,
          CalendarSource.microsoft,
          CalendarConnection.needsReauth,
          lastFailure: _adminConsent,
        );
        expect(find.text(_adminConsentLine), findsOneWidget);
        expect(find.text('Needs sign-in'), findsOneWidget);
      },
    );

    testWidgetsOn(
      'V-SET-11: signed out after an admin-consent refusal shows the line '
      'above the source rows',
      (tester) async {
        await _pump(
          tester,
          CalendarSource.microsoft,
          CalendarConnection.signedOut,
          lastFailure: _adminConsent,
        );
        final line = find.text(_adminConsentLine);
        expect(line, findsOneWidget);
        expect(
          tester.getTopLeft(line).dy,
          lessThan(tester.getTopLeft(find.text('Microsoft')).dy),
        );
      },
    );

    testWidgetsOn('V-SET-11: no admin-consent line for other failures', (
      tester,
    ) async {
      await _pump(
        tester,
        CalendarSource.microsoft,
        CalendarConnection.signedOut,
        lastFailure: const AppFailure.forbidden(serverCode: 'other'),
      );
      expect(find.textContaining('Ask your IT admin'), findsNothing);
    });

    testWidgetsOn(
      'V-SET-8: a source whose sync is not configured reads "Not connected" '
      'and offers no Disconnect',
      (tester) async {
        await _pump(
          tester,
          CalendarSource.google,
          CalendarConnection.notConfigured,
        );
        expect(find.text('Not connected'), findsOneWidget);
        expect(find.text('Disconnect Google'), findsNothing);
        expect(find.text('Connect Google'), findsNothing);
        expect(find.text('Sign in again'), findsNothing);
      },
    );

    testWidgetsOn(
      'V-SET-8: a failed sign-in shows the error toast and keeps the '
      'previous source; a cancelled one shows nothing',
      (tester) async {
        final s = await _pump(
          tester,
          CalendarSource.google,
          CalendarConnection.connected,
        );
        s.container
            .read(settingsNotifierProvider.notifier)
            .setActiveSource(CalendarSource.google);
        _accounts(
          s,
        ).setConnection(CalendarSource.microsoft, CalendarConnection.signedOut);
        await tester.pumpAndSettle();

        _accounts(s).connectResult = const Err(AppFailure.cancelled());
        await _tapLabel(tester, 'Microsoft');
        expect(
          find.text("Couldn't connect. Check your connection and try again."),
          findsNothing,
        );
        expect(s.activeSource, CalendarSource.google);

        _accounts(s).connectResult = const Err(AppFailure.offline());
        await _tapLabel(tester, 'Microsoft');
        expect(
          find.text("Couldn't connect. Check your connection and try again."),
          findsOneWidget,
        );
        expect(s.activeSource, CalendarSource.google);
        await _drainToasts(tester);
      },
    );

    testWidgetsOn(
      'V-SET-11: a sign-in refused for admin consent shows no error toast, '
      'only the admin-consent line',
      (tester) async {
        final s = await _pump(
          tester,
          CalendarSource.microsoft,
          CalendarConnection.signedOut,
        );
        _accounts(s).connectResult = const Err(_adminConsent);
        await _tapLabel(tester, 'Microsoft');
        expect(
          find.text("Couldn't connect. Check your connection and try again."),
          findsNothing,
        );
        expect(find.text(_adminConsentLine), findsOneWidget);
      },
    );
  });

  group('Calendars page: Apple Calendar', () {
    testWidgetsOn(
      'V-SET-8: a signed-out Apple row reads "Not connected"; selecting it '
      'asks the OS (connect) and reads the status again; Manage in iOS '
      'Settings is there',
      (tester) async {
        final s = await _pump(
          tester,
          CalendarSource.apple,
          CalendarConnection.signedOut,
          permission: CalendarPermissionState.notDetermined,
        );
        expect(find.text('Not connected'), findsOneWidget);
        expect(find.text('Manage in iOS Settings'), findsOneWidget);
        expect(find.text('Allow calendar access'), findsNothing);
        expect(find.text('Connect Apple'), findsNothing);
        expect(find.text('Disconnect Apple'), findsNothing);

        await _tapLabel(tester, 'Apple');
        expect(_accounts(s).connectCalls, [CalendarSource.apple]);
        // The OS status is read again after the prompt.
        expect(s.permissions.resumeCalls, 1);
      },
    );

    testWidgetsOn(
      'V-SET-8: a denied Apple connection while the OS can still be asked is '
      'also asked by selecting the row',
      (tester) async {
        final s = await _pump(
          tester,
          CalendarSource.apple,
          CalendarConnection.denied,
          permission: CalendarPermissionState.notDetermined,
        );
        expect(find.text('Allow calendar access'), findsNothing);
        await _tapLabel(tester, 'Apple');
        expect(_accounts(s).connectCalls, [CalendarSource.apple]);
      },
    );

    testWidgetsOn('V-SET-9: a connected Apple row shows the account and only '
        '"Manage in iOS Settings" (no Disconnect)', (tester) async {
      final s = await _pump(
        tester,
        CalendarSource.apple,
        CalendarConnection.connected,
      );
      expect(find.text('apple@example.test'), findsOneWidget);
      expect(find.text('Disconnect Apple'), findsNothing);
      expect(find.text('Allow calendar access'), findsNothing);

      await _tapLabel(tester, 'Manage in iOS Settings');
      expect(s.permissions.openSettingsCalls, 1);
    });

    testWidgetsOn(
      'V-SET-11: denied access shows the restricted banner with Fix access '
      'and Manage in iOS Settings',
      (tester) async {
        await _pump(
          tester,
          CalendarSource.apple,
          CalendarConnection.denied,
          permission: CalendarPermissionState.denied,
        );
        expect(find.text('Allow calendar access'), findsNothing);
        expect(find.text('Manage in iOS Settings'), findsOneWidget);
        expect(find.text('Calendar access is restricted'), findsOneWidget);
        expect(find.text('Fix access'), findsOneWidget);
      },
    );

    testWidgetsOn('V-SET-8: while the Apple account is being checked its row '
        'reads "Checking…" and Manage in iOS Settings stays', (tester) async {
      await _pump(tester, CalendarSource.apple, CalendarConnection.connecting);
      expect(find.text('Checking…'), findsOneWidget);
      expect(find.text('Manage in iOS Settings'), findsOneWidget);
    });

    testWidgetsOn('V-SET-11: Apple has no admin-consent line even after such '
        'a failure', (tester) async {
      await _pump(
        tester,
        CalendarSource.apple,
        CalendarConnection.signedOut,
        lastFailure: _adminConsent,
        permission: CalendarPermissionState.notDetermined,
      );
      expect(find.textContaining('Ask your IT admin'), findsNothing);
    });
  });

  group('Calendars page accessibility', () {
    testWidgetsOn('V-SET-9, A11Y-SET-7: the account actions and source rows '
        'are at least 48 dp and labelled', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, CalendarSource.google, CalendarConnection.connected);
      // Buttons wrap their label in the pressable; a source row lays its
      // pressable over the row, so the row itself is measured.
      final targets = <String, Finder Function(String)>{
        'Disconnect Google': (l) => _pressableOf(l),
        'Disconnect Microsoft': (l) => _pressableOf(l),
        'Manage in iOS Settings': (l) => _pressableOf(l),
        'Google': (l) => _rowOf(l),
        'Microsoft': (l) => _rowOf(l),
        'Apple': (l) => _rowOf(l),
      };
      for (final MapEntry(key: label, value: finder) in targets.entries) {
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        final size = tester.getSize(finder(label));
        expect(size.height, greaterThanOrEqualTo(48), reason: label);
        expect(size.width, greaterThanOrEqualTo(48), reason: label);
        expect(
          find.bySemanticsLabel(RegExp(label)),
          findsWidgets,
          reason: label,
        );
      }
      handle.dispose();
    });

    testWidgetsOn('renders without overflow at a 2.0 text scale', (
      tester,
    ) async {
      await _pump(
        tester,
        CalendarSource.google,
        CalendarConnection.needsReauth,
        lastFailure: _adminConsent,
        size: const Size(390, 844),
        textScale: 2.0,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Needs sign-in'), findsOneWidget);
    });
  });
}
