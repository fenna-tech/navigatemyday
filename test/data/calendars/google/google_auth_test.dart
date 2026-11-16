import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:navigatemyday/data/calendars/google/google_auth.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/http/provider_error_mapper.dart';

GoogleSignInException _ex(
  GoogleSignInExceptionCode code, [
  String? description,
]) => GoogleSignInException(code: code, description: description);

void main() {
  group('scopes', () {
    test('request only the two Calendar scopes the feature needs', () {
      expect(kGoogleCalendarScopes, [
        'https://www.googleapis.com/auth/calendar.events',
        'https://www.googleapis.com/auth/calendar.calendarlist.readonly',
      ]);
    });
  });

  group('PluginGoogleAuth.isConfigured', () {
    test('iOS needs the iOS client id', () {
      expect(
        PluginGoogleAuth(
          iosClientId: 'ios',
          webClientId: '',
          platform: TargetPlatform.iOS,
        ).isConfigured,
        isTrue,
      );
      expect(
        PluginGoogleAuth(
          iosClientId: '',
          webClientId: 'web',
          platform: TargetPlatform.iOS,
        ).isConfigured,
        isFalse,
      );
    });

    test('Android needs the web (server) client id', () {
      expect(
        PluginGoogleAuth(
          iosClientId: '',
          webClientId: 'web',
          platform: TargetPlatform.android,
        ).isConfigured,
        isTrue,
      );
      expect(
        PluginGoogleAuth(
          iosClientId: 'ios',
          webClientId: '',
          platform: TargetPlatform.android,
        ).isConfigured,
        isFalse,
      );
    });

    test('other platforms are never configured', () {
      expect(
        PluginGoogleAuth(
          iosClientId: 'ios',
          webClientId: 'web',
          platform: TargetPlatform.macOS,
        ).isConfigured,
        isFalse,
      );
    });

    test(
      'an unconfigured auth fails with notConfigured before any plugin call',
      () {
        final auth = PluginGoogleAuth(
          iosClientId: '',
          webClientId: '',
          platform: TargetPlatform.android,
        );
        expect(
          auth.restore(),
          throwsA(
            isA<ProviderAuthException>().having(
              (e) => e.failure,
              'failure',
              isA<NotConfiguredFailure>(),
            ),
          ),
        );
      },
    );
  });

  group('mapGoogleAuthError', () {
    test('user cancel is cancelled', () {
      expect(
        mapGoogleAuthError(_ex(GoogleSignInExceptionCode.canceled)),
        isA<CancelledFailure>(),
      );
    });

    test('misconfiguration is notConfigured', () {
      expect(
        mapGoogleAuthError(
          _ex(GoogleSignInExceptionCode.clientConfigurationError),
        ),
        isA<NotConfiguredFailure>(),
      );
      expect(
        mapGoogleAuthError(
          _ex(GoogleSignInExceptionCode.providerConfigurationError),
        ),
        isA<NotConfiguredFailure>(),
      );
    });

    test('network text is offline, never needsReauth', () {
      for (final text in [
        'SDK reported an exception: 7: Network error',
        'NSURLErrorDomain -1009 The Internet connection appears to be offline',
        'Unable to resolve host "oauth2.googleapis.com"',
      ]) {
        for (final silent in [true, false]) {
          expect(
            mapGoogleAuthError(
              _ex(GoogleSignInExceptionCode.unknownError, text),
              silent: silent,
            ),
            isA<OfflineFailure>(),
            reason: '$text silent=$silent',
          );
        }
      }
    });

    test('an unexplained failure of a silent token call is needsReauth', () {
      expect(
        mapGoogleAuthError(
          _ex(GoogleSignInExceptionCode.unknownError, 'boom'),
          silent: true,
        ),
        isA<NeedsReauthFailure>(),
      );
      expect(
        mapGoogleAuthError(_ex(GoogleSignInExceptionCode.unknownError, 'boom')),
        isA<UnknownFailure>(),
      );
    });

    test('the plugin text never reaches debugMessage', () {
      final failure = mapGoogleAuthError(
        _ex(GoogleSignInExceptionCode.unknownError, 'me@example.com failed'),
      );
      expect(failure.debugMessage, isNot(contains('me@example.com')));
    });

    test('platform, socket, timeout and other errors map to kinds', () {
      expect(
        mapGoogleAuthError(
          PlatformException(code: 'x', message: 'Network is unreachable'),
        ),
        isA<OfflineFailure>(),
      );
      expect(
        mapGoogleAuthError(PlatformException(code: 'x', message: 'oops')),
        isA<UnknownFailure>(),
      );
      expect(
        mapGoogleAuthError(const SocketException('down')),
        isA<OfflineFailure>(),
      );
      expect(
        mapGoogleAuthError(TimeoutException('slow')),
        isA<TimeoutFailure>(),
      );
      expect(mapGoogleAuthError(StateError('x')), isA<UnknownFailure>());
      expect(
        mapGoogleAuthError(const ProviderAuthException(AppFailure.signedOut())),
        isA<SignedOutFailure>(),
      );
    });
  });
}
