// The calendar picker's account section: each connection state renders the
// right control and calls the right accounts method; disconnect asks first;
// the admin-consent line; the Apple access buttons.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/settings/calendar_picker_page.dart';
import 'package:navigatemyday/features/settings/providers/calendar_access_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';
import 'support/settings_test_support.dart';

const _adminConsent = AppFailure.forbidden(
  serverCode: 'admin_consent_required',
);

/// The picker over [connection] for [source], which is made the active
/// source. Starts at [platform] (Apple Calendar exists on iOS only).
Future<TestSettings> _pump(
  WidgetTester tester,
  CalendarSource source,
  CalendarConnection connection, {
  AppFailure? lastFailure,
  CalendarPermissionState permission = CalendarPermissionState.fullAccess,
  // The Connecting state shows a progress indicator, which never settles.
  bool settle = true,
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
  await useTallSurface(tester);
  await tester.pumpWidget(settings.app(const CalendarPickerPage()));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return settings;
}

FakeCalendarAccounts _accounts(TestSettings s) => s.calendar.accounts;

Finder get _accountHeader => find.text('ACCOUNT');

void main() {
  group('account section (Google)', () {
    testWidgetsOn('signedOut shows Connect Google and calls connect', (
      tester,
    ) async {
      final s = await _pump(
        tester,
        CalendarSource.google,
        CalendarConnection.signedOut,
      );
      expect(_accountHeader, findsOneWidget);
      expect(find.text('Connect Google'), findsOneWidget);
      expect(find.text('Disconnect'), findsNothing);

      await tester.tap(find.text('Connect Google'));
      await tester.pumpAndSettle();

      expect(_accounts(s).connectCalls, [CalendarSource.google]);
      // Signed in: the account and Disconnect replace the button.
      expect(find.text('Connect Google'), findsNothing);
      expect(find.text('google@example.test'), findsOneWidget);
      expect(find.text('Disconnect'), findsOneWidget);
    });

    testWidgetsOn('Microsoft signedOut says Connect Microsoft', (tester) async {
      final s = await _pump(
        tester,
        CalendarSource.microsoft,
        CalendarConnection.signedOut,
      );
      await tester.tap(find.text('Connect Microsoft'));
      await tester.pumpAndSettle();
      expect(_accounts(s).connectCalls, [CalendarSource.microsoft]);
    });

    testWidgetsOn(
      'connecting shows a disabled Connecting button while sign-in runs, '
      'then the account',
      (tester) async {
        final s = await _pump(
          tester,
          CalendarSource.google,
          CalendarConnection.signedOut,
        );
        _accounts(s).connectGate = Completer<void>();

        await tester.tap(find.text('Connect Google'));
        await tester.pump();

        expect(find.text('Connecting…'), findsOneWidget);
        expect(find.text('Connect Google'), findsNothing);
        expect(find.text('Disconnect'), findsNothing);
        // Busy: tapping it does not start another sign-in.
        await tester.tap(find.text('Connecting…'));
        await tester.pump();
        expect(_accounts(s).connectCalls, hasLength(1));

        _accounts(s).connectGate!.complete();
        await tester.pumpAndSettle();
        expect(find.text('Connecting…'), findsNothing);
        expect(find.text('google@example.test'), findsOneWidget);
      },
    );

    testWidgetsOn('connected shows the account label and Disconnect', (
      tester,
    ) async {
      await _pump(tester, CalendarSource.google, CalendarConnection.connected);
      expect(find.text('google@example.test'), findsOneWidget);
      expect(find.text('Disconnect'), findsOneWidget);
      expect(find.text('Connect Google'), findsNothing);
      expect(find.text('Manage in iOS Settings'), findsNothing);
    });

    testWidgetsOn(
      'Disconnect asks first, Cancel keeps the account and does not call',
      (tester) async {
        final s = await _pump(
          tester,
          CalendarSource.google,
          CalendarConnection.connected,
        );
        await tester.tap(find.text('Disconnect'));
        await tester.pumpAndSettle();

        expect(find.text('Disconnect Google?'), findsOneWidget);
        expect(
          find.text(
            'Events from this account will be removed from NavigateMyDay. '
            'Nothing is deleted from your calendar.',
          ),
          findsOneWidget,
        );
        expect(_accounts(s).disconnectCalls, isEmpty);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        expect(find.text('Disconnect Google?'), findsNothing);
        expect(_accounts(s).disconnectCalls, isEmpty);
        expect(find.text('google@example.test'), findsOneWidget);
      },
    );

    testWidgetsOn(
      'confirming Disconnect calls disconnect and shows Connect again',
      (tester) async {
        final s = await _pump(
          tester,
          CalendarSource.google,
          CalendarConnection.connected,
        );
        await tester.tap(find.text('Disconnect'));
        await tester.pumpAndSettle();
        // The dialog's destructive action (the section's own button is behind
        // the dialog).
        await tester.tap(
          find.descendant(
            of: find.byType(CupertinoAlertDialog),
            matching: find.text('Disconnect'),
          ),
        );
        await tester.pumpAndSettle();

        expect(_accounts(s).disconnectCalls, [CalendarSource.google]);
        expect(find.text('Connect Google'), findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);
      },
    );

    testWidgetsOn('a failed Disconnect shows a message and keeps the account', (
      tester,
    ) async {
      final s = await _pump(
        tester,
        CalendarSource.google,
        CalendarConnection.connected,
      );
      _accounts(s).disconnectResult = const Err(AppFailure.offline());

      await tester.tap(find.text('Disconnect'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(CupertinoAlertDialog),
          matching: find.text('Disconnect'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Couldn't disconnect. Try again."), findsOneWidget);
      expect(find.text('google@example.test'), findsOneWidget);
    });

    testWidgetsOn('needsReauth shows the expired notice and Sign in again', (
      tester,
    ) async {
      final s = await _pump(
        tester,
        CalendarSource.google,
        CalendarConnection.needsReauth,
      );
      expect(find.text('Your Google sign-in expired.'), findsOneWidget);
      expect(find.text('Sign in again'), findsOneWidget);
      expect(find.text('Disconnect'), findsNothing);
      expect(find.text('Connect Google'), findsNothing);

      await tester.tap(find.text('Sign in again'));
      await tester.pumpAndSettle();
      expect(_accounts(s).connectCalls, [CalendarSource.google]);
    });

    testWidgetsOn('needsReauth because the organization has not approved the '
        'app also shows the admin-consent line', (tester) async {
      await _pump(
        tester,
        CalendarSource.microsoft,
        CalendarConnection.needsReauth,
        lastFailure: _adminConsent,
      );
      expect(
        find.text(
          'Your organization needs to approve NavigateMyDay. Ask your IT admin.',
        ),
        findsOneWidget,
      );
      expect(find.text('Sign in again'), findsOneWidget);
    });

    testWidgetsOn('signedOut after an admin-consent refusal shows the line '
        'above Connect', (tester) async {
      await _pump(
        tester,
        CalendarSource.microsoft,
        CalendarConnection.signedOut,
        lastFailure: _adminConsent,
      );
      final line = find.text(
        'Your organization needs to approve NavigateMyDay. Ask your IT admin.',
      );
      expect(line, findsOneWidget);
      expect(find.text('Connect Microsoft'), findsOneWidget);
      expect(
        tester.getTopLeft(line).dy,
        lessThan(tester.getTopLeft(find.text('Connect Microsoft')).dy),
      );
    });

    testWidgetsOn('no admin-consent line for other failures', (tester) async {
      await _pump(
        tester,
        CalendarSource.microsoft,
        CalendarConnection.signedOut,
        lastFailure: const AppFailure.forbidden(serverCode: 'other'),
      );
      expect(find.textContaining('Ask your IT admin'), findsNothing);
    });

    testWidgetsOn('notConfigured says sync is not set up and has no button', (
      tester,
    ) async {
      await _pump(
        tester,
        CalendarSource.google,
        CalendarConnection.notConfigured,
      );
      expect(_accountHeader, findsOneWidget);
      expect(find.text("Calendar sync isn't set up yet"), findsWidgets);
      expect(find.text('Connect Google'), findsNothing);
      expect(find.text('Sign in again'), findsNothing);
      expect(find.text('Disconnect'), findsNothing);
    });

    testWidgetsOn('unavailable hides the account section', (tester) async {
      await _pump(
        tester,
        CalendarSource.google,
        CalendarConnection.unavailable,
      );
      expect(_accountHeader, findsNothing);
      expect(find.text('Connect Google'), findsNothing);
    });

    testWidgetsOn(
      'a failed sign-in shows a message; a cancelled one does not',
      (tester) async {
        final s = await _pump(
          tester,
          CalendarSource.google,
          CalendarConnection.signedOut,
        );
        _accounts(s).connectResult = const Err(AppFailure.cancelled());
        await tester.tap(find.text('Connect Google'));
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing);

        _accounts(s).connectResult = const Err(AppFailure.offline());
        await tester.tap(find.text('Connect Google'));
        await tester.pumpAndSettle();
        expect(
          find.text("Couldn't connect. Check your connection and try again."),
          findsOneWidget,
        );
      },
    );

    testWidgetsOn('a sign-in refused for admin consent shows no generic '
        'failure message', (tester) async {
      final s = await _pump(
        tester,
        CalendarSource.microsoft,
        CalendarConnection.signedOut,
      );
      _accounts(s).connectResult = const Err(_adminConsent);
      await tester.tap(find.text('Connect Microsoft'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(
        find.text(
          'Your organization needs to approve NavigateMyDay. Ask your IT admin.',
        ),
        findsOneWidget,
      );
    });

    testWidgetsOn('shows the controls of the active source and follows the '
        'source selector', (tester) async {
      final s = await _pump(
        tester,
        CalendarSource.google,
        CalendarConnection.signedOut,
      );
      expect(find.text('Connect Google'), findsOneWidget);

      s.container
          .read(settingsNotifierProvider.notifier)
          .setActiveSource(CalendarSource.microsoft);
      await tester.pumpAndSettle();

      // Microsoft is connected in this harness.
      expect(find.text('Connect Google'), findsNothing);
      expect(find.text('microsoft@example.test'), findsOneWidget);
    });
  });

  group('account section (Apple Calendar)', () {
    testWidgetsOn(
      'signedOut shows Allow calendar access and Manage in iOS Settings',
      (tester) async {
        final s = await _pump(
          tester,
          CalendarSource.apple,
          CalendarConnection.signedOut,
          permission: CalendarPermissionState.notDetermined,
        );
        expect(find.text('Allow calendar access'), findsOneWidget);
        expect(find.text('Manage in iOS Settings'), findsOneWidget);
        expect(find.text('Connect Apple'), findsNothing);
        expect(find.text('Disconnect'), findsNothing);

        await tester.tap(find.text('Allow calendar access'));
        await tester.pumpAndSettle();
        expect(_accounts(s).connectCalls, [CalendarSource.apple]);
        // The OS status is read again after the prompt.
        expect(s.permissions.resumeCalls, 1);
      },
    );

    testWidgetsOn('connected shows the account and only Manage in iOS '
        'Settings (no Disconnect)', (tester) async {
      final s = await _pump(
        tester,
        CalendarSource.apple,
        CalendarConnection.connected,
      );
      expect(find.text('apple@example.test'), findsOneWidget);
      expect(find.text('Disconnect'), findsNothing);
      expect(find.text('Allow calendar access'), findsNothing);

      await tester.tap(find.text('Manage in iOS Settings'));
      await tester.pumpAndSettle();
      expect(s.permissions.openSettingsCalls, 1);
    });

    testWidgetsOn(
      'denied access shows only Manage in iOS Settings, with the restricted '
      'banner',
      (tester) async {
        await _pump(
          tester,
          CalendarSource.apple,
          CalendarConnection.denied,
          permission: CalendarPermissionState.denied,
        );
        expect(find.text('Allow calendar access'), findsNothing);
        expect(find.text('Manage in iOS Settings'), findsOneWidget);
        expect(find.text('Fix access'), findsOneWidget);
      },
    );

    testWidgetsOn('denied connection while the OS can still be asked shows '
        'Allow calendar access', (tester) async {
      await _pump(
        tester,
        CalendarSource.apple,
        CalendarConnection.denied,
        permission: CalendarPermissionState.notDetermined,
      );
      expect(find.text('Allow calendar access'), findsOneWidget);
      expect(find.text('Manage in iOS Settings'), findsOneWidget);
    });

    testWidgetsOn('connecting shows Connecting and Manage in iOS Settings', (
      tester,
    ) async {
      await _pump(
        tester,
        CalendarSource.apple,
        CalendarConnection.connecting,
        settle: false,
      );
      expect(find.text('Connecting…'), findsOneWidget);
      expect(find.text('Manage in iOS Settings'), findsOneWidget);
    });

    testWidgetsOn('has no admin-consent line even after such a failure', (
      tester,
    ) async {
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

  group('account section accessibility', () {
    testWidgetsOn('its buttons are at least 48 dp and labelled', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      for (final (source, connection, labels) in [
        (
          CalendarSource.google,
          CalendarConnection.signedOut,
          ['Connect Google'],
        ),
        (CalendarSource.google, CalendarConnection.connected, ['Disconnect']),
        (
          CalendarSource.google,
          CalendarConnection.needsReauth,
          ['Sign in again'],
        ),
        (
          CalendarSource.apple,
          CalendarConnection.signedOut,
          ['Allow calendar access', 'Manage in iOS Settings'],
        ),
      ]) {
        await _pump(tester, source, connection);
        for (final label in labels) {
          // The segmented control and the list's switches belong to the page,
          // not to this section; measure the section's own buttons.
          final button = find.ancestor(
            of: find.text(label),
            matching: find.byType(CupertinoButton),
          );
          final size = tester.getSize(button);
          expect(size.height, greaterThanOrEqualTo(48), reason: label);
          expect(size.width, greaterThanOrEqualTo(48), reason: label);
          expect(
            find.bySemanticsLabel(RegExp(label)),
            findsWidgets,
            reason: label,
          );
        }
      }
      handle.dispose();
    });

    testWidgetsOn('renders without overflow at a 2.0 text scale', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final s = TestSettings(
        calendar: fxCalendar(
          accounts: {
            ...fxConnectedAccounts(),
            CalendarSource.google: fxStatus(
              CalendarSource.google,
              CalendarConnection.needsReauth,
              lastFailure: _adminConsent,
            ),
          },
        ),
      );
      await tester.pumpWidget(
        s.scope(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              textScaler: TextScaler.linear(2.0),
            ),
            child: settingsTestApp(const CalendarPickerPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Sign in again'), findsOneWidget);
    });
  });
}
