/// Why a data-layer call failed. Repositories return this inside an `Err`;
/// the UI maps each kind to friendly copy and never shows [debugMessage].
///
/// The raw server message and exception text are kept only for logs, since
/// they can name people or groups.
sealed class AppFailure {
  const AppFailure({this.statusCode, this.serverCode, this.debugMessage});

  /// No connection (no network, DNS or socket error).
  const factory AppFailure.offline({String? debugMessage}) = OfflineFailure;

  /// Connect, send or receive timed out.
  const factory AppFailure.timeout({String? debugMessage}) = TimeoutFailure;

  /// 401, or the server code `unauthorized`, or no stored token for the
  /// group. Restore was already tried once where it applies.
  const factory AppFailure.unauthorized({
    int? statusCode,
    String? serverCode,
    String? debugMessage,
  }) = UnauthorizedFailure;

  /// 403: the role may not do this.
  const factory AppFailure.forbidden({
    int? statusCode,
    String? serverCode,
    String? debugMessage,
  }) = ForbiddenFailure;

  /// 404: the group, member, place, event or join code does not exist.
  const factory AppFailure.notFound({
    int? statusCode,
    String? serverCode,
    String? debugMessage,
  }) = NotFoundFailure;

  /// 409: the change conflicts with the server state.
  const factory AppFailure.conflict({
    int? statusCode,
    String? serverCode,
    String? debugMessage,
  }) = ConflictFailure;

  /// 410, or the server code `gone` (an expired sync cursor, after the one
  /// allowed reset).
  const factory AppFailure.gone({
    int? statusCode,
    String? serverCode,
    String? debugMessage,
  }) = GoneFailure;

  /// 400: the server rejected the request.
  const factory AppFailure.badRequest({
    int? statusCode,
    String? serverCode,
    String? debugMessage,
  }) = BadRequestFailure;

  /// 5xx, 429 and every other unexpected status; also the sync page cap.
  const factory AppFailure.server({
    int? statusCode,
    String? serverCode,
    String? debugMessage,
  }) = ServerFailure;

  /// The answer could not be used: not JSON, wrong shape, a missing token,
  /// or a missing required value.
  const factory AppFailure.invalidResponse({String? debugMessage}) =
      InvalidResponseFailure;

  /// Secure storage could not be read or written.
  const factory AppFailure.storage({String? debugMessage}) = StorageFailure;

  /// Anything else (TLS errors, cancelled requests, unexpected errors).
  const factory AppFailure.unknown({String? debugMessage}) = UnknownFailure;

  /// A calendar provider call was made with no account signed in (never
  /// signed in, or signed out).
  const factory AppFailure.signedOut({String? debugMessage}) = SignedOutFailure;

  /// The provider session expired or was revoked (a refresh was already tried
  /// once): the user must sign in to the provider again. Never used for a
  /// refresh that failed only because the device is offline.
  const factory AppFailure.needsReauth({
    int? statusCode,
    String? serverCode,
    String? debugMessage,
  }) = NeedsReauthFailure;

  /// The provider is not available in this build: no client ID, or the
  /// platform does not support it.
  const factory AppFailure.notConfigured({String? debugMessage}) =
      NotConfiguredFailure;

  /// The user dismissed the provider sign-in. Not an error to show.
  const factory AppFailure.cancelled({String? debugMessage}) = CancelledFailure;

  /// HTTP status, when the server answered.
  final int? statusCode;

  /// The server's `code` string, when it sent one.
  final String? serverCode;

  /// Raw message for logs only. Never show it.
  final String? debugMessage;

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is AppFailure &&
      other.statusCode == statusCode &&
      other.serverCode == serverCode;

  @override
  int get hashCode => Object.hash(runtimeType, statusCode, serverCode);

  /// Kind and status only: no server text, so it is safe to log.
  @override
  String toString() =>
      '$runtimeType${statusCode == null ? '' : '($statusCode)'}';
}

final class OfflineFailure extends AppFailure {
  const OfflineFailure({super.debugMessage});
}

final class TimeoutFailure extends AppFailure {
  const TimeoutFailure({super.debugMessage});
}

final class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure({
    super.statusCode,
    super.serverCode,
    super.debugMessage,
  });
}

final class ForbiddenFailure extends AppFailure {
  const ForbiddenFailure({
    super.statusCode,
    super.serverCode,
    super.debugMessage,
  });
}

final class NotFoundFailure extends AppFailure {
  const NotFoundFailure({
    super.statusCode,
    super.serverCode,
    super.debugMessage,
  });
}

final class ConflictFailure extends AppFailure {
  const ConflictFailure({
    super.statusCode,
    super.serverCode,
    super.debugMessage,
  });
}

final class GoneFailure extends AppFailure {
  const GoneFailure({super.statusCode, super.serverCode, super.debugMessage});
}

final class BadRequestFailure extends AppFailure {
  const BadRequestFailure({
    super.statusCode,
    super.serverCode,
    super.debugMessage,
  });
}

final class ServerFailure extends AppFailure {
  const ServerFailure({super.statusCode, super.serverCode, super.debugMessage});
}

final class InvalidResponseFailure extends AppFailure {
  const InvalidResponseFailure({super.debugMessage});
}

final class StorageFailure extends AppFailure {
  const StorageFailure({super.debugMessage});
}

final class UnknownFailure extends AppFailure {
  const UnknownFailure({super.debugMessage});
}

final class SignedOutFailure extends AppFailure {
  const SignedOutFailure({super.debugMessage});
}

final class NeedsReauthFailure extends AppFailure {
  const NeedsReauthFailure({
    super.statusCode,
    super.serverCode,
    super.debugMessage,
  });
}

final class NotConfiguredFailure extends AppFailure {
  const NotConfiguredFailure({super.debugMessage});
}

final class CancelledFailure extends AppFailure {
  const CancelledFailure({super.debugMessage});
}
