import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/google_address_search.dart';
import 'package:navigatemyday/data/places/google_app_identity.dart';

import '../http/scripted_adapter.dart';

const String _key = 'AIza-test-key-not-real';
const String _token = '11111111-2222-4333-8444-555555555555';

const String _autocompleteBody = '''
{
  "suggestions": [
    {
      "placePrediction": {
        "place": "places/ChIJ1",
        "placeId": "ChIJ1",
        "text": {"text": "742 Evergreen Terrace, Boston, MA, USA", "matches": [{"endOffset": 3}]},
        "structuredFormat": {
          "mainText": {"text": "742 Evergreen Terrace"},
          "secondaryText": {"text": "Boston, MA, USA"}
        },
        "types": ["street_address"]
      }
    },
    {"queryPrediction": {"text": {"text": "742 evergreen pizza"}}},
    {
      "placePrediction": {
        "placeId": "ChIJ2",
        "text": {"text": "Evergreen Park"}
      }
    },
    {"placePrediction": {"placeId": "", "text": {"text": "no id"}}},
    {"placePrediction": {"placeId": "ChIJ4"}}
  ]
}
''';

const String _detailsBody = '''
{
  "id": "ChIJ1",
  "formattedAddress": "742 Evergreen Terrace, Boston, MA 02108, USA",
  "location": {"latitude": 42.3601, "longitude": -71.0589}
}
''';

class _ThrowingAdapter implements HttpClientAdapter {
  _ThrowingAdapter(this.type);

  final DioExceptionType type;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    throw DioException(requestOptions: options, type: type);
  }

  @override
  void close({bool force = false}) {}
}

GooglePlacesAddressSearch _client(
  ScriptedAdapter adapter, {
  Map<String, String> appHeaders = const {},
}) => GooglePlacesAddressSearch(
  apiKey: _key,
  appHeaders: appHeaders,
  httpClientAdapter: adapter,
);

void main() {
  group('suggest', () {
    test('POSTs the autocomplete request and maps place predictions', () async {
      final adapter = ScriptedAdapter(
        (_, _) => const Reply(200, _autocompleteBody),
      );
      final result = await _client(
        adapter,
        appHeaders: {'X-Ios-Bundle-Identifier': 'tech.fenna.navigatemyday'},
      ).suggest('  742 ever ', sessionToken: _token, languageCode: 'en-US');

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(
        request.uri.toString(),
        'https://places.googleapis.com/v1/places:autocomplete',
      );
      expect(request.header('X-Goog-Api-Key'), _key);
      expect(request.header('X-Goog-FieldMask'), kAutocompleteFieldMask);
      expect(request.header('Content-Type'), contains('application/json'));
      expect(
        request.header('X-Ios-Bundle-Identifier'),
        'tech.fenna.navigatemyday',
      );
      final body = jsonDecode(request.body as String) as Map<String, dynamic>;
      expect(body, {
        'input': '742 ever',
        'sessionToken': _token,
        'languageCode': 'en-US',
      });
      // No position: no location bias, origin or restriction (P-R59).
      expect(body.keys, isNot(contains('locationBias')));
      expect(body.keys, isNot(contains('origin')));
      expect(body.keys, isNot(contains('locationRestriction')));

      final suggestions = result.valueOrNull!;
      expect(suggestions.map((s) => s.placeId), ['ChIJ1', 'ChIJ2']);
      expect(suggestions[0].primaryText, '742 Evergreen Terrace');
      expect(suggestions[0].secondaryText, 'Boston, MA, USA');
      expect(suggestions[0].fullText, '742 Evergreen Terrace, Boston, MA, USA');
      // Without structuredFormat the full text is the primary text.
      expect(suggestions[1].primaryText, 'Evergreen Park');
      expect(suggestions[1].secondaryText, isNull);
    });

    test('P-R59: with a position the request is biased towards it and '
        'asks for distances', () async {
      final adapter = ScriptedAdapter((_, _) => const Reply(200, '{}'));
      await _client(adapter).suggest(
        'pizza pizza',
        sessionToken: _token,
        near: (latitude: 42.9849, longitude: -81.2453),
      );
      final request = adapter.requests.single;
      expect(
        request.header('X-Goog-FieldMask'),
        contains('suggestions.placePrediction.distanceMeters'),
      );
      final body = jsonDecode(request.body as String) as Map<String, dynamic>;
      const point = {'latitude': 42.9849, 'longitude': -81.2453};
      expect(body['locationBias'], {
        'circle': {'center': point, 'radius': kAutocompleteBiasRadiusMeters},
      });
      expect(body['origin'], point);
      // A bias, never a restriction: farther places can still be found.
      expect(body.keys, isNot(contains('locationRestriction')));
    });

    test('P-R59: an out-of-range position is ignored', () async {
      final adapter = ScriptedAdapter((_, _) => const Reply(200, '{}'));
      await _client(adapter).suggest(
        'pizza',
        sessionToken: _token,
        near: (latitude: double.nan, longitude: 0),
      );
      await _client(adapter).suggest(
        'pizza',
        sessionToken: _token,
        near: (latitude: 91, longitude: 0),
      );
      for (final request in adapter.requests) {
        final body = jsonDecode(request.body as String) as Map;
        expect(body.keys, isNot(contains('locationBias')));
        expect(body.keys, isNot(contains('origin')));
      }
    });

    test('P-R59: suggestions come back nearest first', () async {
      const body = '''
{
  "suggestions": [
    {"placePrediction": {"placeId": "far", "text": {"text": "Pizza Pizza, Dundas St W, Toronto, ON"}, "distanceMeters": 170000}},
    {"placePrediction": {"placeId": "none", "text": {"text": "Pizza Pizza, somewhere"}}},
    {"placePrediction": {"placeId": "near", "text": {"text": "Pizza Pizza, Dundas Street, London, ON"}, "distanceMeters": 900}},
    {"placePrediction": {"placeId": "mid", "text": {"text": "Pizza Pizza, Wellington Rd, London, ON"}, "distanceMeters": 4200}}
  ]
}
''';
      final adapter = ScriptedAdapter((_, _) => const Reply(200, body));
      final result = await _client(adapter).suggest(
        'pizza pizza',
        sessionToken: _token,
        near: (latitude: 42.98, longitude: -81.24),
      );
      final suggestions = result.valueOrNull!;
      expect(suggestions.map((s) => s.placeId), ['near', 'mid', 'far', 'none']);
      expect(suggestions.map((s) => s.distanceMeters), [
        900,
        4200,
        170000,
        null,
      ]);
    });

    test('the key is only in a header, never in the URL or body', () async {
      final adapter = ScriptedAdapter((_, _) => const Reply(200, '{}'));
      await _client(adapter).suggest('abc', sessionToken: _token);
      final request = adapter.requests.single;
      expect(request.uri.toString(), isNot(contains(_key)));
      expect(request.uri.query, isEmpty);
      expect(request.body as String, isNot(contains(_key)));
    });

    test('omits languageCode when none is given', () async {
      final adapter = ScriptedAdapter((_, _) => const Reply(200, '{}'));
      await _client(adapter)
          .suggest('abc', sessionToken: _token, languageCode: ' ');
      final body = jsonDecode(adapter.requests.single.body as String) as Map;
      expect(body.keys, isNot(contains('languageCode')));
    });

    test('fewer than 2 characters makes no request', () async {
      final adapter = ScriptedAdapter((_, _) => const Reply(200, '{}'));
      final client = _client(adapter);
      for (final query in ['', ' ', 'a', ' a ']) {
        final result = await client.suggest(query, sessionToken: _token);
        expect(result.valueOrNull, isEmpty, reason: '"$query"');
      }
      expect(adapter.requests, isEmpty);
      await client.suggest('ab', sessionToken: _token);
      expect(adapter.requests, hasLength(1));
    });

    test('no match ({}) is Ok(empty)', () async {
      final adapter = ScriptedAdapter((_, _) => const Reply(200, '{}'));
      final result = await _client(adapter)
          .suggest('zzzz', sessionToken: _token);
      expect(result.isOk, isTrue);
      expect(result.valueOrNull, isEmpty);
    });

    test('an empty suggestions list is Ok(empty)', () async {
      final adapter = ScriptedAdapter(
        (_, _) => const Reply(200, '{"suggestions": []}'),
      );
      final result = await _client(adapter)
          .suggest('zzzz', sessionToken: _token);
      expect(result.valueOrNull, isEmpty);
    });

    group('failures map to AppFailure', () {
      Future<AppFailure> fail(Reply reply) async {
        final adapter = ScriptedAdapter((_, _) => reply);
        final result = await _client(adapter)
            .suggest('abc', sessionToken: _token);
        // Never retried: one request per call.
        expect(adapter.requests, hasLength(1));
        return result.errorOrNull!;
      }

      const forbiddenBody =
          '{"error": {"code": 403, "message": "Requests from this '
          'iOS client application <empty> are blocked.", '
          '"status": "PERMISSION_DENIED"}}';

      test('400 -> badRequest', () async {
        final f = await fail(
          const Reply(400, '{"error": {"status": "INVALID_ARGUMENT"}}'),
        );
        expect(f, isA<BadRequestFailure>());
        expect(f.statusCode, 400);
        expect(f.serverCode, 'INVALID_ARGUMENT');
      });

      test('403 (key restricted or API not enabled) -> forbidden', () async {
        final f = await fail(const Reply(403, forbiddenBody));
        expect(f, isA<ForbiddenFailure>());
        expect(f.serverCode, 'PERMISSION_DENIED');
        expect(f.debugMessage, contains('blocked'));
      });

      test('401 -> forbidden (not the Groups re-auth failure)', () async {
        final f = await fail(const Reply(401, '{"error": {"code": 401}}'));
        expect(f, isA<ForbiddenFailure>());
        expect(f.statusCode, 401);
      });

      test('429 quota -> server, not retried', () async {
        final f = await fail(
          const Reply(429, '{"error": {"status": "RESOURCE_EXHAUSTED"}}', {
            'retry-after': '1',
          }),
        );
        expect(f, isA<ServerFailure>());
        expect(f.statusCode, 429);
        expect(f.serverCode, 'RESOURCE_EXHAUSTED');
      });

      test('500 and 503 -> server', () async {
        expect(await fail(const Reply(500, '')), isA<ServerFailure>());
        final f = await fail(const Reply(503, 'Service Unavailable'));
        expect(f, isA<ServerFailure>());
        expect(f.statusCode, 503);
      });

      test('an error body that is not JSON still maps by status', () async {
        final f = await fail(const Reply(403, '<html>nope</html>'));
        expect(f, isA<ForbiddenFailure>());
        expect(f.serverCode, isNull);
      });

      test('no connection -> offline', () async {
        final f = await fail(const Reply.connectionError());
        expect(f, isA<OfflineFailure>());
      });

      test('failures never carry the key', () async {
        final f = await fail(const Reply(403, forbiddenBody));
        expect('$f ${f.debugMessage}', isNot(contains(_key)));
      });
    });

    test('timeouts -> timeout', () async {
      for (final type in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      ]) {
        final adapter = _ThrowingAdapter(type);
        final client = GooglePlacesAddressSearch(
          apiKey: _key,
          httpClientAdapter: adapter,
        );
        final result = await client.suggest('abc', sessionToken: _token);
        expect(result.errorOrNull, isA<TimeoutFailure>(), reason: '$type');
        expect(adapter.calls, 1);
      }
    });

    group('malformed responses -> invalidResponse', () {
      for (final entry in {
        'not JSON': '<html>hi</html>',
        'empty body': '',
        'a JSON array': '[1, 2]',
        'a JSON string': '"x"',
        'suggestions is not a list': '{"suggestions": 5}',
        'a suggestion is not an object': '{"suggestions": [1]}',
        'placePrediction is not an object':
            '{"suggestions": [{"placePrediction": "x"}]}',
        'text is not an object': '{"suggestions": [{"placePrediction": {"placeId": "a", "text": 3}}]}',
      }.entries) {
        test(entry.key, () async {
          final adapter = ScriptedAdapter((_, _) => Reply(200, entry.value));
          final result = await _client(adapter)
              .suggest('abc', sessionToken: _token);
          expect(result.errorOrNull, isA<InvalidResponseFailure>());
        });
      }

      test('the failure does not echo the response body', () async {
        final adapter = ScriptedAdapter(
          (_, _) => const Reply(200, 'secret address 1 Main St'),
        );
        final failure = (await _client(
          adapter,
        ).suggest('abc', sessionToken: _token)).errorOrNull!;
        expect('$failure ${failure.debugMessage}', isNot(contains('Main St')));
      });
    });

    test('a cancelled request is a quiet unknown failure', () async {
      final adapter = ScriptedAdapter((_, _) => const Reply(200, '{}'));
      final cancel = CancelToken()..cancel();
      final result = await _client(adapter)
          .suggest('abc', sessionToken: _token, cancelToken: cancel);
      expect(result.errorOrNull, isA<UnknownFailure>());
      expect(result.errorOrNull!.debugMessage, 'cancelled');
    });
  });

  group('details', () {
    test('GETs the place with the Essentials field mask and maps it', () async {
      final adapter = ScriptedAdapter((_, _) => const Reply(200, _detailsBody));
      final result = await _client(
        adapter,
        appHeaders: {'X-Android-Package': 'tech.fenna.navigatemyday'},
      ).details('ChIJ1', sessionToken: _token, languageCode: 'en');

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.path, '/v1/places/ChIJ1');
      expect(request.uri.host, 'places.googleapis.com');
      expect(request.uri.queryParameters, {
        'sessionToken': _token,
        'languageCode': 'en',
      });
      expect(request.header('X-Goog-Api-Key'), _key);
      expect(
        request.header('X-Goog-FieldMask'),
        'id,formattedAddress,location',
      );
      expect(request.header('X-Android-Package'), 'tech.fenna.navigatemyday');
      expect(request.uri.toString(), isNot(contains(_key)));

      final details = result.valueOrNull!;
      expect(details.placeId, 'ChIJ1');
      expect(
        details.formattedAddress,
        '742 Evergreen Terrace, Boston, MA 02108, USA',
      );
      expect(details.lat, 42.3601);
      expect(details.lng, -71.0589);
    });

    test('whole-number coordinates parse as doubles', () async {
      final adapter = ScriptedAdapter(
        (_, _) => const Reply(
          200,
          '{"id":"x","formattedAddress":"A","location":{"latitude":42,"longitude":-71}}',
        ),
      );
      final details = (await _client(
        adapter,
      ).details('x', sessionToken: _token)).valueOrNull!;
      expect(details.lat, 42.0);
      expect(details.lng, -71.0);
    });

    test('a missing id falls back to the requested place id', () async {
      final adapter = ScriptedAdapter(
        (_, _) => const Reply(
          200,
          '{"formattedAddress":"A","location":{"latitude":1,"longitude":2}}',
        ),
      );
      final details = (await _client(
        adapter,
      ).details('req', sessionToken: _token)).valueOrNull!;
      expect(details.placeId, 'req');
    });

    test('a blank place id is badRequest without a request', () async {
      final adapter = ScriptedAdapter((_, _) => const Reply(200, _detailsBody));
      final result = await _client(adapter).details(' ', sessionToken: _token);
      expect(result.errorOrNull, isA<BadRequestFailure>());
      expect(adapter.requests, isEmpty);
    });

    test('404 -> notFound, 403 -> forbidden, 429 -> server, offline', () async {
      Future<AppFailure> fail(Reply reply) async {
        final adapter = ScriptedAdapter((_, _) => reply);
        final result = await _client(adapter)
            .details('x', sessionToken: _token);
        expect(
          adapter.requests,
          hasLength(1),
          reason: 'Details is not retried',
        );
        return result.errorOrNull!;
      }

      expect(await fail(const Reply(404, '{}')), isA<NotFoundFailure>());
      expect(await fail(const Reply(403, '{}')), isA<ForbiddenFailure>());
      expect(
        await fail(const Reply(429, '{}', {'retry-after': '2'})),
        isA<ServerFailure>(),
      );
      expect(await fail(const Reply(502, '')), isA<ServerFailure>());
      expect(await fail(const Reply.connectionError()), isA<OfflineFailure>());
    });

    test('timeout -> timeout', () async {
      final client = GooglePlacesAddressSearch(
        apiKey: _key,
        httpClientAdapter: _ThrowingAdapter(DioExceptionType.receiveTimeout),
      );
      final result = await client.details('x', sessionToken: _token);
      expect(result.errorOrNull, isA<TimeoutFailure>());
    });

    group('malformed responses -> invalidResponse', () {
      for (final entry in {
        'not JSON': 'nope',
        'a JSON array': '[]',
        'no address': '{"id":"x","location":{"latitude":1,"longitude":2}}',
        'blank address':
            '{"formattedAddress":"  ","location":{"latitude":1,"longitude":2}}',
        'no location': '{"formattedAddress":"A"}',
        'location without longitude':
            '{"formattedAddress":"A","location":{"latitude":1}}',
        'latitude out of range':
            '{"formattedAddress":"A","location":{"latitude":91,"longitude":2}}',
        'longitude out of range': '{"formattedAddress":"A","location":{"latitude":1,"longitude":181}}',
        'location is a string': '{"formattedAddress":"A","location":"here"}',
        'latitude is a string': '{"formattedAddress":"A","location":{"latitude":"1","longitude":2}}',
      }.entries) {
        test(entry.key, () async {
          final adapter = ScriptedAdapter((_, _) => Reply(200, entry.value));
          final result = await _client(adapter)
              .details('x', sessionToken: _token);
          expect(result.errorOrNull, isA<InvalidResponseFailure>());
        });
      }
    });

    test('a cancelled request is a quiet unknown failure', () async {
      final adapter = ScriptedAdapter((_, _) => const Reply(200, _detailsBody));
      final cancel = CancelToken()..cancel();
      final result = await _client(adapter)
          .details('x', sessionToken: _token, cancelToken: cancel);
      expect(result.errorOrNull!.debugMessage, 'cancelled');
    });
  });

  test('newSessionToken is a UUID v4 and changes each time', () {
    final client = GooglePlacesAddressSearch(apiKey: _key);
    final a = client.newSessionToken();
    final b = client.newSessionToken();
    expect(
      a,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
    expect(a, isNot(b));
  });

  group('NoAddressSearch (no key configured)', () {
    test(
      'suggest is Ok(empty), details is a failure, nothing throws',
      () async {
        const search = NoAddressSearch();
        final token = search.newSessionToken();
        expect(token, isNotEmpty);
        final suggestions = await search.suggest(
          '742 ever',
          sessionToken: token,
        );
        expect(suggestions.isOk, isTrue);
        expect(suggestions.valueOrNull, isEmpty);
        expect(
          (await search.details('x', sessionToken: token)).errorOrNull,
          isA<UnknownFailure>(),
        );
      },
    );
  });

  group('googleAppRestrictionHeaders', () {
    const sha1 = '00112233445566778899AABBCCDDEEFF00112233';
    const colonSha1 =
        '00:11:22:33:44:55:66:77:88:99:aa:bb:cc:dd:ee:ff:00:11:22:33';

    test('iOS sends the bundle id only', () {
      expect(googleAppRestrictionHeaders(isIos: true, isAndroid: false), {
        'X-Ios-Bundle-Identifier': 'tech.fenna.navigatemyday',
      });
      // A cert is irrelevant on iOS.
      expect(
        googleAppRestrictionHeaders(
          isIos: true,
          isAndroid: false,
          androidCertSha1: sha1,
        ).keys,
        ['X-Ios-Bundle-Identifier'],
      );
    });

    test('Android sends the package, and the cert when it is a SHA-1', () {
      expect(googleAppRestrictionHeaders(isIos: false, isAndroid: true), {
        'X-Android-Package': 'tech.fenna.navigatemyday',
      });
      for (final cert in [sha1, colonSha1, sha1.toLowerCase(), ' $sha1 ']) {
        expect(
          googleAppRestrictionHeaders(
            isIos: false,
            isAndroid: true,
            androidCertSha1: cert,
          ),
          {
            'X-Android-Package': 'tech.fenna.navigatemyday',
            'X-Android-Cert': sha1,
          },
          reason: cert,
        );
      }
    });

    test('a value that is not a SHA-1 is never sent (for example SHA-256)', () {
      for (final bad in ['', 'abc', '${sha1}00', 'A' * 64, 'Z' * 40]) {
        final headers = googleAppRestrictionHeaders(
          isIos: false,
          isAndroid: true,
          androidCertSha1: bad,
        );
        expect(headers.keys, ['X-Android-Package'], reason: bad);
      }
    });

    test('other platforms send nothing', () {
      expect(
        googleAppRestrictionHeaders(isIos: false, isAndroid: false),
        isEmpty,
      );
    });

    test('normalizeAndroidCert', () {
      expect(normalizeAndroidCert(colonSha1), sha1);
      expect(normalizeAndroidCert(null), isNull);
      expect(normalizeAndroidCert('1234'), isNull);
    });
  });

  group('loadGoogleAppRestrictionHeaders (injectable cert lookup)', () {
    const sha1 = 'AABBCCDDEEFF00112233445566778899AABBCCDD';

    test('Android: package plus the looked-up cert', () async {
      final headers = await loadGoogleAppRestrictionHeaders(
        PlacesPlatform.android,
        androidCert: () async => sha1,
      );
      expect(headers, {
        'X-Android-Package': 'tech.fenna.navigatemyday',
        'X-Android-Cert': sha1,
      });
    });

    test('Android: no lookup, a null result or a throwing lookup send the package only', () async {
      const package = {'X-Android-Package': 'tech.fenna.navigatemyday'};
      expect(
        await loadGoogleAppRestrictionHeaders(PlacesPlatform.android),
        package,
      );
      expect(
        await loadGoogleAppRestrictionHeaders(
          PlacesPlatform.android,
          androidCert: () async => null,
        ),
        package,
      );
      expect(
        await loadGoogleAppRestrictionHeaders(
          PlacesPlatform.android,
          androidCert: () async => throw StateError('no plugin'),
        ),
        package,
      );
    });

    test('iOS never calls the lookup', () async {
      var called = false;
      final headers = await loadGoogleAppRestrictionHeaders(
        PlacesPlatform.ios,
        androidCert: () async {
          called = true;
          return sha1;
        },
      );
      expect(called, isFalse);
      expect(headers.keys, ['X-Ios-Bundle-Identifier']);
      expect(
        await loadGoogleAppRestrictionHeaders(PlacesPlatform.other),
        isEmpty,
      );
    });

    test(
      'the client sends the loaded headers on both calls, loading once',
      () async {
        var loads = 0;
        final adapter = ScriptedAdapter(
          (request, _) => request.method == 'POST'
              ? const Reply(200, '{}')
              : const Reply(200, _detailsBody),
        );
        final client = GooglePlacesAddressSearch(
          apiKey: _key,
          httpClientAdapter: adapter,
          loadAppHeaders: () async {
            loads++;
            return {'X-Android-Package': 'p', 'X-Android-Cert': sha1};
          },
        );
        await client.suggest('abc', sessionToken: _token);
        await client.details('x', sessionToken: _token);
        expect(loads, 1);
        for (final request in adapter.requests) {
          expect(request.header('X-Android-Cert'), sha1);
          expect(request.header('X-Android-Package'), 'p');
          expect(request.header('X-Goog-Api-Key'), _key);
        }
      },
    );

    test('a throwing header loader does not fail the call', () async {
      final adapter = ScriptedAdapter((_, _) => const Reply(200, '{}'));
      final client = GooglePlacesAddressSearch(
        apiKey: _key,
        httpClientAdapter: adapter,
        loadAppHeaders: () async => throw StateError('boom'),
      );
      final result = await client.suggest('abc', sessionToken: _token);
      expect(result.isOk, isTrue);
      expect(adapter.requests.single.header('X-Android-Cert'), isNull);
    });

    test('a failed header load is not cached; the next call retries', () async {
      var loads = 0;
      final adapter = ScriptedAdapter((_, _) => const Reply(200, '{}'));
      final client = GooglePlacesAddressSearch(
        apiKey: _key,
        httpClientAdapter: adapter,
        loadAppHeaders: () async {
          loads++;
          if (loads == 1) throw StateError('boom');
          return {'X-Android-Package': 'p'};
        },
      );
      await client.suggest('abc', sessionToken: _token);
      await client.suggest('abc', sessionToken: _token);
      expect(loads, 2);
      expect(adapter.requests.first.header('X-Android-Package'), isNull);
      expect(adapter.requests.last.header('X-Android-Package'), 'p');
    });
  });
}
