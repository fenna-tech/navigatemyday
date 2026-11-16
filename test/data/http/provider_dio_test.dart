import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/http/nmd_dio.dart' show RetryPolicy;
import 'package:navigatemyday/data/http/provider_dio.dart';
import 'package:navigatemyday/data/http/provider_error_mapper.dart';

import 'scripted_adapter.dart';

const _rateLimit403 =
    '{"error":{"code":403,"errors":[{"domain":"usageLimits",'
    '"reason":"rateLimitExceeded"}]}}';
const _userRateLimit403 =
    '{"error":{"code":403,"errors":[{"domain":"usageLimits",'
    '"reason":"userRateLimitExceeded"}]}}';
const _insufficient403 =
    '{"error":{"code":403,"errors":[{"domain":"global",'
    '"reason":"insufficientPermissions"}]}}';

void main() {
  late String? token;
  late String? refreshed;
  late int refreshCalls;
  late Object? refreshThrows;
  late List<Duration> sleeps;
  late ScriptedAdapter adapter;

  Dio build({
    required Reply Function(SentRequest request, int index) script,
    RetryPolicy policy = const RetryPolicy(),
    Future<String?> Function()? refresh,
  }) {
    adapter = ScriptedAdapter(script);
    return createProviderDio(
      baseUrl: 'https://api.test/v1',
      accessToken: () async => token,
      refreshAccessToken:
          refresh ??
          () async {
            refreshCalls++;
            final error = refreshThrows;
            if (error != null) throw error;
            token = refreshed;
            return refreshed;
          },
      policy: policy,
      httpClientAdapter: adapter,
      random: Random(1),
      sleep: (d) async => sleeps.add(d),
    );
  }

  setUp(() {
    token = 'tok-old';
    refreshed = 'tok-new';
    refreshCalls = 0;
    refreshThrows = null;
    sleeps = [];
  });

  Future<AppFailure> failureOf(Future<Object?> call) async {
    try {
      await call;
    } on Object catch (e) {
      return mapProviderError(e);
    }
    fail('expected the call to fail');
  }

  group('request shape', () {
    test('sends only a bearer token and Accept, never NMD headers', () async {
      final dio = build(script: (r, i) => const Reply(200, '{"ok":true}'));
      final response = await dio.get<String>(
        '/calendars/c1/events',
        queryParameters: {'singleEvents': true},
      );
      expect(decodeProviderJson(response.data), {'ok': true});
      final sent = adapter.requests.single;
      expect(sent.header('Authorization'), 'Bearer tok-old');
      expect(sent.header('Accept'), contains('application/json'));
      expect(sent.header('X-Device-Id'), isNull);
      expect(sent.header('Idempotency-Key'), isNull);
      expect(
        sent.uri.toString(),
        'https://api.test/v1/calendars/c1/events?singleEvents=true',
      );
    });

    test('timeouts are 20 seconds', () {
      final dio = build(script: (r, i) => const Reply(200, '{}'));
      expect(dio.options.connectTimeout, const Duration(seconds: 20));
      expect(dio.options.receiveTimeout, const Duration(seconds: 20));
      expect(dio.options.sendTimeout, const Duration(seconds: 20));
    });

    test('a request can add its own headers (Graph Prefer)', () async {
      final dio = build(script: (r, i) => const Reply(200, '{}'));
      await dio.get<String>(
        '/me/calendars',
        options: Options(headers: {'Prefer': 'outlook.timezone="UTC"'}),
      );
      expect(
        adapter.requests.single.header('Prefer'),
        'outlook.timezone="UTC"',
      );
    });

    test('a POST body is JSON and carries no idempotency key', () async {
      final dio = build(script: (r, i) => const Reply(200, '{"id":"e1"}'));
      await dio.post<String>('/events', data: {'summary': 'Dentist'});
      final sent = adapter.requests.single;
      expect(sent.header('Content-Type'), contains('application/json'));
      expect(sent.header('Idempotency-Key'), isNull);
    });

    test('no token: fails as signedOut before any network call', () async {
      token = null;
      final dio = build(script: (r, i) => const Reply(200, '{}'));
      final failure = await failureOf(dio.get<String>('/x'));
      expect(failure, isA<SignedOutFailure>());
      expect(adapter.requests, isEmpty);
    });

    test('a token callback failure keeps its meaning (offline)', () async {
      final dio = createProviderDio(
        baseUrl: 'https://api.test/v1',
        accessToken: () async =>
            throw const ProviderAuthException(AppFailure.offline()),
        refreshAccessToken: () async => null,
        httpClientAdapter: ScriptedAdapter((r, i) => const Reply(200, '{}')),
      );
      expect(await failureOf(dio.get<String>('/x')), isA<OfflineFailure>());
    });
  });

  group('401: one refresh, one replay', () {
    test('refreshes once and replays with the new token', () async {
      final dio = build(
        script: (r, i) => r.header('Authorization') == 'Bearer tok-new'
            ? const Reply(200, '{"ok":true}')
            : const Reply(
                401,
                '{"error":{"code":"InvalidAuthenticationToken"}}',
              ),
      );
      final response = await dio.get<String>('/me/calendars');
      expect(response.statusCode, 200);
      expect(refreshCalls, 1);
      expect(adapter.requests.map((r) => r.header('Authorization')), [
        'Bearer tok-old',
        'Bearer tok-new',
      ]);
    });

    test('a POST is replayed once after 401 (it was not executed)', () async {
      final dio = build(
        script: (r, i) => r.header('Authorization') == 'Bearer tok-new'
            ? const Reply(200, '{"id":"e1"}')
            : const Reply(401),
      );
      await dio.post<String>('/events', data: {'summary': 'x'});
      expect(adapter.requests, hasLength(2));
      expect(adapter.requests.last.method, 'POST');
    });

    test('a second 401 fails as needsReauth; no further refresh', () async {
      final dio = build(script: (r, i) => const Reply(401, '{}'));
      final failure = await failureOf(dio.get<String>('/x'));
      expect(failure, isA<NeedsReauthFailure>());
      expect(failure.statusCode, 401);
      expect(refreshCalls, 1);
      expect(adapter.requests, hasLength(2));
    });

    test(
      'no new token (refresh returns null): needsReauth, no replay',
      () async {
        refreshed = null;
        final dio = build(script: (r, i) => const Reply(401));
        expect(
          await failureOf(dio.get<String>('/x')),
          isA<NeedsReauthFailure>(),
        );
        expect(adapter.requests, hasLength(1));
      },
    );

    test('a refresh that returns the rejected token is not replayed', () async {
      refreshed = 'tok-old';
      final dio = build(script: (r, i) => const Reply(401));
      expect(await failureOf(dio.get<String>('/x')), isA<NeedsReauthFailure>());
      expect(adapter.requests, hasLength(1));
    });

    test('refresh failing while offline is offline, not needsReauth', () async {
      refreshThrows = const ProviderAuthException(AppFailure.offline());
      final dio = build(script: (r, i) => const Reply(401));
      expect(await failureOf(dio.get<String>('/x')), isA<OfflineFailure>());
    });

    test('a refresh the provider says is revoked is needsReauth', () async {
      refreshThrows = const ProviderAuthException(AppFailure.needsReauth());
      final dio = build(script: (r, i) => const Reply(401));
      expect(await failureOf(dio.get<String>('/x')), isA<NeedsReauthFailure>());
    });

    test('concurrent 401s share one refresh', () async {
      final gate = Completer<String?>();
      final dio = build(
        script: (r, i) => r.header('Authorization') == 'Bearer tok-new'
            ? const Reply(200, '{}')
            : const Reply(401),
        refresh: () {
          refreshCalls++;
          return gate.future;
        },
      );
      final calls = [
        dio.get<String>('/a'),
        dio.get<String>('/b'),
        dio.get<String>('/c'),
      ];
      await Future<void>.delayed(const Duration(milliseconds: 20));
      token = 'tok-new';
      gate.complete('tok-new');
      final responses = await Future.wait(calls);
      expect(responses.map((r) => r.statusCode), [200, 200, 200]);
      expect(refreshCalls, 1);
    });

    test(
      'a token that already changed is replayed without a refresh',
      () async {
        final dio = build(
          script: (r, i) {
            if (i == 0) {
              // Another request refreshed while this one was in flight.
              token = 'tok-new';
              return const Reply(401);
            }
            return const Reply(200, '{}');
          },
        );
        final response = await dio.get<String>('/x');
        expect(response.statusCode, 200);
        expect(refreshCalls, 0);
        expect(adapter.requests.last.header('Authorization'), 'Bearer tok-new');
      },
    );

    test('a 401 after a retry still refreshes once', () async {
      final dio = build(
        script: (r, i) {
          if (i == 0) return const Reply(503);
          if (r.header('Authorization') == 'Bearer tok-old') {
            return const Reply(401);
          }
          return const Reply(200, '{}');
        },
      );
      final response = await dio.get<String>('/x');
      expect(response.statusCode, 200);
      expect(refreshCalls, 1);
    });
  });

  group('retries', () {
    test('GET retries 503 with exponential backoff and jitter', () async {
      final dio = build(
        script: (r, i) => i < 2 ? const Reply(503) : const Reply(200, '{}'),
      );
      await dio.get<String>('/x');
      expect(adapter.requests, hasLength(3));
      expect(sleeps, hasLength(2));
      // 50-100% of 500 ms, then of 1000 ms.
      expect(sleeps[0].inMilliseconds, inInclusiveRange(250, 500));
      expect(sleeps[1].inMilliseconds, inInclusiveRange(500, 1000));
    });

    test('gives up after maxRetries and maps 503 to server', () async {
      final dio = build(script: (r, i) => const Reply(503));
      final failure = await failureOf(dio.get<String>('/x'));
      expect(failure, isA<ServerFailure>());
      expect(failure.statusCode, 503);
      expect(adapter.requests, hasLength(3));
    });

    test('429 honors Retry-After seconds', () async {
      final dio = build(
        script: (r, i) => i == 0
            ? const Reply(429, '{}', {'retry-after': '7'})
            : const Reply(200, '{}'),
      );
      await dio.get<String>('/x');
      expect(sleeps, [const Duration(seconds: 7)]);
    });

    test('a Retry-After longer than the cap fails without waiting', () async {
      final dio = build(
        script: (r, i) => const Reply(429, '{}', {'retry-after': '600'}),
      );
      final failure = await failureOf(dio.get<String>('/x'));
      expect(failure, isA<ServerFailure>());
      expect(failure.statusCode, 429);
      expect(sleeps, isEmpty);
      expect(adapter.requests, hasLength(1));
    });

    test('connection errors are retried for GET', () async {
      final dio = build(
        script: (r, i) =>
            i == 0 ? const Reply.connectionError() : const Reply(200, '{}'),
      );
      await dio.get<String>('/x');
      expect(adapter.requests, hasLength(2));
    });

    test('a connection error that persists maps to offline', () async {
      final dio = build(script: (r, i) => const Reply.connectionError());
      expect(await failureOf(dio.get<String>('/x')), isA<OfflineFailure>());
      expect(adapter.requests, hasLength(3));
    });

    test('PUT and DELETE are retried; POST and PATCH never are', () async {
      for (final method in ['PUT', 'DELETE']) {
        final dio = build(
          script: (r, i) => i == 0 ? const Reply(503) : const Reply(200, '{}'),
        );
        await dio.request<String>('/x', options: Options(method: method));
        expect(adapter.requests, hasLength(2), reason: method);
      }
      for (final method in ['POST', 'PATCH']) {
        sleeps.clear();
        final dio = build(script: (r, i) => const Reply(503));
        final failure = await failureOf(
          dio.request<String>(
            '/x',
            options: Options(method: method),
            data: {},
          ),
        );
        expect(failure, isA<ServerFailure>(), reason: method);
        expect(adapter.requests, hasLength(1), reason: method);
        expect(sleeps, isEmpty, reason: method);
      }
    });

    test('a POST connection error is not retried', () async {
      final dio = build(script: (r, i) => const Reply.connectionError());
      await failureOf(dio.post<String>('/x', data: {}));
      expect(adapter.requests, hasLength(1));
    });

    test('Google 403 rateLimitExceeded and userRateLimitExceeded are retried '
        'for GET', () async {
      for (final body in [_rateLimit403, _userRateLimit403]) {
        final dio = build(
          script: (r, i) => i == 0 ? Reply(403, body) : const Reply(200, '{}'),
        );
        await dio.get<String>('/x');
        expect(adapter.requests, hasLength(2), reason: body);
      }
    });

    test('a quota 403 that outlives the retries maps to server(403)', () async {
      final dio = build(script: (r, i) => const Reply(403, _rateLimit403));
      final failure = await failureOf(dio.get<String>('/x'));
      expect(failure, isA<ServerFailure>());
      expect(failure.statusCode, 403);
      expect(failure.serverCode, 'rateLimitExceeded');
      expect(adapter.requests, hasLength(3));
    });

    test('a quota 403 on a POST is not retried', () async {
      final dio = build(script: (r, i) => const Reply(403, _rateLimit403));
      await failureOf(dio.post<String>('/x', data: {}));
      expect(adapter.requests, hasLength(1));
    });

    test('403 insufficientPermissions is not retried: forbidden', () async {
      final dio = build(script: (r, i) => const Reply(403, _insufficient403));
      final failure = await failureOf(dio.get<String>('/x'));
      expect(failure, isA<ForbiddenFailure>());
      expect(failure.serverCode, 'insufficientPermissions');
      expect(adapter.requests, hasLength(1));
    });

    test('other 4xx are never retried', () async {
      for (final status in [400, 403, 404, 409, 410]) {
        final dio = build(script: (r, i) => Reply(status, '{}'));
        await failureOf(dio.get<String>('/x'));
        expect(adapter.requests, hasLength(1), reason: '$status');
      }
    });

    test('the Google 403 retry also applies to a custom policy', () async {
      final dio = build(
        policy: const RetryPolicy(maxRetries: 1),
        script: (r, i) => const Reply(403, _rateLimit403),
      );
      await failureOf(dio.get<String>('/x'));
      expect(adapter.requests, hasLength(2));
    });
  });

  group('responses', () {
    test('an empty body (204) decodes to an empty map', () async {
      final dio = build(script: (r, i) => const Reply(204));
      final response = await dio.delete<String>('/events/e1');
      expect(decodeProviderJson(response.data), isEmpty);
    });

    test('a body that is not JSON is invalidResponse', () async {
      final dio = build(
        script: (r, i) => const Reply(200, '<html>oops</html>'),
      );
      final response = await dio.get<String>('/x');
      expect(
        mapProviderError(_thrown(() => decodeProviderJson(response.data))),
        isA<InvalidResponseFailure>(),
      );
    });

    test('a JSON array or scalar is invalidResponse', () {
      for (final body in ['[1,2]', '"text"', '42']) {
        expect(
          mapProviderError(_thrown(() => decodeProviderJson(body))),
          isA<InvalidResponseFailure>(),
          reason: body,
        );
      }
    });

    test('a truncated body is invalidResponse', () {
      expect(
        mapProviderError(_thrown(() => decodeProviderJson('{"items":[{"id"'))),
        isA<InvalidResponseFailure>(),
      );
    });
  });
}

Object _thrown(void Function() body) {
  try {
    body();
  } on Object catch (e) {
    return e;
  }
  fail('expected an exception');
}
