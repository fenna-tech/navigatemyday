import 'package:msal_auth/msal_auth.dart';
import 'package:navigatemyday/core/config/app_env.dart';

/// Why an MSAL call failed, in terms the provider can act on.
enum MsalErrorKind {
  /// No account is signed in (MSAL has nothing cached).
  noAccount,

  /// MSAL cannot get a token without UI: the refresh token is invalid,
  /// expired or revoked, or MFA / consent is needed again.
  uiRequired,

  /// The user dismissed the sign-in UI (or declined consent).
  cancelled,

  /// No network.
  offline,

  /// The request timed out.
  timeout,

  /// The sign-in service failed (5xx).
  serviceUnavailable,

  /// The tenant needs an administrator to approve the app (`AADSTS65001`,
  /// `AADSTS90094`, `AADSTS90095`).
  adminConsentRequired,

  /// The server granted fewer scopes than requested.
  declinedScope,

  /// Anything else.
  other,
}

/// A failed [MsalClient] call. The only exception type [MsalClient]
/// implementations throw, so no `PlatformException` or `MsalException` leaves
/// this file.
class MsalError implements Exception {
  const MsalError(this.kind, {this.debugMessage});

  final MsalErrorKind kind;

  /// For logs only: exception type, error code and correlation id. Never the
  /// MSAL message text, which can name the user.
  final String? debugMessage;

  @override
  String toString() => 'MsalError($kind)';
}

/// What an MSAL token call returned. Holds a bearer token: never log it.
class MsalToken {
  const MsalToken({
    required this.accessToken,
    required this.accountId,
    required this.expiresOn,
    this.username,
    this.name,
  });

  final String accessToken;

  /// The MSAL account identifier (OID in the home tenant).
  final String accountId;

  /// UPN / sign-in e-mail (`preferred_username`), when present.
  final String? username;

  /// Display name, when present.
  final String? name;

  /// When [accessToken] expires, as MSAL reported it.
  final DateTime expiresOn;

  @override
  String toString() => 'MsalToken(account: $accountId)';
}

/// The slice of MSAL (single-account public client) the Microsoft calendar
/// provider needs. Every method throws only [MsalError].
abstract interface class MsalClient {
  /// A token for [scopes] from the cache, refreshing it with the refresh token
  /// when it is about to expire. Never shows UI.
  ///
  /// Throws [MsalError] `noAccount` when nobody is signed in.
  Future<MsalToken> acquireTokenSilent(List<String> scopes);

  /// Interactive sign-in (account picker, consent, MFA) for [scopes].
  Future<MsalToken> acquireTokenInteractive(List<String> scopes);

  /// Removes the account and its tokens from the MSAL cache.
  ///
  /// Throws [MsalError] `noAccount` when nobody is signed in.
  Future<void> signOut();
}

/// Android redirect URI for the debug signing key
/// (`msauth://<package>/<url-encoded base64 SHA-1 signature hash>`). It must
/// equal the redirect registered in Entra and the `BrowserTabActivity` path in
/// `AndroidManifest.xml`. Upload and Play app signing keys need their own
/// (docs/integrations/microsoft.md).
const String kMsalAndroidDebugRedirectUri =
    'msauth://tech.fenna.navigatemyday/GrnXjN3CEbJYHbfz92yh9UJEtOc%3D';

/// Asset with the Android MSAL options (see docs/integrations/microsoft.md).
const String kMsalAndroidConfigAsset = 'assets/msal/android_options.json';

/// [MsalClient] over the `msal_auth` plugin (`SingleAccountPca`). The public
/// client application is created on first use, once.
class PluginMsalClient implements MsalClient {
  PluginMsalClient({
    String? clientId,
    String? tenant,
    this.androidRedirectUri = kMsalAndroidDebugRedirectUri,
  }) : clientId = clientId ?? AppEnv.msalClientId,
       tenant = tenant ?? AppEnv.msalTenant;

  final String clientId;

  /// `common`, `organizations`, `consumers` or a tenant id.
  final String tenant;

  final String androidRedirectUri;

  Future<SingleAccountPca>? _pca;

  Future<SingleAccountPca> _client() {
    return _pca ??= SingleAccountPca.create(
      clientId: clientId,
      androidConfig: AndroidConfig(
        configFilePath: kMsalAndroidConfigAsset,
        redirectUri: androidRedirectUri,
      ),
      // Broker off, as in the Swift app: the system browser handles sign-in.
      appleConfig: AppleConfig(
        authority: 'https://login.microsoftonline.com/$tenant',
        authorityType: AuthorityType.aad,
        broker: Broker.safariBrowser,
      ),
    );
  }

  Future<T> _run<T>(Future<T> Function(SingleAccountPca pca) body) async {
    try {
      final SingleAccountPca pca;
      try {
        pca = await _client();
      } on Object {
        _pca = null; // let the next call try to create it again
        rethrow;
      }
      return await body(pca);
    } on Object catch (e) {
      throw mapMsalException(e);
    }
  }

  @override
  Future<MsalToken> acquireTokenSilent(List<String> scopes) =>
      _run((pca) async => _token(await pca.acquireTokenSilent(scopes: scopes)));

  @override
  Future<MsalToken> acquireTokenInteractive(List<String> scopes) => _run(
    (pca) async => _token(
      await pca.acquireToken(scopes: scopes, prompt: Prompt.selectAccount),
    ),
  );

  @override
  Future<void> signOut() => _run((pca) async {
    await pca.signOut();
  });

  static MsalToken _token(AuthenticationResult result) => MsalToken(
    accessToken: result.accessToken,
    accountId: result.account.id,
    username: result.account.username,
    name: result.account.name,
    expiresOn: result.expiresOn,
  );
}

final RegExp _aadstsCode = RegExp(r'AADSTS(\d+)');

final RegExp _networkText = RegExp(
  'internet connection appears to be offline|network connection was lost|'
  'not connected to the internet|network is unreachable|'
  'could not connect to the server|hostname could not be found|'
  'unable to resolve host|device_network_not_available',
  caseSensitive: false,
);

/// Translates what `msal_auth` throws (or anything else) into an [MsalError].
///
/// Android reports typed error codes; iOS reports non-MSAL (URL loading)
/// errors as a bare `MsalException`, so offline and `AADSTS` cases there are
/// recognised by the message text. The text is read, never stored.
MsalError mapMsalException(Object error) {
  if (error is MsalError) return error;

  String debug(String? code, String? correlationId) =>
      '${error.runtimeType}'
      '${code == null ? '' : ' code=$code'}'
      '${correlationId == null ? '' : ' correlation-id=$correlationId'}';

  switch (error) {
    case MsalUserCancelException():
      return MsalError(
        MsalErrorKind.cancelled,
        debugMessage: debug(null, error.correlationId),
      );
    case MsalNoCurrentAccountException():
      return MsalError(
        MsalErrorKind.noAccount,
        debugMessage: debug(null, error.correlationId),
      );
    case MsalUiRequiredException():
      return MsalError(
        MsalErrorKind.uiRequired,
        debugMessage: debug(
          error.oauthSubErrorCode ?? error.oauthError,
          error.correlationId,
        ),
      );
    case MsalDeclinedScopeException():
      return MsalError(
        MsalErrorKind.declinedScope,
        debugMessage: debug(null, error.correlationId),
      );
    case MsalClientException():
      final kind = switch (error.errorCode) {
        'device_network_not_available' || 'io_error' => MsalErrorKind.offline,
        _ => _kindFromMessage(error.message) ?? MsalErrorKind.other,
      };
      return MsalError(
        kind,
        debugMessage: debug(error.errorCode, error.correlationId),
      );
    case MsalServiceException():
      final kind = switch (error.errorCode) {
        'request_timeout' => MsalErrorKind.timeout,
        'service_not_available' => MsalErrorKind.serviceUnavailable,
        _ => _kindFromMessage(error.message) ?? MsalErrorKind.other,
      };
      return MsalError(
        kind,
        debugMessage: debug(error.errorCode, error.correlationId),
      );
    case MsalInternalException():
      return MsalError(
        _kindFromMessage(error.message) ?? MsalErrorKind.other,
        debugMessage: debug('${error.errorCode}', error.correlationId),
      );
    case MsalException():
      return MsalError(
        _kindFromMessage(error.message) ?? MsalErrorKind.other,
        debugMessage: debug(null, error.correlationId),
      );
    default:
      return MsalError(MsalErrorKind.other, debugMessage: debug(null, null));
  }
}

/// A kind recognised from the text of an MSAL error, or null.
MsalErrorKind? _kindFromMessage(String message) {
  final aadsts = _aadstsCode.firstMatch(message)?.group(1);
  switch (aadsts) {
    case '65001' || '90094' || '90095':
      return MsalErrorKind.adminConsentRequired;
    case '65004':
      return MsalErrorKind.cancelled; // the user declined consent
    case '50076' || '50079' || '50158' || '70043' || '700082':
      return MsalErrorKind.uiRequired; // MFA, expired or revoked grant
  }
  if (_networkText.hasMatch(message)) return MsalErrorKind.offline;
  return null;
}
