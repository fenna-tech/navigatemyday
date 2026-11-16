import 'package:navigatemyday/data/calendars/google/google_auth.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/http/provider_error_mapper.dart';

/// In-memory [GoogleAuth] for tests and the demo profile. No plugin, no UI.
///
/// Set [failure] to make every call throw `ProviderAuthException(failure)`;
/// set the per-call fields to script one behavior.
class FakeGoogleAuth implements GoogleAuth {
  FakeGoogleAuth({
    this.isConfigured = true,
    this.stored,
    this.token = 'token-1',
    this.refreshedToken = 'token-2',
  });

  @override
  bool isConfigured;

  /// The account `restore` finds, or null for "nobody signed in".
  GoogleAccountInfo? stored;

  GoogleAccountInfo? _current;

  /// The token `accessToken` returns; null means "scopes not authorized".
  String? token;

  /// What `refreshAccessToken` returns (and installs as [token]).
  String? refreshedToken;

  /// When set, every call throws it.
  AppFailure? failure;

  /// When set, only `refreshAccessToken` throws it.
  AppFailure? refreshFailure;

  /// The account `signIn` returns.
  GoogleAccountInfo signInAccount = const GoogleAccountInfo(
    id: 'g-1',
    email: 'me@example.com',
  );

  int restoreCalls = 0;
  int signInCalls = 0;
  int signOutCalls = 0;
  int tokenCalls = 0;
  int refreshCalls = 0;
  List<String>? lastScopes;

  @override
  GoogleAccountInfo? get account => _current;

  void _maybeFail() {
    final f = failure;
    if (f != null) throw ProviderAuthException(f);
  }

  @override
  Future<GoogleAccountInfo?> restore() async {
    restoreCalls++;
    _maybeFail();
    _current = stored;
    return _current;
  }

  @override
  Future<GoogleAccountInfo> signIn(List<String> scopes) async {
    signInCalls++;
    lastScopes = scopes;
    _maybeFail();
    _current = signInAccount;
    return signInAccount;
  }

  @override
  Future<String?> accessToken(List<String> scopes) async {
    tokenCalls++;
    lastScopes = scopes;
    _maybeFail();
    return token;
  }

  @override
  Future<String?> refreshAccessToken(List<String> scopes) async {
    refreshCalls++;
    _maybeFail();
    final f = refreshFailure;
    if (f != null) throw ProviderAuthException(f);
    token = refreshedToken;
    return refreshedToken;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _maybeFail();
    _current = null;
  }
}
