// disconnectFallback (R11-R21): which source becomes active when one is
// disconnected.
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/features/settings/models/calendar_fallback.dart';

import '../../support/calendar_test_overrides.dart';

const _g = CalendarSource.google;
const _m = CalendarSource.microsoft;
const _a = CalendarSource.apple;
const _connected = CalendarConnection.connected;
const _reauth = CalendarConnection.needsReauth;
const _connecting = CalendarConnection.connecting;
const _out = CalendarConnection.signedOut;

typedef _Case = ({
  String name,
  TargetPlatform platform,
  CalendarSource source,
  CalendarSource active,
  Map<CalendarSource, CalendarConnection> accounts,
  CalendarSource? expected,
});

void main() {
  const ios = TargetPlatform.iOS;
  const android = TargetPlatform.android;
  final cases = <_Case>[
    (
      name: 'iOS Google active, Microsoft connected: Microsoft, not Apple',
      platform: ios,
      source: _g,
      active: _g,
      accounts: {_g: _connected, _m: _connected, _a: _connected},
      expected: _m,
    ),
    (
      name: 'iOS Microsoft active, Google connected: Google',
      platform: ios,
      source: _m,
      active: _m,
      accounts: {_g: _connected, _m: _connected},
      expected: _g,
    ),
    (
      name: 'iOS Google-only: Apple',
      platform: ios,
      source: _g,
      active: _g,
      accounts: {_g: _connected, _m: _out},
      expected: _a,
    ),
    (
      name: 'Android Google-only: stays Google (null)',
      platform: android,
      source: _g,
      active: _g,
      accounts: {_g: _connected, _m: _out},
      expected: null,
    ),
    (
      name: 'Android Microsoft active, Google needsReauth: Google (default)',
      platform: android,
      source: _m,
      active: _m,
      accounts: {_g: _reauth, _m: _connected},
      expected: _g,
    ),
    (
      name: 'iOS Google active, Microsoft connecting: Apple',
      platform: ios,
      source: _g,
      active: _g,
      accounts: {_g: _connected, _m: _connecting},
      expected: _a,
    ),
    (
      name: 'source not active: null',
      platform: ios,
      source: _g,
      active: _m,
      accounts: {_g: _connected, _m: _connected},
      expected: null,
    ),
    (
      name: 'iOS Microsoft active, Google needsReauth, Apple connected: Apple',
      platform: ios,
      source: _m,
      active: _m,
      accounts: {_g: _reauth, _m: _connected, _a: _connected},
      expected: _a,
    ),
    (
      name:
          'Android, Apple stored as active reads as Google: Microsoft is '
          'not active, null',
      platform: android,
      source: _m,
      active: _a,
      accounts: {_g: _connected, _m: _connected},
      expected: null,
    ),
    (
      name:
          'Android, Apple stored as active, Google disconnected with '
          'Microsoft connected: Microsoft',
      platform: android,
      source: _g,
      active: _a,
      accounts: {_g: _connected, _m: _connected},
      expected: _m,
    ),
  ];

  for (final c in cases) {
    test('R11-R21: ${c.name}', () {
      final result = disconnectFallback(
        source: c.source,
        activeSource: c.active,
        accounts: {
          for (final e in c.accounts.entries) e.key: fxStatus(e.key, e.value),
        },
        platform: c.platform,
      );
      expect(result, c.expected);
    });
  }

  test('R11-R21: a missing account entry never counts as connected', () {
    expect(
      disconnectFallback(
        source: _g,
        activeSource: _g,
        accounts: const {},
        platform: ios,
      ),
      _a,
    );
  });
}
