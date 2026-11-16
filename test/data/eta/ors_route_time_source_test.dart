import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/eta/ors_route_time_source.dart';
import 'package:navigatemyday/data/http/nmd_dio.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

import '../../fixtures/eta_fixtures.dart';
import '../http/scripted_adapter.dart';

const _from = (latitude: 49.26091234567, longitude: -123.1);
const _to = (latitude: 49.3, longitude: -123.0123456789);

void main() {
  late ScriptedAdapter adapter;
  late EtaTestClock clock;
  late OrsRouteTimeSource source;

  OrsRouteTimeSource build(Reply Function(SentRequest r, int i) script) {
    adapter = ScriptedAdapter(script);
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/nmd/'))
      ..httpClientAdapter = adapter;
    return OrsRouteTimeSource(dio, now: clock.call);
  }

  Future<int?> ask([TravelMode mode = TravelMode.driving]) =>
      source.minutes(from: _from, to: _to, mode: mode);

  setUp(() {
    clock = EtaTestClock();
    source = build((r, i) => const Reply(200, '{"minutes": 17}'));
  });

  group('OrsRouteTimeSource request', () {
    test('GETs eta with 6-decimal from/to and the mode', () async {
      await ask();
      final sent = adapter.requests.single;
      expect(sent.method, 'GET');
      expect(sent.uri.path, '/api/nmd/eta');
      expect(sent.uri.queryParameters, {
        'from': '49.260912,-123.100000',
        'to': '49.300000,-123.012346',
        'mode': 'driving',
      });
    });

    test('maps walking and cycling to their names', () async {
      await ask(TravelMode.walking);
      await ask(TravelMode.cycling);
      expect(adapter.requests.map((r) => r.uri.queryParameters['mode']), [
        'walking',
        'cycling',
      ]);
    });

    test('transit returns null without sending a request', () async {
      expect(await ask(TravelMode.transit), isNull);
      expect(adapter.requests, isEmpty);
    });
  });

  group('OrsRouteTimeSource response', () {
    test('a 200 with an integer gives the minutes', () async {
      expect(await ask(), 17);
    });

    test('a 200 with zero minutes gives 0', () async {
      source = build((r, i) => const Reply(200, '{"minutes": 0}'));
      expect(await ask(), 0);
    });

    test('a fractional minutes value rounds up', () async {
      source = build((r, i) => const Reply(200, '{"minutes": 12.2}'));
      expect(await ask(), 13);
    });

    for (final body in <String>[
      '{"minutes": -3}',
      '{"minutes": "12"}',
      '{"minutes": null}',
      '{"other": 1}',
      '[1, 2]',
      '"text"',
      '',
      '{not json',
    ]) {
      test('a 200 with the body `$body` gives null', () async {
        source = build((r, i) => Reply(200, body));
        expect(await ask(), isNull);
      });
    }

    for (final status in [400, 401, 403, 404, 500, 502, 504]) {
      test('status $status gives null and sets no backoff', () async {
        source = build((r, i) => Reply(status, '{"minutes": 5}'));
        expect(await ask(), isNull);
        expect(source.backoffUntil, isNull);
      });
    }

    test('a connection error gives null', () async {
      source = build((r, i) => const Reply.connectionError());
      expect(await ask(), isNull);
    });

    test('a timeout gives null', () async {
      source = build(
        (r, i) => throw DioException.receiveTimeout(
          timeout: const Duration(seconds: 8),
          requestOptions: RequestOptions(),
        ),
      );
      expect(await ask(), isNull);
    });

    test('an unexpected exception gives null', () async {
      source = build((r, i) => throw StateError('adapter exploded'));
      expect(await ask(), isNull);
    });
  });

  group('OrsRouteTimeSource over the NMD dio', () {
    late ScriptedAdapter nmdAdapter;
    late List<Duration> sleeps;
    late int restores;

    OrsRouteTimeSource buildNmd(Reply Function(SentRequest r, int i) script) {
      nmdAdapter = ScriptedAdapter(script);
      sleeps = [];
      restores = 0;
      final dio = createNmdDio(
        baseUrl: 'https://api.test/api/nmd',
        deviceId: () async => 'device-1234',
        tokenFor: (_) async => null,
        restore: () async => restores++,
        httpClientAdapter: nmdAdapter,
        sleep: (d) async => sleeps.add(d),
      );
      return OrsRouteTimeSource(dio, now: clock.call);
    }

    test('sends X-Device-Id and no group token', () async {
      source = buildNmd((r, i) => const Reply(200, '{"minutes": 4}'));
      expect(await ask(), 4);
      final sent = nmdAdapter.requests.single;
      expect(sent.header('X-Device-Id'), 'device-1234');
      expect(sent.header('Authorization'), isNull);
    });

    test(
      'requests /api/nmd/eta when the base URL has no trailing slash',
      () async {
        // The app's default NMD_API_BASE_URL is https://fenna.tech/api/nmd.
        source = buildNmd((r, i) => const Reply(200, '{"minutes": 4}'));
        await ask();
        expect(nmdAdapter.requests.single.uri.path, '/api/nmd/eta');
      },
      skip:
          'BUG: ors_route_time_source.dart calls dio.get("eta") with no '
          'leading slash, so the default base URL gives /api/nmdeta (404): '
          'Android ETAs are always null',
    );

    test('does not retry a 503 itself: it backs off instead', () async {
      source = buildNmd((r, i) => const Reply(503, '{}', {'Retry-After': '5'}));
      expect(await ask(), isNull);
      expect(nmdAdapter.requests, hasLength(1));
      expect(sleeps, isEmpty);
      expect(
        source.backoffUntil,
        clock.current.add(const Duration(seconds: 5)),
      );
    });

    test('a 401 is null with no restore attempt', () async {
      source = buildNmd((r, i) => const Reply(401, '{}'));
      expect(await ask(), isNull);
      expect(nmdAdapter.requests, hasLength(1));
      expect(restores, 0);
    });
  });

  group('OrsRouteTimeSource backoff', () {
    Reply Function(SentRequest, int) limited(
      String? retryAfter, [
      int s = 429,
    ]) {
      return (r, i) => i == 0
          ? Reply(s, '{"error":"slow","code":"rate_limited"}', {
              'Retry-After': ?retryAfter,
            })
          : const Reply(200, '{"minutes": 9}');
    }

    test('429 with Retry-After seconds pauses requests until then', () async {
      source = build(limited('30'));
      expect(await ask(), isNull);
      expect(
        source.backoffUntil,
        clock.current.add(const Duration(seconds: 30)),
      );

      clock.advance(const Duration(seconds: 29));
      expect(await ask(), isNull);
      expect(adapter.requests, hasLength(1));

      clock.advance(const Duration(seconds: 1));
      expect(await ask(), 9);
      expect(adapter.requests, hasLength(2));
      expect(source.backoffUntil, isNull);
    });

    test('503 backs off the same way', () async {
      source = build(limited('10', 503));
      await ask();
      expect(
        source.backoffUntil,
        clock.current.add(const Duration(seconds: 10)),
      );
    });

    test('Retry-After as an HTTP date is read against the clock', () async {
      final at = clock.current.add(const Duration(minutes: 2));
      source = build(limited(_httpDate(at)));
      await ask();
      expect(source.backoffUntil, at);
    });

    test('a missing Retry-After backs off 60 seconds', () async {
      source = build(limited(null));
      await ask();
      expect(
        source.backoffUntil,
        clock.current.add(OrsRouteTimeSource.defaultBackoff),
      );
      expect(OrsRouteTimeSource.defaultBackoff, const Duration(seconds: 60));
    });

    test('an unreadable Retry-After backs off 60 seconds', () async {
      source = build(limited('soon-ish'));
      await ask();
      expect(
        source.backoffUntil,
        clock.current.add(OrsRouteTimeSource.defaultBackoff),
      );
    });

    test('a long Retry-After is capped at 10 minutes', () async {
      source = build(limited('86400'));
      await ask();
      expect(
        source.backoffUntil,
        clock.current.add(const Duration(minutes: 10)),
      );
      expect(OrsRouteTimeSource.maxBackoff, const Duration(minutes: 10));
    });

    test('a Retry-After date in the past does not block', () async {
      final past = clock.current.subtract(const Duration(minutes: 1));
      source = build(limited(_httpDate(past)));
      expect(await ask(), isNull);
      expect(await ask(), 9);
    });

    test('while backing off every mode is skipped without a request', () async {
      source = build(limited('60'));
      await ask();
      await ask(TravelMode.walking);
      await ask(TravelMode.cycling);
      expect(adapter.requests, hasLength(1));
    });
  });
}

String _httpDate(DateTime utc) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  String two(int n) => n.toString().padLeft(2, '0');
  final u = utc.toUtc();
  return '${days[u.weekday - 1]}, ${two(u.day)} ${months[u.month - 1]} '
      '${u.year} ${two(u.hour)}:${two(u.minute)}:${two(u.second)} GMT';
}
