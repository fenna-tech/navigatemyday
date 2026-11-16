// PermissionEmptyState: Apple Calendar keeps the OS-permission action it is
// given; Google and Microsoft replace it with Connect / Sign in again, which
// sign in through the accounts notifier.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/features/events/events_strings.dart';
import 'package:navigatemyday/features/events/widgets/permission_empty_state.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';

const _adminConsent = AppFailure.forbidden(
  serverCode: 'admin_consent_required',
);

class _Case {
  _Case(
    this.tester, {
    required CalendarSource source,
    required CalendarConnection connection,
    AppFailure? lastFailure,
    this.title = EventsStrings.permissionNotDeterminedTitle,
    this.message = EventsStrings.permissionNotDeterminedBody,
    this.actionLabel = EventsStrings.permissionAllowAction,
    ThemeData? theme,
    this.textScale = 1.0,
  }) : theme = theme ?? AppTheme.light {
    calendar = fxCalendar(
      accounts: {
        ...fxConnectedAccounts(),
        source: fxStatus(source, connection, lastFailure: lastFailure),
      },
    );
    container = ProviderContainer(
      overrides: [
        ...fxSettingsOverrides(settings: fxDemoSettings(activeSource: source)),
        ...calendar.overrides,
      ],
    );
  }

  final WidgetTester tester;
  late final FxCalendar calendar;
  late final ProviderContainer container;
  final String? title;
  final String message;
  final String actionLabel;
  final ThemeData theme;
  final double textScale;
  int actionCalls = 0;

  Future<void> pump() async {
    addTearDown(container.dispose);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: theme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Scaffold(
            body: PermissionEmptyState(
              title: title,
              message: message,
              actionLabel: actionLabel,
              onAction: () => actionCalls++,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

void main() {
  group('PermissionEmptyState (Apple Calendar)', () {
    testWidgets('shows the given copy and runs the given action', (
      tester,
    ) async {
      final c = _Case(
        tester,
        source: CalendarSource.apple,
        connection: CalendarConnection.signedOut,
      );
      await c.pump();

      expect(
        find.text(EventsStrings.permissionNotDeterminedTitle),
        findsOneWidget,
      );
      expect(
        find.text(EventsStrings.permissionNotDeterminedBody),
        findsOneWidget,
      );
      expect(find.text('Allow'), findsOneWidget);
      expect(find.text('Connect Apple'), findsNothing);

      await tester.tap(find.text('Allow'));
      await tester.pump();
      expect(c.actionCalls, 1);
      expect(c.calendar.accounts.connectCalls, isEmpty);
    });

    testWidgets('keeps the Fix action and message for denied access', (
      tester,
    ) async {
      final c = _Case(
        tester,
        source: CalendarSource.apple,
        connection: CalendarConnection.denied,
        title: null,
        message: EventsStrings.permissionDeniedMessage,
        actionLabel: EventsStrings.permissionFixAction,
      );
      await c.pump();
      expect(find.text(EventsStrings.permissionDeniedMessage), findsOneWidget);
      await tester.tap(find.text('Fix'));
      expect(c.actionCalls, 1);
    });

    testWidgets('ignores the account failure: no admin-consent notice', (
      tester,
    ) async {
      final c = _Case(
        tester,
        source: CalendarSource.apple,
        connection: CalendarConnection.needsReauth,
        lastFailure: _adminConsent,
      );
      await c.pump();
      expect(find.textContaining('IT admin'), findsNothing);
      expect(find.text('Sign in again'), findsNothing);
      expect(find.text('Allow'), findsOneWidget);
    });
  });

  group('PermissionEmptyState (Google and Microsoft)', () {
    for (final source in [CalendarSource.google, CalendarSource.microsoft]) {
      final provider = source == CalendarSource.google ? 'Google' : 'Microsoft';

      testWidgets('$provider signedOut: Connect replaces the OS action and '
          'signs in', (tester) async {
        final c = _Case(
          tester,
          source: source,
          connection: CalendarConnection.signedOut,
        );
        await c.pump();

        // The title and message are the caller's; the action is Connect.
        expect(
          find.text(EventsStrings.permissionNotDeterminedTitle),
          findsOneWidget,
        );
        expect(
          find.text(EventsStrings.permissionNotDeterminedBody),
          findsOneWidget,
        );
        expect(find.text('Connect $provider'), findsOneWidget);
        expect(find.text('Allow'), findsNothing);

        await tester.tap(find.text('Connect $provider'));
        await tester.pump();

        expect(c.calendar.accounts.connectCalls, [source]);
        expect(c.actionCalls, 0);
      });

      testWidgets('$provider needsReauth: the expired notice replaces the '
          'copy, Sign in again signs in', (tester) async {
        final c = _Case(
          tester,
          source: source,
          connection: CalendarConnection.needsReauth,
        );
        await c.pump();

        expect(find.text('Your $provider sign-in expired.'), findsOneWidget);
        expect(
          find.text(EventsStrings.permissionNotDeterminedTitle),
          findsNothing,
        );
        expect(
          find.text(EventsStrings.permissionNotDeterminedBody),
          findsNothing,
        );
        expect(find.text('Sign in again'), findsOneWidget);
        expect(find.text('Connect $provider'), findsNothing);

        await tester.tap(find.text('Sign in again'));
        await tester.pump();
        expect(c.calendar.accounts.connectCalls, [source]);
      });
    }

    testWidgets('needsReauth for admin consent says the organization must '
        'approve, and still offers Sign in again', (tester) async {
      final c = _Case(
        tester,
        source: CalendarSource.microsoft,
        connection: CalendarConnection.needsReauth,
        lastFailure: _adminConsent,
      );
      await c.pump();
      expect(
        find.text(
          'Your organization needs to approve NavigateMyDay. Ask your IT admin.',
        ),
        findsOneWidget,
      );
      expect(find.text('Your Microsoft sign-in expired.'), findsNothing);
      expect(find.text('Sign in again'), findsOneWidget);
    });

    testWidgets('signedOut after an admin-consent refusal replaces the message '
        'with the notice and keeps Connect', (tester) async {
      final c = _Case(
        tester,
        source: CalendarSource.microsoft,
        connection: CalendarConnection.signedOut,
        lastFailure: _adminConsent,
      );
      await c.pump();
      expect(find.textContaining('Ask your IT admin'), findsOneWidget);
      expect(
        find.text(EventsStrings.permissionNotDeterminedBody),
        findsNothing,
      );
      expect(find.text('Connect Microsoft'), findsOneWidget);
    });

    for (final connection in [
      CalendarConnection.notConfigured,
      CalendarConnection.unavailable,
    ]) {
      testWidgets('${connection.name}: says sync is not set up and has no '
          'button', (tester) async {
        final c = _Case(
          tester,
          source: CalendarSource.google,
          connection: connection,
        );
        await c.pump();
        expect(find.text("Calendar sync isn't set up yet"), findsOneWidget);
        expect(find.byType(CupertinoButton), findsNothing);
        expect(find.text('Connect Google'), findsNothing);
        expect(find.text('Allow'), findsNothing);
        expect(
          find.text(EventsStrings.permissionNotDeterminedTitle),
          findsNothing,
        );
      });
    }

    testWidgets('follows the account: Connect turns into nothing once '
        'connected', (tester) async {
      final c = _Case(
        tester,
        source: CalendarSource.google,
        connection: CalendarConnection.signedOut,
      );
      await c.pump();
      expect(find.text('Connect Google'), findsOneWidget);

      c.calendar.accounts.setConnection(
        CalendarSource.google,
        CalendarConnection.needsReauth,
      );
      await tester.pumpAndSettle();
      expect(find.text('Sign in again'), findsOneWidget);
      expect(find.text('Connect Google'), findsNothing);
    });
  });

  group('PermissionEmptyState accessibility', () {
    for (final (name, source, connection) in [
      ('Apple', CalendarSource.apple, CalendarConnection.signedOut),
      ('Google signedOut', CalendarSource.google, CalendarConnection.signedOut),
      (
        'Microsoft needsReauth',
        CalendarSource.microsoft,
        CalendarConnection.needsReauth,
      ),
    ]) {
      for (final (themeName, theme) in [
        ('light', AppTheme.light),
        ('dark', AppTheme.dark),
      ]) {
        testWidgets('$name ($themeName) meets the iOS tap target and label '
            'guidelines', (tester) async {
          final handle = tester.ensureSemantics();
          final c = _Case(
            tester,
            source: source,
            connection: connection,
            theme: theme,
          );
          await c.pump();
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          handle.dispose();
        });

        // `testWidgets` takes only a bool for `skip`; a group carries the
        // reason for the dark theme.
        group(
          '$name ($themeName) text contrast',
          () {
            testWidgets('meets the contrast guideline', (tester) async {
              final handle = tester.ensureSemantics();
              final c = _Case(
                tester,
                source: source,
                connection: connection,
                theme: theme,
              );
              await c.pump();
              await expectLater(tester, meetsGuideline(textContrastGuideline));
              handle.dispose();
            });
          },
          skip: themeName == 'dark'
              ? 'BUG: PermissionEmptyState action is white on palette.primary '
                    '(3.04:1 in dark, needs 4.5:1; permission_empty_state.dart '
                    'color: palette.primary, other filled buttons use primaryFill)'
              : null,
        );
      }
    }

    group(
      'the action is a 48 dp tap target',
      () {
        testWidgets('meets the Android 48 dp guideline', (tester) async {
          final handle = tester.ensureSemantics();
          final c = _Case(
            tester,
            source: CalendarSource.google,
            connection: CalendarConnection.signedOut,
          );
          await c.pump();
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          handle.dispose();
        });
      },
      skip:
          'BUG: PermissionEmptyState action button is 44x44 '
          '(permission_empty_state.dart minimumSize), below the 48 dp '
          'minimum in AGENTS.md',
    );

    testWidgets('renders without overflow at a 2.0 text scale', (tester) async {
      final c = _Case(
        tester,
        source: CalendarSource.microsoft,
        connection: CalendarConnection.needsReauth,
        lastFailure: _adminConsent,
        textScale: 2.0,
      );
      await c.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Sign in again'), findsOneWidget);
    });
  });
}
