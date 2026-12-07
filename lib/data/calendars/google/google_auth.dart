import 'dart:async' show Completer, TimeoutException;
import 'dart:io' show SocketException;

import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform, kDebugMode;
import 'package:flutter/services.dart' show PlatformException;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/http/provider_error_mapper.dart';

/// Scope for reading and writing events (sensitive, verified). See
/// `docs/integrations/google.md`.
const String kGoogleCalendarEventsScope =
    'https://www.googleapis.com/auth/calendar.events';

/// Scope for reading the calendar list (sensitive, verified).
const String kGoogleCalendarListScope =
    'https://www.googleapis.com/auth/calendar.calendarlist.readonly';

/// Every scope the calendar feature needs, requested together when the user
/// connects Google Calendar (the point of use).
const List<String> kGoogleCalendarScopes = [
  kGoogleCalendarEventsScope,
  kGoogleCalendarListScope,
];

/// The signed-in Google account: no credentials.
final class GoogleAccountInfo {
  const GoogleAccountInfo({required this.id, required this.email});

  /// Google's stable user id.
  final String id;

  /// What the user recognises the account by.
  final String email;

  @override
  bool operator ==(Object other) =>
      other is GoogleAccountInfo && other.id == id && other.email == email;

  @override
  int get hashCode => Object.hash(id, email);

  // No `toString`: it would put the e-mail into logs.
}

/// The seam over `google_sign_in`, so provider tests never touch the plugin.
///
/// Every method that fails throws `ProviderAuthException(failure)` (see
/// `provider_error_mapper.dart`) with the failure already decided: `cancelled`,
/// `offline`, `needsReauth`, `signedOut`, `notConfigured`. The plugin keeps
/// the session; the app stores no token.
abstract interface class GoogleAuth {
  /// False when the client id this platform needs is empty, or the platform has
  /// no Google sign-in (not iOS or Android).
  bool get isConfigured;

  /// The account of the current session, or null before restore / sign-in.
  GoogleAccountInfo? get account;

  /// Silent restore (lightweight authentication). Null when nobody is signed
  /// in. Never shows UI.
  Future<GoogleAccountInfo?> restore();

  /// Interactive: sign-in, then the consent for [scopes]. Must come from a user
  /// gesture. Throws `cancelled` when the user dismisses it, and `needsReauth`
  /// when a scope stays ungranted after being asked for twice.
  Future<GoogleAccountInfo> signIn(List<String> scopes);

  /// A valid access token for [scopes], without UI. Null when the scopes are
  /// not (or no longer) authorized. Throws `signedOut` when there is no
  /// account.
  Future<String?> accessToken(List<String> scopes);

  /// Drops the cached token and asks again silently. Null when it cannot be
  /// refreshed.
  Future<String?> refreshAccessToken(List<String> scopes);

  /// Revokes the grant (errors ignored, e.g. offline) and ends the session.
  Future<void> signOut();
}

/// [GoogleAuth] over `GoogleSignIn.instance` (google_sign_in 7.x).
///
/// `initialize` runs once, with the iOS client id on iOS (null on Android,
/// where the Android client is matched by package and SHA-1) and the web client
/// id as `serverClientId` (required on Android).
///
/// Every call runs one at a time (MAR-138). The iOS SDK keeps a single
/// "current sign-in" slot: a silent restore (`restorePreviousSignIn`, which
/// `attemptLightweightAuthentication` calls) that starts while an interactive
/// sign-in is open clears that slot, and the interactive sign-in then never
/// completes (google/GoogleSignIn-iOS#378). The app's restore on resume and
/// its token lookups could do exactly that while the consent sheet was open.
class PluginGoogleAuth implements GoogleAuth {
  PluginGoogleAuth({
    this._iosClientId = AppEnv.googleIosClientId,
    this._webClientId = AppEnv.googleWebClientId,
    this._platform,
  });

  final String _iosClientId;
  final String _webClientId;
  final TargetPlatform? _platform;

  // `GoogleSignIn.instance` is a singleton that must be initialized once.
  static Future<void>? _initialization;

  // The tail of the queue of plugin calls, shared by every instance (they all
  // drive the same `GoogleSignIn.instance`). See the class comment.
  static Future<void> _queue = Future<void>.value();

  /// How long the silent scope check after the consent may take. It needs no
  /// UI, so a longer wait means the SDK lost the answer: fail, do not spin.
  static const Duration silentStepTimeout = Duration(seconds: 30);

  GoogleSignInAccount? _account;
  String? _lastToken;

  TargetPlatform get _target => _platform ?? defaultTargetPlatform;

  @override
  bool get isConfigured => switch (_target) {
    TargetPlatform.iOS => _iosClientId.isNotEmpty,
    TargetPlatform.android => _webClientId.isNotEmpty,
    _ => false,
  };

  @override
  GoogleAccountInfo? get account => _info(_account);

  @override
  Future<GoogleAccountInfo?> restore() => _guard(() async {
    _log('restore');
    final GoogleSignInAccount? found;
    try {
      found = await GoogleSignIn.instance.attemptLightweightAuthentication(
        reportAllExceptions: true,
      );
    } on GoogleSignInException catch (e) {
      // Nothing to restore, or no UI available: signed out, not an error.
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.uiUnavailable) {
        return null;
      }
      rethrow;
    }
    _account = found;
    _lastToken = null;
    return _info(found);
  });

  @override
  Future<GoogleAccountInfo> signIn(List<String> scopes) => _guard(() async {
    _log('signIn: authenticate');
    final account = await GoogleSignIn.instance.authenticate(scopeHint: scopes);
    _log('signIn: authenticated');
    final client = account.authorizationClient;
    // Silent check first: `authenticate(scopeHint:)` normally grants the scopes
    // already, and on iOS the prompting `authorizeScopes` then costs several
    // round trips (`addScopes` fails with "already granted", then a token
    // refresh) for nothing. A scope the user unticked is still asked for, at
    // most twice, then we give up (the account is not usable for the calendar
    // feature).
    Future<bool> granted() async {
      final authorization = await client
          .authorizationForScopes(scopes)
          .timeout(silentStepTimeout);
      return authorization != null;
    }

    if (!await granted()) {
      var ok = false;
      for (var attempt = 0; attempt < 2 && !ok; attempt++) {
        _log('signIn: authorizeScopes (attempt ${attempt + 1})');
        await client.authorizeScopes(scopes);
        ok = await granted();
      }
      if (!ok) {
        throw const ProviderAuthException(
          AppFailure.needsReauth(debugMessage: 'calendar scope not granted'),
        );
      }
    }
    _log('signIn: scopes granted');
    _account = account;
    _lastToken = null;
    return _info(account)!;
  });

  @override
  Future<String?> accessToken(List<String> scopes) => _guard(() async {
    final client = await _client();
    final authorization = await client.authorizationForScopes(scopes);
    _lastToken = authorization?.accessToken;
    return _lastToken;
  }, silent: true);

  @override
  Future<String?> refreshAccessToken(List<String> scopes) => _guard(() async {
    final client = await _client();
    final stale = _lastToken;
    if (stale != null) {
      try {
        await client.clearAuthorizationToken(accessToken: stale);
      } on Object {
        // A token we could not clear is replaced below or rejected again.
      }
    }
    final authorization = await client.authorizationForScopes(scopes);
    _lastToken = authorization?.accessToken;
    return _lastToken;
  }, silent: true);

  @override
  Future<void> signOut() => _guard(() async {
    try {
      // Revokes the grant at Google; it also signs out. Ignored when offline.
      await GoogleSignIn.instance.disconnect();
    } on Object {
      // Fall through to the local sign-out.
    }
    _account = null;
    _lastToken = null;
    await GoogleSignIn.instance.signOut();
  });

  Future<GoogleSignInAuthorizationClient> _client() async {
    final current =
        _account ??
        await GoogleSignIn.instance.attemptLightweightAuthentication(
          reportAllExceptions: true,
        );
    if (current == null) {
      throw const ProviderAuthException(
        AppFailure.signedOut(debugMessage: 'no Google account'),
      );
    }
    _account = current;
    return current.authorizationClient;
  }

  Future<void> _ensureInitialized() async {
    _initialization ??= GoogleSignIn.instance.initialize(
      clientId: _target == TargetPlatform.iOS && _iosClientId.isNotEmpty
          ? _iosClientId
          : null,
      serverClientId: _webClientId.isEmpty ? null : _webClientId,
    );
    try {
      await _initialization;
    } on Object {
      _initialization = null;
      rethrow;
    }
  }

  Future<T> _guard<T>(Future<T> Function() body, {bool silent = false}) {
    if (!isConfigured) {
      return Future<T>.error(
        const ProviderAuthException(
          AppFailure.notConfigured(debugMessage: 'Google client id missing'),
        ),
      );
    }
    return _serialized(() async {
      try {
        await _ensureInitialized();
        return await body();
      } on ProviderAuthException {
        rethrow;
      } on Object catch (e) {
        _log('failed: ${e.runtimeType}');
        throw ProviderAuthException(mapGoogleAuthError(e, silent: silent));
      }
    });
  }

  /// Runs [body] after every plugin call queued before it has finished.
  static Future<T> _serialized<T>(Future<T> Function() body) {
    final previous = _queue;
    final done = Completer<void>();
    _queue = done.future;
    return previous.then((_) => body()).whenComplete(done.complete);
  }

  /// Debug builds only, and never the account: the steps of a sign-in, so a
  /// hang shows which call did not answer.
  static void _log(String message) {
    if (kDebugMode) debugPrint('[GoogleAuth] $message');
  }

  static GoogleAccountInfo? _info(GoogleSignInAccount? account) =>
      account == null
      ? null
      : GoogleAccountInfo(id: account.id, email: account.email);
}

/// Maps what `google_sign_in` can throw to an [AppFailure].
///
/// The plugin has no "offline" code: a network failure arrives as
/// `unknownError` (or `interrupted`) with the platform's text, so it is
/// recognised by that text ([_looksOffline]). That heuristic must be checked on
/// device (airplane mode on iOS and Android).
///
/// [silent] is true for token calls. There, `needsReauth` (which sends the user
/// to reconnect) is used only on positive evidence: the plugin's
/// `userMismatch`, or text that says the grant or credential is gone
/// ([_looksLikeReauth]). Anything unrecognised is `unknown`, and a network
/// failure is `offline`, so a flaky connection or a plugin quirk never signs
/// the user out. Interactive calls (sign-in) never map to `needsReauth` from
/// text. [AppFailure.debugMessage] holds only the exception code, never the
/// plugin's description (it can contain the account e-mail).
AppFailure mapGoogleAuthError(Object error, {bool silent = false}) {
  switch (error) {
    case ProviderAuthException():
      return error.failure;
    case GoogleSignInException():
      return switch (error.code) {
        GoogleSignInExceptionCode.canceled => AppFailure.cancelled(
          debugMessage: error.code.name,
        ),
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError =>
          AppFailure.notConfigured(debugMessage: error.code.name),
        GoogleSignInExceptionCode.userMismatch => AppFailure.needsReauth(
          debugMessage: error.code.name,
        ),
        // interrupted, uiUnavailable, unknownError and any code added later.
        _ =>
          _looksOffline(error.description, error.details)
              ? AppFailure.offline(debugMessage: error.code.name)
              : (silent && _looksLikeReauth(error.description, error.details)
                    ? AppFailure.needsReauth(debugMessage: error.code.name)
                    : AppFailure.unknown(debugMessage: error.code.name)),
      };
    case PlatformException():
      return _looksOffline(error.message, error.details)
          ? AppFailure.offline(debugMessage: error.code)
          : (silent && _looksLikeReauth(error.message, error.details)
                ? AppFailure.needsReauth(debugMessage: error.code)
                : AppFailure.unknown(debugMessage: error.code));
    case SocketException():
      return AppFailure.offline(debugMessage: 'SocketException');
    case TimeoutException():
      return const AppFailure.timeout(debugMessage: 'TimeoutException');
    default:
      return AppFailure.unknown(debugMessage: error.runtimeType.toString());
  }
}

const List<String> _offlineMarkers = [
  'network',
  'nsurlerrordomain',
  'offline',
  'internet',
  'unknownhost',
  'unable to resolve host',
  'timed out',
  'timeout',
  'unreachable',
  'failed to connect',
  'ioexception',
  'ssl',
  'connection',
  'connection reset',
  'connection abort',
];

bool _looksOffline(String? description, Object? details) {
  final text = '${description ?? ''} ${details ?? ''}'.toLowerCase();
  return _offlineMarkers.any(text.contains);
}

/// Text that says the grant or the credential is gone: the plugin's own
/// "No credential available" (Android, `throwForNoAuth`), Google Play
/// services' reauthentication and `SIGN_IN_REQUIRED` statuses, and the OAuth
/// `invalid_grant` of a revoked refresh token. Checked after [_looksOffline].
const List<String> _reauthMarkers = [
  'no credential available',
  'reauth',
  'sign_in_required',
  'invalid_grant',
];

bool _looksLikeReauth(String? description, Object? details) {
  final text = '${description ?? ''} ${details ?? ''}'.toLowerCase();
  return _reauthMarkers.any(text.contains);
}
