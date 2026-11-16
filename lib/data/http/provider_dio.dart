import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/http/nmd_dio.dart' show RetryPolicy;
import 'package:navigatemyday/data/http/provider_error_mapper.dart';
import 'package:navigatemyday/data/http/single_flight.dart';

const String _kUsedTokenExtra = 'provider.usedToken';

/// Builds a dio client for a third-party API host (Google Calendar, Microsoft
/// Graph). Never use `createNmdDio` for those hosts: it adds the install's
/// device id and NMD-specific headers.
///
/// Sends only `Authorization: Bearer <token>` and `Accept: application/json`
/// (a request may add its own, e.g. Graph's `Prefer`). Timeouts are 20 s.
/// Responses are plain text: decode them with [decodeProviderJson], so a body
/// that is not JSON is a repository decision, not a dio crash.
///
/// - [accessToken] returns the current access token (the plugin refreshes it
///   when it is about to expire), or null when nobody is signed in.
/// - [refreshAccessToken] forces a new token after the provider answered 401.
///   Null means the session cannot be refreshed. Both callbacks must throw
///   `ProviderAuthException(failure)` for plugin errors, and must use
///   `AppFailure.offline()` (not `needsReauth`) when the device is offline.
///
/// Recovery, in order of need:
/// 1. 401: one [refreshAccessToken] (concurrent 401s share one in-flight
///    refresh; a token that already changed is just replayed) and one replay.
///    A second 401, or no new token, fails: map it with [mapProviderError]
///    (`needsReauth`).
/// 2. Transient failures are retried per [policy] with exponential backoff and
///    jitter, honoring `Retry-After`: GET/HEAD/PUT/DELETE only, on connection
///    errors, 429, 502, 503, 504 and Google's 403 `rateLimitExceeded` /
///    `userRateLimitExceeded`. Never POST or PATCH, and never a 4xx auth
///    error.
///
/// [httpClientAdapter], [random] and [sleep] are for tests.
Dio createProviderDio({
  required String baseUrl,
  required Future<String?> Function() accessToken,
  required Future<String?> Function() refreshAccessToken,
  RetryPolicy policy = const RetryPolicy(),
  Future<void> Function(Duration)? sleep,
  HttpClientAdapter? httpClientAdapter,
  Random? random,
}) {
  BaseOptions options() => BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 20),
    sendTimeout: const Duration(seconds: 20),
    receiveTimeout: const Duration(seconds: 20),
    responseType: ResponseType.plain,
    headers: {'Accept': Headers.jsonContentType},
  );

  // The replay client has no interceptors: the recovery loop sets the
  // Authorization header itself, so a request is refreshed at most once and
  // retried at most `maxRetries` times.
  final replay = Dio(options());
  final client = Dio(options());
  if (httpClientAdapter != null) {
    client.httpClientAdapter = httpClientAdapter;
    replay.httpClientAdapter = httpClientAdapter;
  } else {
    replay.httpClientAdapter = client.httpClientAdapter;
  }
  client.interceptors
    ..add(_BearerInterceptor(accessToken))
    ..add(
      _RecoveryInterceptor(
        replay: replay,
        accessToken: accessToken,
        refreshAccessToken: refreshAccessToken,
        policy: policy.withRetryIfResponse(isGoogleRateLimit),
        random: random ?? Random(),
        sleep: sleep ?? (delay) => Future<void>.delayed(delay),
      ),
    );
  return client;
}

/// Decodes the body of a provider response (plain text) into a JSON object.
///
/// An empty body (204, a DELETE) is an empty map. Anything that is not a JSON
/// object throws a [FormatException], which [mapProviderError] turns into
/// `invalidResponse`.
Map<String, dynamic> decodeProviderJson(Object? data) {
  if (data == null) return <String, dynamic>{};
  if (data is Map) return data.cast<String, dynamic>();
  if (data is! String) {
    throw const FormatException('Provider body is not text.');
  }
  if (data.trim().isEmpty) return <String, dynamic>{};
  final Object? decoded;
  try {
    decoded = jsonDecode(data);
  } on FormatException {
    throw const FormatException('Provider body is not JSON.');
  }
  if (decoded is! Map) {
    throw const FormatException('Provider body is not a JSON object.');
  }
  return decoded.cast<String, dynamic>();
}

class _BearerInterceptor extends Interceptor {
  _BearerInterceptor(this._accessToken);

  final Future<String?> Function() _accessToken;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final String? token;
    try {
      token = await _accessToken();
    } on Object catch (e) {
      handler.reject(DioException(requestOptions: options, error: e));
      return;
    }
    if (token == null || token.isEmpty) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: const ProviderAuthException(
            AppFailure.signedOut(debugMessage: 'no access token'),
          ),
        ),
      );
      return;
    }
    options.headers['Authorization'] = 'Bearer $token';
    options.extra[_kUsedTokenExtra] = token;
    handler.next(options);
  }
}

class _RecoveryInterceptor extends Interceptor {
  _RecoveryInterceptor({
    required this.replay,
    required this.accessToken,
    required this.refreshAccessToken,
    required this.policy,
    required this.random,
    required this.sleep,
  });

  final Dio replay;
  final Future<String?> Function() accessToken;
  final Future<String?> Function() refreshAccessToken;
  final RetryPolicy policy;
  final Random random;
  final Future<void> Function(Duration) sleep;
  final SingleFlight<String?> _refresh = SingleFlight<String?>();

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    try {
      handler.resolve(await _recover(err));
    } on DioException catch (e) {
      handler.next(e);
    } on Object catch (e) {
      handler.next(DioException(requestOptions: err.requestOptions, error: e));
    }
  }

  Future<Response<dynamic>> _recover(DioException first) async {
    final options = first.requestOptions;
    var error = first;
    var refreshed = false;
    var retries = 0;
    while (true) {
      if (!refreshed && error.response?.statusCode == 401) {
        refreshed = true;
        final token = await _newToken(options.extra[_kUsedTokenExtra]);
        // No new token: replaying would resend the rejected one.
        if (token == null) throw error;
        options.headers['Authorization'] = 'Bearer $token';
        options.extra[_kUsedTokenExtra] = token;
      } else if (retries < policy.maxRetries && policy.isRetryable(error)) {
        final delay = policy.delayFor(retries, error, random);
        if (delay == null) throw error;
        retries++;
        await sleep(delay);
      } else {
        throw error;
      }
      try {
        return await replay.fetch<dynamic>(options);
      } on DioException catch (e) {
        error = e;
      }
    }
  }

  /// A token different from [used]: the current one if a concurrent request
  /// already refreshed, else one shared refresh. Null when there is none.
  Future<String?> _newToken(Object? used) async {
    final current = await accessToken();
    if (current != null && current.isNotEmpty && current != used) {
      return current;
    }
    final fresh = await _refresh.run(refreshAccessToken);
    if (fresh == null || fresh.isEmpty || fresh == used) return null;
    return fresh;
  }
}
