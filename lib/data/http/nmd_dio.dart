import 'dart:io' show HttpDate;
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:navigatemyday/data/http/error_body.dart';
import 'package:navigatemyday/data/http/uuid_v4.dart';

/// `RequestOptions.extra` key: the group a request belongs to. Requests that
/// carry it get that group's `Authorization: Bearer <token>` and, on 401, one
/// restore-and-retry.
const String kGroupIdExtra = 'nmd.groupId';

/// `RequestOptions.extra` key (bool): never restore-and-retry on 401.
const String kNoRestoreExtra = 'nmd.noRestore';

/// `RequestOptions.extra` key (bool): do not add an `Idempotency-Key`.
const String kNoIdempotencyKeyExtra = 'nmd.noIdempotencyKey';

/// `RequestOptions.extra` key (bool): never retry transient failures.
const String kNoRetryExtra = 'nmd.noRetry';

const String _kUsedTokenExtra = 'nmd.usedToken';

const String kIdempotencyKeyHeader = 'Idempotency-Key';
const String kDeviceIdHeader = 'X-Device-Id';

/// A group call had no stored token to authorize it.
class MissingTokenException implements Exception {
  const MissingTokenException();

  @override
  String toString() => 'MissingTokenException';
}

/// When and how long to wait before retrying a transient failure.
class RetryPolicy {
  const RetryPolicy({
    this.maxRetries = 2,
    this.baseDelay = const Duration(milliseconds: 500),
    this.maxRetryAfter = const Duration(seconds: 30),
    this.retryIfResponse,
  });

  /// Retries after the first attempt.
  final int maxRetries;

  /// Delay before the first retry; doubles each retry, then gets jitter.
  final Duration baseDelay;

  /// A `Retry-After` longer than this is not waited for; the request fails.
  final Duration maxRetryAfter;

  /// Optional extra test for a response that is not 429 / 502 / 503 / 504 but
  /// still means "try again later" (Google's 403 `rateLimitExceeded`). Only
  /// asked for bad responses, and the method and `kNoRetryExtra` rules above
  /// still apply.
  final bool Function(DioException error)? retryIfResponse;

  /// This policy, also retrying the responses [test] accepts (in addition to
  /// any [retryIfResponse] already set).
  RetryPolicy withRetryIfResponse(bool Function(DioException error) test) {
    final existing = retryIfResponse;
    return RetryPolicy(
      maxRetries: maxRetries,
      baseDelay: baseDelay,
      maxRetryAfter: maxRetryAfter,
      retryIfResponse: existing == null
          ? test
          : (error) => existing(error) || test(error),
    );
  }

  static const _idempotentMethods = {'GET', 'HEAD', 'PUT', 'DELETE'};

  /// Whether [error] may be retried: an idempotent method, and a connection
  /// error or 429 / 502 / 503 / 504. Never a 4xx auth error, and never a
  /// POST or PATCH (they are not idempotent).
  bool isRetryable(DioException error) {
    final options = error.requestOptions;
    if (options.extra[kNoRetryExtra] == true) return false;
    if (!_idempotentMethods.contains(options.method.toUpperCase())) {
      return false;
    }
    switch (error.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
        return true;
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        if (status == 429 || status == 502 || status == 503 || status == 504) {
          return true;
        }
        return retryIfResponse?.call(error) ?? false;
      default:
        return false;
    }
  }

  /// The wait before retry number [retryIndex] (0-based), or null when the
  /// server asked for a wait longer than [maxRetryAfter].
  ///
  /// Honors `Retry-After` (seconds or an HTTP date); otherwise exponential
  /// backoff with jitter (50-100% of `baseDelay * 2^retryIndex`).
  Duration? delayFor(int retryIndex, DioException error, Random random) {
    final retryAfter = _retryAfter(error.response);
    if (retryAfter != null) {
      return retryAfter > maxRetryAfter ? null : retryAfter;
    }
    final exponential = baseDelay.inMilliseconds * (1 << retryIndex);
    final jittered = (exponential * (0.5 + random.nextDouble() / 2)).round();
    return Duration(milliseconds: jittered);
  }

  static Duration? _retryAfter(Response<dynamic>? response) {
    final raw = response?.headers.value('retry-after');
    if (raw == null) return null;
    final seconds = int.tryParse(raw.trim());
    if (seconds != null) return Duration(seconds: max(0, seconds));
    try {
      final at = HttpDate.parse(raw);
      final wait = at.difference(DateTime.now());
      return wait.isNegative ? Duration.zero : wait;
    } on Exception {
      return null;
    }
  }
}

/// Builds the dio client for the NMD backend.
///
/// Interceptors, in order:
/// 1. headers: `Content-Type`, `X-Device-Id` from [deviceId];
/// 2. auth: `Authorization: Bearer <token>` from [tokenFor] for requests with
///    [kGroupIdExtra];
/// 3. idempotency: a UUID `Idempotency-Key` on POST/PATCH/PUT/DELETE, kept on
///    every retry;
/// 4. recovery: on 401, one [restore] (callers share one in-flight restore) and
///    one retry if that gave the group a new token; transient failures retried per [policy].
///
/// Responses are plain text (JSON is parsed by the repository), so a body
/// that is not JSON is a repository decision, not a dio crash.
Dio createNmdDio({
  required String baseUrl,
  required Future<String> Function() deviceId,
  required Future<String?> Function(String groupId) tokenFor,
  required Future<void> Function() restore,
  HttpClientAdapter? httpClientAdapter,
  Duration connectTimeout = const Duration(seconds: 10),
  Duration receiveTimeout = const Duration(seconds: 20),
  RetryPolicy policy = const RetryPolicy(),
  Random? random,
  Future<void> Function(Duration delay)? sleep,
  String Function()? newIdempotencyKey,
}) {
  BaseOptions options() => BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: connectTimeout,
    receiveTimeout: receiveTimeout,
    responseType: ResponseType.plain,
  );

  List<Interceptor> baseInterceptors() => [
    _HeadersInterceptor(deviceId),
    _AuthInterceptor(tokenFor),
    _IdempotencyInterceptor(newIdempotencyKey ?? uuidV4),
  ];

  // The retry client runs the same request pipeline (so the Authorization
  // header is rebuilt from the refreshed token) but has no recovery of its
  // own, so a request is restored at most once and retried at most
  // `maxRetries` times.
  final retryClient = Dio(options())..interceptors.addAll(baseInterceptors());
  final client = Dio(options())..interceptors.addAll(baseInterceptors());
  if (httpClientAdapter != null) {
    client.httpClientAdapter = httpClientAdapter;
    retryClient.httpClientAdapter = httpClientAdapter;
  } else {
    retryClient.httpClientAdapter = client.httpClientAdapter;
  }
  client.interceptors.add(
    _RecoveryInterceptor(
      retryClient: retryClient,
      tokenFor: tokenFor,
      restore: restore,
      newIdempotencyKey: newIdempotencyKey ?? uuidV4,
      policy: policy,
      random: random ?? Random(),
      sleep: sleep ?? (delay) => Future<void>.delayed(delay),
    ),
  );
  return client;
}

class _HeadersInterceptor extends Interceptor {
  _HeadersInterceptor(this._deviceId);

  final Future<String> Function() _deviceId;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final String id;
    try {
      id = await _deviceId();
    } on Object catch (e) {
      handler.reject(_wrap(options, e));
      return;
    }
    options.headers['Content-Type'] = Headers.jsonContentType;
    options.headers[kDeviceIdHeader] = id;
    handler.next(options);
  }
}

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(this._tokenFor);

  final Future<String?> Function(String groupId) _tokenFor;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final groupId = options.extra[kGroupIdExtra];
    if (groupId is! String) {
      handler.next(options);
      return;
    }
    final String? token;
    try {
      token = await _tokenFor(groupId);
    } on Object catch (e) {
      handler.reject(_wrap(options, e));
      return;
    }
    if (token == null || token.isEmpty) {
      handler.reject(_wrap(options, const MissingTokenException()));
      return;
    }
    options.headers['Authorization'] = 'Bearer $token';
    options.extra[_kUsedTokenExtra] = token;
    handler.next(options);
  }
}

class _IdempotencyInterceptor extends Interceptor {
  _IdempotencyInterceptor(this._newKey);

  final String Function() _newKey;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final isRead =
        options.method.toUpperCase() == 'GET' ||
        options.method.toUpperCase() == 'HEAD';
    if (!isRead &&
        options.extra[kNoIdempotencyKeyExtra] != true &&
        !options.headers.containsKey(kIdempotencyKeyHeader)) {
      // Set once on the original request; retries resend the same options,
      // so the key is reused.
      options.headers[kIdempotencyKeyHeader] = _newKey();
    }
    handler.next(options);
  }
}

class _RecoveryInterceptor extends Interceptor {
  _RecoveryInterceptor({
    required this.retryClient,
    required this.tokenFor,
    required this.restore,
    required this.newIdempotencyKey,
    required this.policy,
    required this.random,
    required this.sleep,
  });

  final Dio retryClient;
  final Future<String?> Function(String groupId) tokenFor;
  final Future<void> Function() restore;
  final String Function() newIdempotencyKey;
  final RetryPolicy policy;
  final Random random;
  final Future<void> Function(Duration delay) sleep;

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
      handler.next(_wrap(err.requestOptions, e));
    }
  }

  Future<Response<dynamic>> _recover(DioException first) async {
    final options = first.requestOptions;
    final groupId = options.extra[kGroupIdExtra];
    var error = first;
    var restored = false;
    var retries = 0;
    while (true) {
      final info = errorInfoOf(error);
      if (!restored &&
          groupId is String &&
          options.extra[kNoRestoreExtra] != true &&
          info != null &&
          info.isUnauthorized) {
        restored = true;
        // A concurrent 401 may already have refreshed this group's token: then
        // just retry with it instead of restoring again.
        final used = options.extra[_kUsedTokenExtra];
        final current = await tokenFor(groupId);
        if (current == null || current == used) {
          await restore();
          final refreshed = await tokenFor(groupId);
          if (refreshed == null || refreshed == used) {
            // The group is not in the restore answer (its token is unchanged):
            // retrying would send the same rejected token.
            throw error;
          }
        }
        // The 401 request was not executed, and the server may have stored
        // that 401 under the key (it replays stored non-5xx answers), so the
        // post-restore retry uses a fresh key.
        if (options.headers.containsKey(kIdempotencyKeyHeader)) {
          options.headers[kIdempotencyKeyHeader] = newIdempotencyKey();
        }
      } else if (retries < policy.maxRetries && policy.isRetryable(error)) {
        final delay = policy.delayFor(retries, error, random);
        if (delay == null) throw error;
        retries++;
        await sleep(delay);
      } else {
        throw error;
      }
      try {
        return await retryClient.fetch<dynamic>(options);
      } on DioException catch (e) {
        error = e;
      }
    }
  }
}

DioException _wrap(RequestOptions options, Object error) =>
    DioException(requestOptions: options, error: error);
