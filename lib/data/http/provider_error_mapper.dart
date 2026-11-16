import 'dart:async' show TimeoutException;
import 'dart:convert';
import 'dart:io' show HandshakeException, SocketException, TlsException;

import 'package:dio/dio.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';

/// A sign-in plugin (or MSAL) call failed while the provider Dio asked for a
/// token. The provider that supplied the token callback has already decided
/// what the failure means, so [mapProviderError] returns [failure] as is.
///
/// This is how a refresh that failed only because the device is offline
/// reaches the UI as `offline`, not as `needsReauth`.
class ProviderAuthException implements Exception {
  const ProviderAuthException(this.failure);

  final AppFailure failure;

  @override
  String toString() => 'ProviderAuthException($failure)';
}

/// Google error reasons that mean "slow down", sent with HTTP 403.
const Set<String> kGoogleRateLimitReasons = {
  'rateLimitExceeded',
  'userRateLimitExceeded',
};

/// Google's 403 reason for a token that lacks a scope the call needs. The
/// mapped `forbidden` failure carries it as `serverCode` (never retried; the
/// user must consent again).
const String kGoogleInsufficientPermissions = 'insufficientPermissions';

/// The machine-readable reasons in a Google or Graph error body: Google
/// `error.errors[].reason` and `error.details[].reason`, `error.status`;
/// Graph `error.code`. Empty when the body is not a JSON error.
///
/// Message text is never returned: it can name events or people.
Set<String> providerErrorReasons(Object? data) {
  final decoded = _decode(data);
  if (decoded is! Map) return const {};
  final error = decoded['error'];
  final reasons = <String>{};
  void add(Object? value) {
    if (value is String && value.isNotEmpty) reasons.add(value);
  }

  if (error is String) {
    add(error); // OAuth style: {"error": "invalid_grant"}
  } else if (error is Map) {
    add(error['code']);
    add(error['status']);
    for (final key in const ['errors', 'details']) {
      final list = error[key];
      if (list is List) {
        for (final item in list) {
          if (item is Map) add(item['reason']);
        }
      }
    }
  }
  return reasons;
}

/// Whether [error] is Google's quota signal: HTTP 403 with a reason in
/// [kGoogleRateLimitReasons]. Retryable like a 429.
bool isGoogleRateLimit(DioException error) {
  final response = error.response;
  if (response == null || response.statusCode != 403) return false;
  return providerErrorReasons(response.data)
      .any(kGoogleRateLimitReasons.contains);
}

Object? _decode(Object? data) {
  if (data is String && data.isNotEmpty) {
    try {
      return jsonDecode(data);
    } on FormatException {
      return null;
    }
  }
  return data;
}

/// Maps anything a Google, Graph or EventKit call can throw to an
/// [AppFailure], so no `DioException`, `SocketException`, `FormatException`
/// or provider exception reaches the UI.
///
/// - connection errors and `SocketException`: `offline`; timeouts: `timeout`;
/// - 401: `needsReauth` (the Dio already refreshed and replayed once);
/// - 403: `forbidden`, or `server(403)` for a Google quota reason that outlived
///   the retries; 404 `notFound`; 409 and 412 `conflict`; 410 `gone`;
///   400 `badRequest`; 429, 5xx and the rest `server`;
/// - a body that is not the expected JSON: `invalidResponse`.
///
/// [AppFailure.debugMessage] holds status, reasons and the provider's
/// `request-id` / `client-request-id` for support cases: never tokens, bodies
/// or message text.
AppFailure mapProviderError(Object error) {
  switch (error) {
    case AppFailure():
      return error;
    case ProviderAuthException():
      return error.failure;
    case FormatException():
      // `message` only: toString() appends a snippet of the body.
      return AppFailure.invalidResponse(debugMessage: error.message);
    case TypeError():
      return const AppFailure.invalidResponse(debugMessage: 'TypeError');
    case DioException():
      return _mapDio(error);
    case SocketException():
      return AppFailure.offline(debugMessage: error.message);
    case TimeoutException():
      return const AppFailure.timeout(debugMessage: 'TimeoutException');
    case HandshakeException() || TlsException():
      return AppFailure.unknown(debugMessage: error.runtimeType.toString());
    default:
      return AppFailure.unknown(debugMessage: error.runtimeType.toString());
  }
}

AppFailure _mapDio(DioException e) {
  final inner = e.error;
  // Raised by our interceptors or by the token callbacks.
  if (inner is ProviderAuthException ||
      inner is AppFailure ||
      inner is FormatException ||
      inner is TypeError ||
      inner is DioException) {
    return mapProviderError(inner!);
  }
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return AppFailure.timeout(debugMessage: e.type.name);
    case DioExceptionType.connectionError:
      return AppFailure.offline(debugMessage: e.type.name);
    case DioExceptionType.badResponse:
      return _mapStatus(e);
    case DioExceptionType.badCertificate:
    case DioExceptionType.cancel:
      return AppFailure.unknown(debugMessage: e.type.name);
    case DioExceptionType.unknown:
      if (inner is SocketException) {
        return AppFailure.offline(debugMessage: inner.message);
      }
      if (inner != null) return mapProviderError(inner);
      return AppFailure.unknown(debugMessage: e.type.name);
  }
}

AppFailure _mapStatus(DioException e) {
  final response = e.response;
  final status = response?.statusCode;
  final reasons = providerErrorReasons(response?.data);
  // Google puts `error.status` (`PERMISSION_DENIED`) ahead of the reasons, so
  // the useful reason for a missing scope would never be first.
  final code = reasons.contains(kGoogleInsufficientPermissions)
      ? kGoogleInsufficientPermissions
      : (reasons.isEmpty ? null : reasons.first);
  final debug = _debugMessage(response, reasons);
  switch (status) {
    case 401:
      return AppFailure.needsReauth(
        statusCode: status,
        serverCode: code,
        debugMessage: debug,
      );
    case 403:
      if (reasons.any(kGoogleRateLimitReasons.contains)) {
        return AppFailure.server(
          statusCode: status,
          serverCode: reasons.firstWhere(kGoogleRateLimitReasons.contains),
          debugMessage: debug,
        );
      }
      return AppFailure.forbidden(
        statusCode: status,
        serverCode: code,
        debugMessage: debug,
      );
    case 404:
      return AppFailure.notFound(
        statusCode: status,
        serverCode: code,
        debugMessage: debug,
      );
    case 409 || 412:
      return AppFailure.conflict(
        statusCode: status,
        serverCode: code,
        debugMessage: debug,
      );
    case 410:
      return AppFailure.gone(
        statusCode: status,
        serverCode: code,
        debugMessage: debug,
      );
    case 400:
      return AppFailure.badRequest(
        statusCode: status,
        serverCode: code,
        debugMessage: debug,
      );
    default:
      return AppFailure.server(
        statusCode: status,
        serverCode: code,
        debugMessage: debug,
      );
  }
}

String _debugMessage(Response<dynamic>? response, Set<String> reasons) {
  final parts = <String>['HTTP ${response?.statusCode}'];
  if (reasons.isNotEmpty) parts.add('reasons=${reasons.join(',')}');
  for (final header in const ['request-id', 'client-request-id']) {
    final value = response?.headers.value(header);
    if (value != null && value.isNotEmpty) parts.add('$header=$value');
  }
  return parts.join(' ');
}
