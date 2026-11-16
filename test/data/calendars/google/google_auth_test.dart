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

    test('an unexplained failure of a silent token call is unknown', () {
      for (final silent in [true, false]) {
        expect(
          mapGoogleAuthError(
            _ex(GoogleSignInExceptionCode.unknownError, 'boom'),
            silent: silent,
          ),
          isA<UnknownFailure>(),
          reason: 'silent=$silent',
        );
      }
      expect(
        mapGoogleAuthError(
          PlatformException(code: 'x', message: 'oops'),
          silent: true,
        ),
        isA<UnknownFailure>(),
      );
      expect(
        mapGoogleAuthError(
          _ex(GoogleSignInExceptionCode.interrupted),
          silent: true,
        ),
        isA<UnknownFailure>(),
      );
    });

    test('a silent call is needsReauth only on positive evidence', () {
      for (final text in [
        'No credential available: ',
        'SDK reported an exception: Reauthentication is required',
        'API: SIGN_IN_REQUIRED',
        'invalid_grant: Token has been expired or revoked.',
      ]) {
        expect(
          mapGoogleAuthError(
            _ex(GoogleSignInExceptionCode.unknownError, text),
            silent: true,
          ),
          isA<NeedsReauthFailure>(),
          reason: text,
        );
        expect(
          mapGoogleAuthError(
            PlatformException(code: 'x', message: text),
            silent: true,
          ),
          isA<NeedsReauthFailure>(),
          reason: 'platform: $text',
        );
        // The interactive path does not guess from text.
        expect(
          mapGoogleAuthError(_ex(GoogleSignInExceptionCode.unknownError, text)),
          isA<UnknownFailure>(),
          reason: 'interactive: $text',
        );
      }
      expect(
        mapGoogleAuthError(
          _ex(GoogleSignInExceptionCode.userMismatch),
          silent: true,
        ),
        isA<NeedsReauthFailure>(),
      );
    });

    test('network trouble wins over reauth text, silent or not', () {
      expect(
        mapGoogleAuthError(
          _ex(
            GoogleSignInExceptionCode.unknownError,
            'No credential available: network error',
          ),
          silent: true,
        ),
        isA<OfflineFailure>(),
      );
    });

    test('the broadened offline markers are offline', () {
      for (final text in [
        'java.net.SocketTimeoutException: timeout',
        'Network is unreachable',
        'Failed to connect to oauth2.googleapis.com/142.250.0.1:443',
        'java.io.IOException: unexpected end of stream',
        'javax.net.ssl.SSLHandshakeException',
        'Connection reset by peer',
        'software caused connection abort',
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
          expect(
            mapGoogleAuthError(
              PlatformException(code: 'x', message: text),
              silent: silent,
            ),
            isA<OfflineFailure>(),
            reason: 'platform $text silent=$silent',
          );
        }
      }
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
