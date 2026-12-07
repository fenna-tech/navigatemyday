import 'dart:async';

import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
// Transitive dependency of google_sign_in; only the test fake needs it.
// ignore: depend_on_referenced_packages
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:navigatemyday/data/calendars/google/google_auth.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/http/provider_error_mapper.dart';

/// Fake platform: records each authorization call and answers from a script.
/// Extends the interface (so it passes the instance token check) with no
/// plugin and no method channel.
class _FakeGoogleSignInPlatform extends GoogleSignInPlatform {
  /// The `promptIfUnauthorized` flag of every authorization call, in order.
  final List<bool> calls = [];

  /// Whether a silent lookup returns a token, given the prompting calls so far.
  bool Function(int promptingCalls) silentGranted = (_) => true;

  int get promptingCalls => calls.where((p) => p).length;

  /// When set, `authenticate` waits for it (the consent sheet is open).
  Completer<void>? consent;

  /// The plugin calls in the order they reached the platform.
  final List<String> log = [];

  void reset() {
    calls.clear();
    log.clear();
    consent = null;
    silentGranted = (_) => true;
  }

  @override
  Future<void> init(InitParameters params) async {}

  @override
  Future<AuthenticationResults?>? attemptLightweightAuthentication(
    AttemptLightweightAuthenticationParameters params,
  ) async {
    log.add('restore');
    return null;
  }

  @override
  Future<AuthenticationResults> authenticate(
    AuthenticateParameters params,
  ) async {
    log.add('authenticate');
    await consent?.future;
    log.add('authenticated');
    return const AuthenticationResults(
      user: GoogleSignInUserData(email: 'a@example.com', id: 'u1'),
      authenticationTokens: AuthenticationTokenData(idToken: 'id'),
    );
  }

  @override
  bool supportsAuthenticate() => true;

  @override
  bool authorizationRequiresUserInteraction() => false;

  @override
  Future<ClientAuthorizationTokenData?> clientAuthorizationTokensForScopes(
    ClientAuthorizationTokensForScopesParameters params,
  ) async {
    final prompt = params.request.promptIfUnauthorized;
    final before = promptingCalls;
    calls.add(prompt);
    if (prompt || silentGranted(before)) {
      return const ClientAuthorizationTokenData(accessToken: 'tok');
    }
    return null;
  }

  @override
  Future<ServerAuthorizationTokenData?> serverAuthorizationTokensForScopes(
    ServerAuthorizationTokensForScopesParameters params,
  ) async => null;

  @override
  Future<void> clearAuthorizationToken(
    ClearAuthorizationTokenParams params,
  ) async {}

  @override
  Future<void> signOut(SignOutParams params) async {}

  @override
  Future<void> disconnect(DisconnectParams params) async {}
}

void main() {
  late _FakeGoogleSignInPlatform fake;

  setUpAll(() {
    // Before the first PluginGoogleAuth call: its initialization is static.
    fake = _FakeGoogleSignInPlatform();
    GoogleSignInPlatform.instance = fake;
  });

  setUp(() => fake.reset());

  PluginGoogleAuth auth() => PluginGoogleAuth(
    iosClientId: 'ios',
    webClientId: 'web',
    platform: TargetPlatform.iOS,
  );

  group('PluginGoogleAuth.signIn (B1)', () {
    test(
      'B1: scopes granted at sign-in make no prompting authorization call',
      () async {
        fake.silentGranted = (_) => true;

        final account = await auth().signIn(kGoogleCalendarScopes);

        expect(account.id, 'u1');
        expect(fake.promptingCalls, 0);
      },
    );

    test('B1: a missing scope is asked for once', () async {
      fake.silentGranted = (prompts) => prompts >= 1;

      final account = await auth().signIn(kGoogleCalendarScopes);

      expect(account.id, 'u1');
      expect(fake.promptingCalls, 1);
    });

    test(
      'B1: a scope still missing after asking twice is needsReauth',
      () async {
        fake.silentGranted = (_) => false;

        await expectLater(
          auth().signIn(kGoogleCalendarScopes),
          throwsA(
            isA<ProviderAuthException>().having(
              (e) => e.failure,
              'failure',
              isA<NeedsReauthFailure>(),
            ),
          ),
        );
        expect(fake.promptingCalls, 2);
      },
    );
  });

  group('PluginGoogleAuth call order (MAR-138)', () {
    test('a restore waits until an open sign-in has finished', () async {
      fake.consent = Completer<void>();
      final google = auth();

      final signIn = google.signIn(kGoogleCalendarScopes);
      // The app resumes while the consent sheet is open.
      final restore = google.restore();
      await pumpEventQueue();
      expect(fake.log, ['authenticate']);

      fake.consent!.complete();
      final account = await signIn;
      await restore;

      expect(account.id, 'u1');
      expect(fake.log, ['authenticate', 'authenticated', 'restore']);
    });

    test('a failed call does not block the next one', () async {
      final google = PluginGoogleAuth(
        iosClientId: 'ios',
        webClientId: 'web',
        platform: TargetPlatform.iOS,
      );
      fake.silentGranted = (_) => false;
      await expectLater(
        google.signIn(kGoogleCalendarScopes),
        throwsA(isA<ProviderAuthException>()),
      );

      expect(await google.restore(), isNull);
    });
  });
}
