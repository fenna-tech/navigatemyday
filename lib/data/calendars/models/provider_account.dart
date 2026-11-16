import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';

part 'provider_account.freezed.dart';

/// The one account signed in to a calendar provider (one account per
/// provider).
///
/// Holds no credentials: tokens stay inside the sign-in plugin (Google) or
/// MSAL (Microsoft), which keep them in the Keychain / Keystore.
@freezed
abstract class ProviderAccount with _$ProviderAccount {
  const factory ProviderAccount({
    required CalendarSource source,

    /// Stable provider-side identifier of the account (Google user id, MSAL
    /// account identifier, or a fixed value for iCloud). Not shown to users.
    required String accountId,

    /// What the user recognises the account by: the e-mail or UPN, or
    /// "iCloud" for Apple.
    required String label,
  }) = _ProviderAccount;
}
