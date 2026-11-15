import 'dart:io' show HandshakeException, SocketException, TlsException;

import 'package:dio/dio.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/http/error_body.dart';
import 'package:navigatemyday/data/http/nmd_dio.dart';
import 'package:navigatemyday/data/storage/secure_store.dart';

/// Maps anything a Groups call can throw to an [AppFailure], so no
/// `DioException`, `SocketException`, `FormatException` or storage error
/// reaches the UI. Messages are kept in [AppFailure.debugMessage] only.
AppFailure mapGroupsError(Object error) {
  switch (error) {
    case AppFailure():
      return error;
    case SecureStoreException():
      // Operation name only: the wrapped cause is never copied.
      return AppFailure.storage(debugMessage: error.operation);
    case MissingTokenException():
      return const AppFailure.unauthorized(debugMessage: 'no stored token');
    case FormatException():
      // `message` only: toString() appends a snippet of the body (may hold a
      // token).
      return AppFailure.invalidResponse(debugMessage: error.message);
    case TypeError():
      return AppFailure.invalidResponse(debugMessage: 'TypeError');
    case DioException():
      return _mapDio(error);
    case SocketException():
      return AppFailure.offline(debugMessage: error.message);
    case HandshakeException() || TlsException():
      return AppFailure.unknown(debugMessage: error.runtimeType.toString());
    default:
      return AppFailure.unknown(debugMessage: error.runtimeType.toString());
  }
}

AppFailure _mapDio(DioException e) {
  final inner = e.error;
  // Errors raised by our own interceptors or by the restore callback.
  if (inner is SecureStoreException ||
      inner is MissingTokenException ||
      inner is FormatException ||
      inner is TypeError ||
      inner is DioException ||
      inner is AppFailure) {
    return mapGroupsError(inner!);
  }
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.transformTimeout:
    case DioExceptionType.receiveTimeout:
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
      if (inner != null) return mapGroupsError(inner);
      return AppFailure.unknown(debugMessage: e.type.name);
  }
}

AppFailure _mapStatus(DioException e) {
  final info = errorInfoOf(e);
  final status = info?.statusCode ?? e.response?.statusCode;
  final code = info?.code;
  final message = info?.message;
  // The server code wins for the two codes the client acts on.
  if (info != null && info.isUnauthorized) {
    return AppFailure.unauthorized(
      statusCode: status,
      serverCode: code,
      debugMessage: message,
    );
  }
  if (info != null && info.isGone) {
    return AppFailure.gone(
      statusCode: status,
      serverCode: code,
      debugMessage: message,
    );
  }
  return switch (status) {
    400 => AppFailure.badRequest(
      statusCode: status,
      serverCode: code,
      debugMessage: message,
    ),
    403 => AppFailure.forbidden(
      statusCode: status,
      serverCode: code,
      debugMessage: message,
    ),
    404 => AppFailure.notFound(
      statusCode: status,
      serverCode: code,
      debugMessage: message,
    ),
    409 => AppFailure.conflict(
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
