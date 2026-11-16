import 'package:navigatemyday/data/calendars/microsoft/msal_client.dart';

/// In-memory [MsalClient] for tests and the demo profile: no plugin, no
/// network. Script the outcome with the public fields.
class FakeMsalClient implements MsalClient {
  FakeMsalClient({
    this.accountId = 'fake-account-id',
    this.username = 'fake.user@example.test',
    this.signedIn = true,
  });

  final String accountId;
  final String? username;

  /// Whether an account is cached. [acquireTokenInteractive] sets it.
  bool signedIn;

  /// Thrown by [acquireTokenSilent] when set (after the signed-in check).
  MsalError? silentError;

  /// Thrown by [acquireTokenInteractive] when set.
  MsalError? interactiveError;

  /// Thrown by [signOut] when set.
  MsalError? signOutError;

  /// The access token of the n-th successful token call (0-based). The last
  /// entry repeats.
  List<String> tokens = const ['fake-token'];

  /// Scopes of every token call, newest last.
  final List<List<String>> silentScopes = [];
  final List<List<String>> interactiveScopes = [];
  int signOutCalls = 0;

  int _issued = 0;

  @override
  Future<MsalToken> acquireTokenSilent(List<String> scopes) async {
    silentScopes.add(List.of(scopes));
    if (!signedIn) throw const MsalError(MsalErrorKind.noAccount);
    final error = silentError;
    if (error != null) throw error;
    return _issue();
  }

  @override
  Future<MsalToken> acquireTokenInteractive(List<String> scopes) async {
    interactiveScopes.add(List.of(scopes));
    final error = interactiveError;
    if (error != null) throw error;
    signedIn = true;
    return _issue();
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    if (!signedIn) throw const MsalError(MsalErrorKind.noAccount);
    final error = signOutError;
    if (error != null) throw error;
    signedIn = false;
  }

  MsalToken _issue() {
    final index = _issued < tokens.length ? _issued : tokens.length - 1;
    _issued++;
    return MsalToken(
      accessToken: tokens[index],
      accountId: accountId,
      username: username,
      expiresOn: DateTime.utc(2100),
    );
  }
}
