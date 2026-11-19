// The Calendars page's state label for a Google row (B7): a connected source
// whose account is not known yet reads "Connected", not "Checking…", and a
// source that needs sign-in keeps "Needs sign-in".
//
// The real page runs on support/settings_v2_harness.dart; the accounts are
// scripted through the harness's `accounts` map.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';

import 'support/settings_v2_harness.dart';

final _l10nEn = lookupAppLocalizations(const Locale('en'));

/// Every source connected, with Google in [google].
Map<CalendarSource, AccountStatus> _accountsWithGoogle(AccountStatus google) =>
    {...fxConnectedAccounts(), CalendarSource.google: google};

void main() {
  testWidgets(
    'B7-T3: a connected Google row with no account yet reads "Connected", '
    'and one that needs sign-in reads "Needs sign-in"',
    (tester) async {
      // Given Google is connected but its account is not known yet (an offline
      // start), when the Calendars page is shown.
      final connected = SettingsV2Harness(
        accounts: _accountsWithGoogle(
          AccountStatus(
            source: CalendarSource.google,
            connection: CalendarConnection.connected,
          ),
        ),
      );
      await withHarness(
        tester,
        connected,
        location: AppRoutes.settingsCalendars,
        (h) async {
          // Then the Google row reads "Connected", not "Checking…".
          expect(find.text(_l10nEn.settingsAccountConnected), findsOneWidget);
          expect(find.text(_l10nEn.settingsAccountChecking), findsNothing);
        },
      );

      // And given Google needs sign-in, the row keeps its own label.
      final expired = SettingsV2Harness(
        accounts: _accountsWithGoogle(
          AccountStatus(
            source: CalendarSource.google,
            connection: CalendarConnection.needsReauth,
          ),
        ),
      );
      await withHarness(
        tester,
        expired,
        location: AppRoutes.settingsCalendars,
        (h) async {
          expect(find.text(_l10nEn.settingsAccountNeedsSignIn), findsOneWidget);
          expect(find.text(_l10nEn.settingsAccountChecking), findsNothing);
        },
      );
    },
  );
}
