import 'dart:convert';
import 'dart:io' show SocketException;

import 'package:dio/dio.dart';

import 'package:navigatemyday/data/groups/app_failure.dart';

/// Maps anything a Google Places call can throw to an [AppFailure], so no
/// `DioException` or `FormatException` reaches the UI.
///
/// Google's own error text goes to `debugMessage` only (log-only). The API key
/// is sent in a header and never appears in a URL, so it is not in any message
/// built here.
///
/// Status mapping (spec section 5): 400 -> badRequest; 401 and 403 (key
/// restricted, wrong, or Places API (New) not enabled) -> forbidden; 404 ->
/// notFound; 429 (quota) and everything else -> server; timeouts -> timeout;
/// offline -> offline; a cancelled request -> unknown.
AppFailure mapGooglePlacesError(Object error) {
  switch (error) {
    case AppFailure():
      return error;
    case FormatException():
      // `message` only: toString() appends a snippet of the body.
      return AppFailure.invalidResponse(debugMessage: error.message);
    case TypeError():
      return const AppFailure.invalidResponse(debugMessage: 'TypeError');
    case DioException():
      return _mapDio(error);
    case SocketException():
      return AppFailure.offline(debugMessage: error.message);
    default:
      return AppFailure.unknown(debugMessage: error.runtimeType.toString());
  }
}

AppFailure _mapDio(DioException e) {
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return AppFailure.timeout(debugMessage: e.type.name);
    case DioExceptionType.connectionError:
      return AppFailure.offline(debugMessage: e.type.name);
    case DioExceptionType.cancel:
      return const AppFailure.unknown(debugMessage: 'cancelled');
    case DioExceptionType.badCertificate:
      return AppFailure.unknown(debugMessage: e.type.name);
    case DioExceptionType.badResponse:
      return _mapStatus(e.response);
    case DioExceptionType.unknown:
      final inner = e.error;
      if (inner is SocketException) {
        return AppFailure.offline(debugMessage: inner.message);
      }
      if (inner != null && inner is! DioException) {
        return mapGooglePlacesError(inner);
      }
      return AppFailure.unknown(debugMessage: e.type.name);
  }
}

AppFailure _mapStatus(Response<dynamic>? response) {
  final status = response?.statusCode;
  final info = _googleErrorOf(response?.data);
  final code = info?.status;
  final message = info?.message;
  return switch (status) {
    400 => AppFailure.badRequest(
      statusCode: status,
      serverCode: code,
      debugMessage: message,
    ),
    401 || 403 => AppFailure.forbidden(
      statusCode: status,
      serverCode: code,
      debugMessage: message,
    ),
    404 => AppFailure.notFound(
      statusCode: status,
      serverCode: code,
      debugMessage: message,
    ),
    _ => AppFailure.server(
      statusCode: status,
      serverCode: code,
      debugMessage: message,
    ),
  };
}

/// `{"error": {"code": 403, "message": "...", "status": "PERMISSION_DENIED"}}`.
({String? status, String? message})? _googleErrorOf(Object? body) {
  try {
    final decoded = body is String ? jsonDecode(body) : body;
    if (decoded is! Map) return null;
    final error = decoded['error'];
    if (error is! Map) return null;
    final status = error['status'];
    final message = error['message'];
    return (
      status: status is String ? status : null,
      message: message is String ? _clip(message) : null,
    );
  } on FormatException {
    return null;
  }
}

String _clip(String text) => text.length <= 200 ? text : text.substring(0, 200);
