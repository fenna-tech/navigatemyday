// activeCalendarAccessProvider: whether events can be shown for the active
// calendar source, as the CalendarPermissionState the empty states read.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/features/settings/providers/calendar_access_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';
import '../../support/override_utils.dart';

class _Harness {
  _Harness({
    required CalendarSource source,
    CalendarConnection connection = CalendarConnection.connected,
    FakePermissionService? permissions,
    bool syncProviders = true,
  }) {
    this.permissions = permissions ?? FakePermissionService();
    calendar = fxCalendar(
      accounts: {
        ...fxConnectedAccounts(),
        source: fxStatus(source, connection),
      },
    );
    container = ProviderContainer(
      overrides: dedupeOverrides([
        ...fxSettingsOverrides(
          settings: fxDemoSettings(activeSource: source),
          permissions: this.permissions,
          syncProviders: syncProviders,
        ),
        ...calendar.overrides,
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
  }

  late final FakePermissionService permissions;
  late final FxCalendar calendar;
  late final ProviderContainer container;

  CalendarPermissionState? get access =>
      container.read(activeCalendarAccessProvider);
}

void main() {
  group('activeCalendarAccessProvider (Google and Microsoft)', () {
    const expected = <CalendarConnection, CalendarPermissionState?>{
      CalendarConnection.connected: CalendarPermissionState.fullAccess,
      CalendarConnection.signedOut: CalendarPermissionState.notDetermined,
      // Restoring or signing in: not known yet, so no "Connect" flash.
      CalendarConnection.connecting: null,
      CalendarConnection.needsReauth: CalendarPermissionState.denied,
      CalendarConnection.denied: CalendarPermissionState.denied,
      CalendarConnection.notConfigured: CalendarPermissionState.denied,
      CalendarConnection.unavailable: CalendarPermissionState.denied,
    };

    test('the table covers every connection', () {
      expect(expected.keys, unorderedEquals(CalendarConnection.values));
    });

    for (final source in [CalendarSource.google, CalendarSource.microsoft]) {
      for (final entry in expected.entries) {
        test('${source.name} ${entry.key.name} gives ${entry.value}', () {
          final h = _Harness(source: source, connection: entry.key);
          expect(h.access, entry.value);
        });
      }

      test('${source.name} ignores the OS calendar permission', () {
        final h = _Harness(
          source: source,
          permissions: FakePermissionService(
            calendar: CalendarPermissionState.denied,
          ),
        );
        expect(h.access, CalendarPermissionState.fullAccess);
      });
    }

    test('follows the account when it changes', () async {
      final h = _Harness(
        source: CalendarSource.google,
        connection: CalendarConnection.signedOut,
      );
      final seen = <CalendarPermissionState?>[];
      h.container.listen(
        activeCalendarAccessProvider,
        (_, next) => seen.add(next),
        fireImmediately: true,
      );

      for (final connection in [
        CalendarConnection.connecting,
        CalendarConnection.connected,
        CalendarConnection.needsReauth,
        CalendarConnection.signedOut,
      ]) {
        h.calendar.accounts.setConnection(CalendarSource.google, connection);
        await Future<void>.delayed(Duration.zero);
      }

      expect(seen, [
        CalendarPermissionState.notDetermined,
        null,
        CalendarPermissionState.fullAccess,
        CalendarPermissionState.denied,
        CalendarPermissionState.notDetermined,
      ]);
    });

    test('only the active source counts', () {
      final h = _Harness(
        source: CalendarSource.google,
        connection: CalendarConnection.connected,
      );
      expect(h.access, CalendarPermissionState.fullAccess); // builds accounts
      h.calendar.accounts.setConnection(
        CalendarSource.microsoft,
        CalendarConnection.signedOut,
      );
      expect(h.access, CalendarPermissionState.fullAccess);

      h.container
          .read(settingsNotifierProvider.notifier)
          .setActiveSource(CalendarSource.microsoft);
      expect(h.access, CalendarPermissionState.notDetermined);
    });
  });

  group('activeCalendarAccessProvider (Apple Calendar)', () {
    for (final state in CalendarPermissionState.values) {
      test('gives the OS permission $state', () {
        final h = _Harness(
          source: CalendarSource.apple,
          permissions: FakePermissionService(calendar: state),
        );
        expect(h.access, state);
      });
    }

    test('ignores the account connection', () {
      for (final connection in CalendarConnection.values) {
        final h = _Harness(
          source: CalendarSource.apple,
          connection: connection,
        );
        expect(
          h.access,
          CalendarPermissionState.fullAccess,
          reason: '$connection',
        );
      }
    });

    test('is null until the OS status has been read', () async {
      final h = _Harness(source: CalendarSource.apple, syncProviders: false);
      h.container.listen(activeCalendarAccessProvider, (_, _) {});
      expect(h.access, isNull);

      await fxSettleSettings(h.container);
      expect(h.access, CalendarPermissionState.fullAccess);
    });

    test('follows the OS permission when it changes', () async {
      final h = _Harness(source: CalendarSource.apple);
      h.container.listen(activeCalendarAccessProvider, (_, _) {});

      h.permissions.calendar = CalendarPermissionState.denied;
      await fxSettleSettings(h.container);
      expect(h.access, CalendarPermissionState.denied);

      h.permissions.calendar = CalendarPermissionState.fullAccess;
      await fxSettleSettings(h.container);
      expect(h.access, CalendarPermissionState.fullAccess);
    });

    test(
      'switching from Google to Apple changes the source of truth',
      () async {
        final h = _Harness(
          source: CalendarSource.google,
          connection: CalendarConnection.signedOut,
          permissions: FakePermissionService(
            calendar: CalendarPermissionState.fullAccess,
          ),
        );
        h.container.listen(activeCalendarAccessProvider, (_, _) {});
        expect(h.access, CalendarPermissionState.notDetermined);

        h.container
            .read(settingsNotifierProvider.notifier)
            .setActiveSource(CalendarSource.apple);
        expect(h.access, CalendarPermissionState.fullAccess);
      },
    );
  });
}
