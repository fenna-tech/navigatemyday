import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_account.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';

part 'account_status.freezed.dart';

/// Where the connection to one calendar provider stands.
enum CalendarConnection {
  /// The platform has no such provider (Apple Calendar off iOS).
  unavailable,

  /// The provider exists but the build has no client id for it.
  notConfigured,

  /// No account: never connected, signed out, or the session is gone.
  signedOut,

  /// An interactive sign-in is in progress.
  connecting,

  /// An account is signed in with the scopes the app needs. After an offline
  /// restore it may be connected with no [AccountStatus.account] yet.
  connected,

  /// The session expired or was revoked, or a scope is missing: the user must
  /// connect again. Cached events stay available.
  needsReauth,

  /// The OS refused calendar access (Apple Calendar).
  denied,
}

/// The state of one provider's account, as the settings and event screens
/// need it. Holds no credentials.
@freezed
abstract class AccountStatus with _$AccountStatus {
  const factory AccountStatus({
    required CalendarSource source,
    required CalendarConnection connection,

    /// The signed-in account, when known.
    ProviderAccount? account,

    /// Why the last restore, connect or sync failed (for the message next to
    /// the state). Cleared by the next success.
    AppFailure? lastFailure,
  }) = _AccountStatus;
}
