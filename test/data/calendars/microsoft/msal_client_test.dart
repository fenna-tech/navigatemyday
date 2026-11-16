import 'package:flutter_test/flutter_test.dart';
import 'package:msal_auth/msal_auth.dart';
import 'package:navigatemyday/data/calendars/microsoft/msal_client.dart';

void main() {
  MsalErrorKind kindOf(Object error) => mapMsalException(error).kind;

  group('mapMsalException', () {
    test('user cancel', () {
      expect(
        kindOf(const MsalUserCancelException(message: 'x', correlationId: 'c')),
        MsalErrorKind.cancelled,
      );
    });

    test('no current account', () {
      expect(
        kindOf(const MsalNoCurrentAccountException(message: 'none')),
        MsalErrorKind.noAccount,
      );
    });

    test('ui required', () {
      expect(
        kindOf(
          const MsalUiRequiredException(
            oauthSubErrorCode: 'bad_token',
            oauthError: null,
            oauthErrorDescription: null,
            message: 'x',
            correlationId: null,
          ),
        ),
        MsalErrorKind.uiRequired,
      );
    });

    test('declined scope', () {
      expect(
        kindOf(
          const MsalDeclinedScopeException(
            grantedScopes: ['User.Read'],
            declinedScopes: ['Calendars.ReadWrite'],
            message: 'x',
            correlationId: null,
          ),
        ),
        MsalErrorKind.declinedScope,
      );
    });

    test('Android: no network and io errors are offline', () {
      for (final code in ['device_network_not_available', 'io_error']) {
        expect(
          kindOf(
            MsalClientException(
              errorCode: code,
              message: 'x',
              correlationId: null,
            ),
          ),
          MsalErrorKind.offline,
          reason: code,
        );
      }
    });

    test('Android: service timeout and 5xx', () {
      expect(
        kindOf(
          const MsalServiceException(
            errorCode: 'request_timeout',
            httpStatusCode: 0,
            message: 'x',
            correlationId: null,
          ),
        ),
        MsalErrorKind.timeout,
      );
      expect(
        kindOf(
          const MsalServiceException(
            errorCode: 'service_not_available',
            httpStatusCode: 503,
            message: 'x',
            correlationId: null,
          ),
        ),
        MsalErrorKind.serviceUnavailable,
      );
    });

    test('AADSTS65001 / 90094 mean admin approval is required', () {
      for (final code in ['65001', '90094', '90095']) {
        expect(
          kindOf(
            MsalServiceException(
              errorCode: 'invalid_grant',
              httpStatusCode: 400,
              message: 'AADSTS$code: needs approval',
              correlationId: null,
            ),
          ),
          MsalErrorKind.adminConsentRequired,
          reason: code,
        );
      }
    });

    test('AADSTS65004 (user declined consent) is a cancel', () {
      expect(
        kindOf(
          const MsalServerException(
            message: 'AADSTS65004: The user declined to consent',
            correlationId: null,
          ),
        ),
        MsalErrorKind.cancelled,
      );
    });

    test('AADSTS50076 (MFA) needs UI', () {
      expect(
        kindOf(const MsalException(message: 'AADSTS50076: MFA required')),
        MsalErrorKind.uiRequired,
      );
    });

    test('iOS: a bare MsalException with a network message is offline', () {
      expect(
        kindOf(
          const MsalException(
            message: 'The Internet connection appears to be offline.',
          ),
        ),
        MsalErrorKind.offline,
      );
    });

    test('anything else is other, and never keeps the message text', () {
      final error = mapMsalException(
        const MsalInternalException(
          errorCode: -50000,
          message: 'secret.person@example.test failed',
          correlationId: 'corr-1',
        ),
      );
      expect(error.kind, MsalErrorKind.other);
      expect(error.debugMessage, contains('corr-1'));
      expect(error.debugMessage, isNot(contains('secret.person')));
      expect(kindOf(StateError('boom')), MsalErrorKind.other);
    });

    test('an MsalError passes through', () {
      const original = MsalError(MsalErrorKind.timeout);
      expect(identical(mapMsalException(original), original), isTrue);
    });
  });
}
