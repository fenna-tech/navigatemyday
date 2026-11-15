import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/http/nmd_dio.dart';
import 'package:navigatemyday/data/http/single_flight.dart';
import 'package:navigatemyday/data/http/uuid_v4.dart';

import 'scripted_adapter.dart';

void main() {
  late Map<String, String> tokens;
  late int restoreCalls;
  late List<Duration> sleeps;
  late ScriptedAdapter adapter;

  Dio build({
    Reply Function(SentRequest request, int index)? script,
    Future<void> Function()? restore,
    RetryPolicy policy = const RetryPolicy(),
  }) {
    adapter = ScriptedAdapter(script ?? (r, i) => const Reply(200, '{}'));
    return createNmdDio(
      baseUrl: 'https://api.test/nmd',
      deviceId: () async => 'device-1234',
      tokenFor: (id) async => tokens[id],
      restore:
          restore ??
          () async {
            restoreCalls++;
          },
      httpClientAdapter: adapter,
      policy: policy,
      random: Random(1),
      sleep: (d) async => sleeps.add(d),
      newIdempotencyKey: () => 'key-${adapter.requests.length}-${_keys++}',
    );
  }

  setUp(() {
    tokens = {'g1': 'tok1'};
    restoreCalls = 0;
    sleeps = [];
    _keys = 0;
  });

  Options forGroup(String id) => Options(extra: {kGroupIdExtra: id});

  group('headers and auth', () {
    test('sends X-Device-Id and JSON content type on every request', () async {
      final dio = build();
      await dio.get<dynamic>('/groups/g1/members');
      final sent = adapter.requests.single;
      expect(sent.header('X-Device-Id'), 'device-1234');
      expect(sent.header('Content-Type'), contains('application/json'));
      expect(sent.uri.toString(), 'https://api.test/nmd/groups/g1/members');
    });

    test('adds the group bearer token only for group requests', () async {
      final dio = build();
      await dio.get<dynamic>('/groups/g1/members', options: forGroup('g1'));
      await dio.post<dynamic>('/groups/join', data: {'code': 'ABCD'});
      expect(adapter.requests[0].header('Authorization'), 'Bearer tok1');
      expect(adapter.requests[1].header('Authorization'), isNull);
    });

    test(
      'a group request without a token fails before any network call',
      () async {
        final dio = build();
        await expectLater(
          dio.get<dynamic>('/groups/g2', options: forGroup('g2')),
          throwsA(
            isA<DioException>().having(
              (e) => e.error,
              'error',
              isA<MissingTokenException>(),
            ),
          ),
        );
        expect(adapter.requests, isEmpty);
      },
    );

    test('a failing device id store rejects the request', () async {
      final dio = createNmdDio(
        baseUrl: 'https://api.test',
        deviceId: () async => throw StateError('keychain'),
        tokenFor: (_) async => null,
        restore: () async {},
        httpClientAdapter: adapter = ScriptedAdapter(
          (r, i) => const Reply(200, '{}'),
        ),
      );
      await expectLater(
        dio.get<dynamic>('/x'),
        throwsA(
          isA<DioException>().having(
            (e) => e.error,
            'error',
            isA<StateError>(),
          ),
        ),
      );
      expect(adapter.requests, isEmpty);
    });

    test('timeouts are 10 s connect and 20 s receive', () {
      final dio = build();
      expect(dio.options.connectTimeout, const Duration(seconds: 10));
      expect(dio.options.receiveTimeout, const Duration(seconds: 20));
    });
  });

  group('idempotency key', () {
    test('mutating calls get a key, reads do not', () async {
      final dio = build();
      await dio.get<dynamic>('/a');
      await dio.post<dynamic>('/a', data: {});
      await dio.patch<dynamic>('/a', data: {});
      await dio.put<dynamic>('/a', data: {});
      await dio.delete<dynamic>('/a');
      expect(adapter.requests[0].header('Idempotency-Key'), isNull);
      for (final r in adapter.requests.skip(1)) {
        expect(r.header('Idempotency-Key'), isNotNull);
      }
      expect(
        adapter.requests
            .skip(1)
            .map((r) => r.header('Idempotency-Key'))
            .toSet(),
        hasLength(4),
      );
    });

    test('can be switched off per request', () async {
      final dio = build();
      await dio.post<dynamic>(
        '/sync',
        data: {},
        options: Options(extra: {kNoIdempotencyKeyExtra: true}),
      );
      expect(adapter.requests.single.header('Idempotency-Key'), isNull);
    });

    test('is reused when the request is retried', () async {
      final dio = build(
        script: (r, i) => i == 0 ? const Reply(503) : const Reply(200, '{}'),
      );
      await dio.put<dynamic>('/groups/g1/daysheet/2026-11-15', data: {});
      expect(adapter.requests, hasLength(2));
      final first = adapter.requests[0].header('Idempotency-Key');
      expect(first, isNotNull);
      expect(adapter.requests[1].header('Idempotency-Key'), first);
    });

    test('is fresh on the retry after a 401 restore', () async {
      final dio = build(
        script: (r, i) => i == 0 ? const Reply(401) : const Reply(200, '{}'),
        restore: () async => tokens['g1'] = 'fresh',
      );
      await dio.post<dynamic>(
        '/groups/g1/places',
        data: {'name': 'x'},
        options: forGroup('g1'),
      );
      expect(adapter.requests, hasLength(2));
      expect(adapter.requests[0].header('Idempotency-Key'), isNotNull);
      expect(
        adapter.requests[1].header('Idempotency-Key'),
        isNot(adapter.requests[0].header('Idempotency-Key')),
      );
    });
  });

  group('retry policy', () {
    test('retries GET on connection errors, at most 2 times', () async {
      final dio = build(script: (r, i) => const Reply.connectionError());
      await expectLater(
        dio.get<dynamic>('/a'),
        throwsA(
          isA<DioException>().having(
            (e) => e.type,
            'type',
            DioExceptionType.connectionError,
          ),
        ),
      );
      expect(adapter.requests, hasLength(3));
      expect(sleeps, hasLength(2));
    });

    test('retries PUT and DELETE on 502/503/504 then succeeds', () async {
      for (final status in [502, 503, 504]) {
        final dio = build(
          script: (r, i) => i < 2 ? Reply(status) : const Reply(200, '{}'),
        );
        final res = await dio.delete<dynamic>(
          '/groups/g1',
          options: forGroup('g1'),
        );
        expect(res.statusCode, 200);
        expect(adapter.requests, hasLength(3), reason: 'status $status');
      }
    });

    test('retries 429', () async {
      final dio = build(
        script: (r, i) => i == 0 ? const Reply(429) : const Reply(200, '{}'),
      );
      await dio.get<dynamic>('/a');
      expect(adapter.requests, hasLength(2));
    });

    test('never retries POST or PATCH', () async {
      final dio = build(script: (r, i) => const Reply(503));
      await expectLater(
        dio.post<dynamic>('/groups', data: {}),
        throwsA(isA<DioException>()),
      );
      await expectLater(
        dio.patch<dynamic>('/groups/g1', data: {}),
        throwsA(isA<DioException>()),
      );
      expect(adapter.requests, hasLength(2));
    });

    test('never retries 400, 403, 404, 409, 410 or 500', () async {
      for (final status in [400, 403, 404, 409, 410, 500]) {
        final dio = build(script: (r, i) => Reply(status));
        await expectLater(dio.get<dynamic>('/a'), throwsA(isA<DioException>()));
        expect(adapter.requests, hasLength(1), reason: 'status $status');
      }
    });

    test('a 401 without a group is not retried', () async {
      final dio = build(script: (r, i) => const Reply(401));
      await expectLater(dio.get<dynamic>('/a'), throwsA(isA<DioException>()));
      expect(adapter.requests, hasLength(1));
      expect(restoreCalls, 0);
    });

    test('backoff is exponential with jitter', () async {
      final dio = build(script: (r, i) => const Reply(503));
      await expectLater(dio.get<dynamic>('/a'), throwsA(isA<DioException>()));
      expect(sleeps[0].inMilliseconds, inInclusiveRange(250, 500));
      expect(sleeps[1].inMilliseconds, inInclusiveRange(500, 1000));
    });

    test('Retry-After (seconds) is honored', () async {
      final dio = build(
        script: (r, i) => i == 0
            ? const Reply(429, '', {'retry-after': '7'})
            : const Reply(200, '{}'),
      );
      await dio.get<dynamic>('/a');
      expect(sleeps, [const Duration(seconds: 7)]);
    });

    test('a Retry-After beyond the cap is not waited for', () async {
      final dio = build(
        script: (r, i) => const Reply(503, '', {'retry-after': '3600'}),
      );
      await expectLater(dio.get<dynamic>('/a'), throwsA(isA<DioException>()));
      expect(adapter.requests, hasLength(1));
      expect(sleeps, isEmpty);
    });

    test('noRetry switches retrying off', () async {
      final dio = build(script: (r, i) => const Reply(503));
      await expectLater(
        dio.get<dynamic>('/a', options: Options(extra: {kNoRetryExtra: true})),
        throwsA(isA<DioException>()),
      );
      expect(adapter.requests, hasLength(1));
    });
  });

  group('401 restore', () {
    test('restores once, then retries with the refreshed token', () async {
      final dio = build(
        script: (r, i) => r.header('Authorization') == 'Bearer fresh'
            ? const Reply(200, '{"ok":true}')
            : const Reply(401),
        restore: () async {
          restoreCalls++;
          tokens['g1'] = 'fresh';
        },
      );
      final res = await dio.get<dynamic>(
        '/groups/g1/members',
        options: forGroup('g1'),
      );
      expect(res.statusCode, 200);
      expect(restoreCalls, 1);
      expect(adapter.requests, hasLength(2));
      expect(adapter.requests[0].header('Authorization'), 'Bearer tok1');
      expect(adapter.requests[1].header('Authorization'), 'Bearer fresh');
    });

    test('a second 401 after the restore is not retried again', () async {
      final dio = build(
        script: (r, i) => const Reply(401),
        restore: () async {
          restoreCalls++;
          tokens['g1'] = 'fresh';
        },
      );
      await expectLater(
        dio.get<dynamic>('/groups/g1/members', options: forGroup('g1')),
        throwsA(isA<DioException>()),
      );
      expect(restoreCalls, 1);
      expect(adapter.requests, hasLength(2));
    });

    test('concurrent 401s share one restore and all retry', () async {
      tokens['g2'] = 'tok2';
      var restores = 0;
      final flight = SingleFlight<void>();
      final dio = build(
        script: (r, i) => r.header('Authorization')!.contains('fresh')
            ? const Reply(200, '{}')
            : const Reply(401),
        // The repository wraps its restore in a SingleFlight the same way.
        restore: () => flight.run(() async {
          restores++;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          tokens['g1'] = 'fresh1';
          tokens['g2'] = 'fresh2';
        }),
      );
      final results = await Future.wait([
        dio.get<dynamic>('/groups/g1/a', options: forGroup('g1')),
        dio.get<dynamic>('/groups/g2/b', options: forGroup('g2')),
        dio.get<dynamic>('/groups/g1/c', options: forGroup('g1')),
      ]);
      expect(results.map((r) => r.statusCode), [200, 200, 200]);
      expect(restores, 1);
      expect(
        adapter.requests.where(
          (r) => r.header('Authorization')!.contains('fresh'),
        ),
        hasLength(3),
      );
    });

    test('a 401 for a token that was refreshed meanwhile retries without a new restore', () async {
      final dio = build(
        script: (r, i) {
          if (r.header('Authorization') == 'Bearer fresh') {
            return const Reply(200, '{}');
          }
          tokens['g1'] = 'fresh'; // another request restored during flight
          return const Reply(401);
        },
      );
      final res = await dio.get<dynamic>(
        '/groups/g1/x',
        options: forGroup('g1'),
      );
      expect(res.statusCode, 200);
      expect(restoreCalls, 0);
      expect(adapter.requests, hasLength(2));
    });

    test('an unchanged token after the restore is not retried', () async {
      final dio = build(script: (r, i) => const Reply(401));
      await expectLater(
        dio.get<dynamic>('/groups/g1/members', options: forGroup('g1')),
        throwsA(isA<DioException>()),
      );
      expect(restoreCalls, 1);
      expect(adapter.requests, hasLength(1));
    });

    test(
      'a group missing from the restore answer fails with the 401',
      () async {
        final dio = build(
          script: (r, i) => const Reply(401, '{"code":"unauthorized"}'),
          restore: () async {
            restoreCalls++;
            tokens.remove('g1');
          },
        );
        await expectLater(
          dio.get<dynamic>('/groups/g1/members', options: forGroup('g1')),
          throwsA(
            isA<DioException>().having(
              (e) => e.response?.statusCode,
              'status',
              401,
            ),
          ),
        );
        expect(adapter.requests, hasLength(1));
      },
    );

    test('a failing restore surfaces its error', () async {
      final dio = build(
        script: (r, i) => const Reply(401),
        restore: () async => throw StateError('restore failed'),
      );
      await expectLater(
        dio.get<dynamic>('/groups/g1/members', options: forGroup('g1')),
        throwsA(
          isA<DioException>().having(
            (e) => e.error,
            'error',
            isA<StateError>(),
          ),
        ),
      );
    });

    test('noRestore skips the restore', () async {
      final dio = build(script: (r, i) => const Reply(401));
      await expectLater(
        dio.post<dynamic>(
          '/groups/restore',
          data: {},
          options: Options(extra: {kGroupIdExtra: 'g1', kNoRestoreExtra: true}),
        ),
        throwsA(isA<DioException>()),
      );
      expect(restoreCalls, 0);
    });
  });

  test('uuidV4 produces a v4 UUID', () {
    final id = uuidV4(Random(7));
    expect(
      id,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
    expect(uuidV4(), isNot(uuidV4()));
  });
}

int _keys = 0;
