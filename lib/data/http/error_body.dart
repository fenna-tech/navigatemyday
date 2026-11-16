import 'dart:convert';

import 'package:dio/dio.dart';

/// What the NMD backend said about a failed request (`docs/integrations/
/// nmd-backend.md` section 2, row 18 "Error shape"). For logs and
/// classification only; the message is never shown to users.
class NmdErrorInfo {
  const NmdErrorInfo({
    required this.statusCode,
    required this.code,
    required this.message,
  });

  final int statusCode;

  /// The server's `code`, else a code derived from the status.
  final String code;

  final String message;

  /// Parses the error body of [response] (plain text JSON or decoded JSON).
  factory NmdErrorInfo.fromResponse(Response<dynamic> response) {
    final status = response.statusCode ?? 0;
    var data = response.data;
    if (data is String && data.isNotEmpty) {
      try {
        data = jsonDecode(data);
      } on FormatException {
        // Not JSON: fall through to the generic message.
      }
    }
    if (data is Map) {
      final code = data['code'];
      final message = data['error'] ?? data['message'];
      return NmdErrorInfo(
        statusCode: status,
        code: code is String && code.isNotEmpty
            ? code
            : defaultCodeForStatus(status),
        message: message is String ? message : 'HTTP $status',
      );
    }
    return NmdErrorInfo(
      statusCode: status,
      code: defaultCodeForStatus(status),
      message: response.statusMessage?.isNotEmpty == true
          ? response.statusMessage!
          : 'HTTP $status',
    );
  }

  /// Default `code` for a status when the body has none.
  static String defaultCodeForStatus(int status) => switch (status) {
    400 => 'bad_request',
    401 => 'unauthorized',
    403 => 'forbidden',
    404 => 'not_found',
    409 => 'conflict',
    410 => 'gone',
    _ => 'server',
  };

  /// A 401, or any status whose body says `code: unauthorized`.
  bool get isUnauthorized => statusCode == 401 || code == 'unauthorized';

  /// A 410, or any status whose body says `code: gone`.
  bool get isGone => statusCode == 410 || code == 'gone';
}

/// [NmdErrorInfo] of a bad-response [error], or null for transport errors.
NmdErrorInfo? errorInfoOf(DioException error) {
  final response = error.response;
  if (response == null) return null;
  return NmdErrorInfo.fromResponse(response);
}
