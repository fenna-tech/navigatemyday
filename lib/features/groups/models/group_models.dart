// The Groups models moved to lib/data/groups/models/ (M3). This file only
// re-exports them, plus the legacy NmdApiException that the old
// NmdApiClient/GroupsController still use until the controller is rewired.
export 'package:navigatemyday/data/groups/models/group_models.dart';

class NmdApiException implements Exception {
  final int statusCode;
  final String code;
  final String message;

  const NmdApiException({
    required this.statusCode,
    required this.code,
    required this.message,
  });

  factory NmdApiException.fromJson(int statusCode, Map<String, dynamic> json) {
    final code = (json['code'] as String?) ?? statusCodeToCode(statusCode);
    final message =
        (json['error'] as String?) ??
        (json['message'] as String?) ??
        'Request failed with status $statusCode';
    return NmdApiException(
      statusCode: statusCode,
      code: code,
      message: message,
    );
  }

  static String statusCodeToCode(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'bad_request';
      case 401:
        return 'unauthorized';
      case 403:
        return 'forbidden';
      case 404:
        return 'not_found';
      case 409:
        return 'conflict';
      case 410:
        return 'gone';
      default:
        return 'server';
    }
  }

  @override
  String toString() =>
      'NmdApiException($statusCode, code: $code, message: $message)';
}
