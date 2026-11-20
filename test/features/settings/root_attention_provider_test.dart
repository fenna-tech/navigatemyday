// rootAttentionProvider (R11-R1, R11-R25, R11-R32) and
// calendarDisconnectControllerProvider (R11-R15, R11-R21, R11-R29).
import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/settings/providers/calendar_disconnect_controller.dart';
import 'package:navigatemyday/features/settings/providers/root_attention_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';

class _GatedAccounts extends FakeCalendarAccounts {
  _GatedAccounts(super.initial);
  Completer<void>? gate;

  @override
  Future<Result<void, AppFailure>> disconnect(CalendarSource source) async {
    final g = gate;
    if (g != null) await g.future;
    return super.disconnect(source);
  }
}

class _Setup {
  _Setup({
    CalendarSource active = CalendarSource.google,
    Map<CalendarSource, AccountStatus>? accounts,
    FakePermissionService? permissions,
    bool reminders = false,
    TargetPlatform platform = TargetPlatform.iOS,
  }) {
    debugDefaultTargetPlatformOverride = platform;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    this.permissions = permissions ?? FakePermissionService();
    this.accounts = _GatedAccounts(accounts ?? fxConnectedAccounts());
    container = ProviderContainer(
      overrides: [
        ...fxSettingsOverrides(
          settings: fxDemoSettings(activeSource: active)
              .copyWith(leaveByReminders: reminders),
          permissions: this.permissions,
        ),
        calendarAccountsProvider.overrideWith(() => this.accounts),
      ],
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
  }

  late final FakePermissionService permissions;
  late final _GatedAccounts accounts;
  late final ProviderContainer container;

  RootAttention get attention => container.read(rootAttentionProvider);
  CalendarSource get active =>
      container.read(settingsNotifierProvider).activeSource;
  CalendarDisconnectController get controller =>
      container.read(calendarDisconnectControllerProvider.notifier);
}

AccountStatus _s(CalendarSource s, CalendarConnection c) => fxStatus(s, c);

void main() {
  group('rootAttentionProvider calendars', () {
    const expected = <CalendarConnection, CalendarAttention?>{
      CalendarConnection.connected: null,
      CalendarConnection.needsReauth: CalendarAttention.needsSignIn,
      CalendarConnection.connecting: CalendarAttention.checking,
      CalendarConnection.signedOut: CalendarAttention.notConnected,
      CalendarConnection.notConfigured: CalendarAttention.notConnected,
      CalendarConnection.unavailable: CalendarAttention.notConnected,
      CalendarConnection.denied: CalendarAttention.notConnected,
    };

    for (final e in expected.entries) {
      test('R11-R1: active Google ${e.key.name} -> ${e.value}', () {
        final h = _Setup(
          accounts: {
            ...fxConnectedAccounts(),
            CalendarSource.google: _s(CalendarSource.google, e.key),
          },
        );
        expect(h.attention.calendars, e.value);
      });
    }

    test('R11-R1: connecting resolving to connected removes the value', () {
      final h = _Setup(
        accounts: {
          ...fxConnectedAccounts(),
          CalendarSource.google: _s(
            CalendarSource.google,
            CalendarConnection.connecting,
          ),
        },
      );
      expect(h.attention.calendars, CalendarAttention.checking);
      h.accounts.setConnection(
        CalendarSource.google,
        CalendarConnection.connected,
      );
      expect(h.attention.calendars, isNull);
    });

    test('R11-R1: only the active source counts', () {
      final h = _Setup(
        active: CalendarSource.microsoft,
        accounts: {
          ...fxConnectedAccounts(),
          CalendarSource.google: _s(
            CalendarSource.google,
            CalendarConnection.needsReauth,
          ),
        },
      );
      expect(h.attention.calendars, isNull);
    });

    const apple = <CalendarPermissionState, CalendarAttention?>{
      CalendarPermissionState.fullAccess: null,
      CalendarPermissionState.notDetermined: CalendarAttention.notConnected,
      CalendarPermissionState.denied: CalendarAttention.notConnected,
      CalendarPermissionState.writeOnly: CalendarAttention.notConnected,
    };
    for (final e in apple.entries) {
      test('R11-R32: active Apple with ${e.key.name} -> ${e.value}', () {
        final h = _Setup(
          active: CalendarSource.apple,
          permissions: FakePermissionService(calendar: e.key),
        );
        expect(h.attention.calendars, e.value);
      });
    }

    test('R11-R1: Android with Apple stored reads the Google account', () {
      final h = _Setup(
        active: CalendarSource.apple,
        platform: TargetPlatform.android,
        accounts: {
          ...fxConnectedAccounts(),
          CalendarSource.google: _s(
            CalendarSource.google,
            CalendarConnection.needsReauth,
          ),
        },
      );
      expect(h.attention.calendars, CalendarAttention.needsSignIn);
    });
  });

  group('rootAttentionProvider reminders (R11-R25)', () {
    for (final on in [true, false]) {
      for (final status in AppPermissionStatus.values) {
        test(
          'reminders ${on ? 'on' : 'off'}, notifications ${status.name}',
          () {
            final h = _Setup(
              reminders: on,
              permissions: FakePermissionService(notifications: status),
            );
            expect(
              h.attention.remindersNotificationsOff,
              on && status == AppPermissionStatus.denied,
            );
          },
        );
      }
    }

    test('the value disappears when permission is allowed again', () {
      final h = _Setup(
        reminders: true,
        permissions: FakePermissionService(
          notifications: AppPermissionStatus.denied,
        ),
      );
      expect(h.attention.remindersNotificationsOff, isTrue);
      h.permissions.notifications = AppPermissionStatus.granted;
      expect(h.attention.remindersNotificationsOff, isFalse);
    });
  });

  group('calendarDisconnectControllerProvider', () {
    test('R11-R21: active source falls back and the outcome says so', () async {
      final h = _Setup();
      final outcome = await h.controller.run(CalendarSource.google);
      expect(outcome?.source, CalendarSource.google);
      expect(outcome?.appliedFallback, CalendarSource.microsoft);
      expect(h.active, CalendarSource.microsoft);
      expect(h.accounts.disconnectCalls, [CalendarSource.google]);
      expect(h.container.read(calendarDisconnectControllerProvider), isEmpty);
    });

    test('R11-R21: a source that is not active leaves activeSource', () async {
      final h = _Setup(active: CalendarSource.microsoft);
      final outcome = await h.controller.run(CalendarSource.google);
      expect(outcome?.appliedFallback, isNull);
      expect(h.active, CalendarSource.microsoft);
    });

    test('R11-R21: Android Google-only stays Google, no fallback', () async {
      final h = _Setup(
        platform: TargetPlatform.android,
        accounts: {
          ...fxConnectedAccounts(),
          CalendarSource.microsoft: _s(
            CalendarSource.microsoft,
            CalendarConnection.signedOut,
          ),
        },
      );
      final outcome = await h.controller.run(CalendarSource.google);
      expect(outcome?.appliedFallback, isNull);
      expect(h.active, CalendarSource.google);
    });

    test(
      'R11-R15: the busy set holds the source and a second run is null',
      () async {
        final h = _Setup();
        h.accounts.gate = Completer<void>();
        final first = h.controller.run(CalendarSource.google);
        expect(h.container.read(calendarDisconnectControllerProvider), {
          CalendarSource.google,
        });
        expect(await h.controller.run(CalendarSource.google), isNull);
        // Another source is independent.
        final other = h.controller.run(CalendarSource.microsoft);
        expect(h.container.read(calendarDisconnectControllerProvider), {
          CalendarSource.google,
          CalendarSource.microsoft,
        });
        h.accounts.gate!.complete();
        expect((await first)?.source, CalendarSource.google);
        expect((await other)?.source, CalendarSource.microsoft);
        expect(h.container.read(calendarDisconnectControllerProvider), isEmpty);
        expect(h.accounts.disconnectCalls.length, 2);
      },
    );

    test(
      'R11-R21: a source picked during the disconnect is not overwritten',
      () async {
        final h = _Setup();
        h.accounts.gate = Completer<void>();
        final run = h.controller.run(CalendarSource.google);
        h.container
            .read(settingsNotifierProvider.notifier)
            .setActiveSource(CalendarSource.apple);
        h.accounts.gate!.complete();
        final outcome = await run;
        expect(outcome?.source, CalendarSource.google);
        expect(outcome?.appliedFallback, isNull);
        expect(h.active, CalendarSource.apple);
      },
    );

    test(
      'R11-R19: a failed remote result still ends with the fallback',
      () async {
        final h = _Setup();
        h.accounts.disconnectResult = const Err(
          AppFailure.offline(debugMessage: 'x'),
        );
        final outcome = await h.controller.run(CalendarSource.google);
        expect(outcome?.appliedFallback, CalendarSource.microsoft);
        expect(h.container.read(calendarDisconnectControllerProvider), isEmpty);
      },
    );
  });
}
