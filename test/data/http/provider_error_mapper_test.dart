import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/http/provider_error_mapper.dart';

DioException _status(
  int status, {
  String body = '',
  Map<String, String> headers = const {},
}) {
  final options = RequestOptions(path: '/x');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: status,
      data: body,
      headers: Headers.fromMap({
        for (final e in headers.entries) e.key: [e.value],
      }),
    ),
  );
}

DioException _type(DioExceptionType type, {Object? error}) => DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: type,
  error: error,
);

const _graph401 =
    '{"error":{"code":"InvalidAuthenticationToken","message":"Access token '
    'is empty for jane@example.com"}}';
const _google403 =
    '{"error":{"code":403,"message":"Rate Limit Exceeded","errors":'
    '[{"domain":"usageLimits","reason":"userRateLimitExceeded"}]}}';

void main() {
  group('statuses', () {
    test('403 insufficientPermissions wins over error.status', () {
      // The shape Google really sends: `status` comes with the reasons.
      final f = mapProviderError(
        _status(
          403,
          body:
              '{"error":{"code":403,"errors":[{"domain":"global","reason":'
              '"insufficientPermissions"}],"status":"PERMISSION_DENIED"}}',
        ),
      );
      expect(f, isA<ForbiddenFailure>());
      expect(f.serverCode, 'insufficientPermissions');
    });

    test('401 is needsReauth with the Graph code', () {
      final f = mapProviderError(_status(401, body: _graph401));
      expect(f, isA<NeedsReauthFailure>());
      expect(f.statusCode, 401);
      expect(f.serverCode, 'InvalidAuthenticationToken');
    });

    test('401 with an empty body is needsReauth', () {
      expect(mapProviderError(_status(401)), isA<NeedsReauthFailure>());
    });

    test('403 is forbidden, keeping the provider code', () {
      final f = mapProviderError(
        _status(403, body: '{"error":{"code":"ErrorAccessDenied"}}'),
      );
      expect(f, isA<ForbiddenFailure>());
      expect(f.serverCode, 'ErrorAccessDenied');
    });

    test('403 with a Google quota reason is server, not forbidden', () {
      final f = mapProviderError(_status(403, body: _google403));
      expect(f, isA<ServerFailure>());
      expect(f.statusCode, 403);
      expect(f.serverCode, 'userRateLimitExceeded');
    });

    test('404, 409, 410, 400 map to their kinds', () {
      expect(mapProviderError(_status(404)), isA<NotFoundFailure>());
      expect(mapProviderError(_status(409)), isA<ConflictFailure>());
      expect(mapProviderError(_status(412)), isA<ConflictFailure>());
      expect(mapProviderError(_status(410)), isA<GoneFailure>());
      expect(mapProviderError(_status(400)), isA<BadRequestFailure>());
    });

    test('429 and 5xx are server and keep the status', () {
      for (final status in [429, 500, 502, 503, 504]) {
        final f = mapProviderError(_status(status));
        expect(f, isA<ServerFailure>(), reason: '$status');
        expect(f.statusCode, status);
      }
    });

    test('a Graph 400 for an invalid delta token keeps its code', () {
      final f = mapProviderError(
        _status(400, body: '{"error":{"code":"syncStateNotFound"}}'),
      );
      expect(f, isA<BadRequestFailure>());
      expect(f.serverCode, 'syncStateNotFound');
    });

    test('an OAuth style error string is the code', () {
      final f = mapProviderError(
        _status(400, body: '{"error":"invalid_grant"}'),
      );
      expect(f.serverCode, 'invalid_grant');
    });

    test('a body that is not JSON still maps by status', () {
      final f = mapProviderError(
        _status(500, body: '<html>bad gateway</html>'),
      );
      expect(f, isA<ServerFailure>());
      expect(f.serverCode, isNull);
    });
  });

  group('transport', () {
    test('timeouts are timeout', () {
      for (final type in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      ]) {
        expect(mapProviderError(_type(type)), isA<TimeoutFailure>());
      }
      expect(mapProviderError(TimeoutException('x')), isA<TimeoutFailure>());
    });

    test('connection errors and sockets are offline', () {
      expect(
        mapProviderError(_type(DioExceptionType.connectionError)),
        isA<OfflineFailure>(),
      );
      expect(
        mapProviderError(
          _type(
            DioExceptionType.unknown,
            error: const SocketException('no route'),
          ),
        ),
        isA<OfflineFailure>(),
      );
      expect(
        mapProviderError(const SocketException('no route')),
        isA<OfflineFailure>(),
      );
    });

    test('TLS problems and cancels are unknown', () {
      expect(
        mapProviderError(_type(DioExceptionType.badCertificate)),
        isA<UnknownFailure>(),
      );
      expect(
        mapProviderError(_type(DioExceptionType.cancel)),
        isA<UnknownFailure>(),
      );
      expect(
        mapProviderError(const HandshakeException('bad')),
        isA<UnknownFailure>(),
      );
    });
  });

  group('wrapped errors', () {
    test('a ProviderAuthException keeps its failure, even inside dio', () {
      for (final failure in const [
        AppFailure.offline(),
        AppFailure.needsReauth(),
        AppFailure.signedOut(),
        AppFailure.cancelled(),
        AppFailure.notConfigured(),
      ]) {
        expect(mapProviderError(ProviderAuthException(failure)), failure);
        expect(
          mapProviderError(
            _type(
              DioExceptionType.unknown,
              error: ProviderAuthException(failure),
            ),
          ),
          failure,
        );
      }
    });

    test('an AppFailure passes through', () {
      expect(
        mapProviderError(const AppFailure.storage()),
        const AppFailure.storage(),
      );
      expect(
        mapProviderError(
          _type(DioExceptionType.unknown, error: const AppFailure.offline()),
        ),
        const AppFailure.offline(),
      );
    });

    test('format and type errors are invalidResponse', () {
      expect(
        mapProviderError(const FormatException('bad json')),
        isA<InvalidResponseFailure>(),
      );
      expect(
        mapProviderError(
          _type(DioExceptionType.unknown, error: const FormatException('x')),
        ),
        isA<InvalidResponseFailure>(),
      );
      expect(mapProviderError(TypeError()), isA<InvalidResponseFailure>());
    });

    test('anything else is unknown, keeping only the type name', () {
      final f = mapProviderError(StateError('secret ya29.token'));
      expect(f, isA<UnknownFailure>());
      expect(f.debugMessage, 'StateError');
    });
  });

  group('logging safety', () {
    test('debugMessage has status, reasons and request ids, no text', () {
      final f = mapProviderError(
        _status(
          401,
          body: _graph401,
          headers: {'request-id': 'r-1', 'client-request-id': 'c-1'},
        ),
      );
      expect(
        f.debugMessage,
        'HTTP 401 reasons=InvalidAuthenticationToken request-id=r-1 '
        'client-request-id=c-1',
      );
      expect(f.debugMessage, isNot(contains('jane@example.com')));
      expect(f.toString(), 'NeedsReauthFailure(401)');
    });
  });

  group('providerErrorReasons', () {
    test('reads Google errors, details, status and Graph code', () {
      expect(
        providerErrorReasons(
          '{"error":{"status":"PERMISSION_DENIED","errors":[{"reason":"a"}],'
          '"details":[{"reason":"b"}]}}',
        ),
        {'PERMISSION_DENIED', 'a', 'b'},
      );
      expect(
        providerErrorReasons({
          'error': {'code': 'X'},
        }),
        {'X'},
      );
    });

    test('is empty for empty, malformed and non-error bodies', () {
      expect(providerErrorReasons(''), isEmpty);
      expect(providerErrorReasons(null), isEmpty);
      expect(providerErrorReasons('not json'), isEmpty);
      expect(providerErrorReasons('[1]'), isEmpty);
      expect(providerErrorReasons('{"items":[]}'), isEmpty);
    });

    test('isGoogleRateLimit needs a 403 and a quota reason', () {
      expect(isGoogleRateLimit(_status(403, body: _google403)), isTrue);
      expect(isGoogleRateLimit(_status(429, body: _google403)), isFalse);
      expect(
        isGoogleRateLimit(
          _status(403, body: '{"error":{"errors":[{"reason":"forbidden"}]}}'),
        ),
        isFalse,
      );
      expect(
        isGoogleRateLimit(_type(DioExceptionType.connectionError)),
        isFalse,
      );
    });
  });
}
