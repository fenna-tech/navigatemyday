import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/microsoft/msal_client.dart';
import 'package:navigatemyday/data/places/google_app_identity.dart';

// Signing-certificate SHA-1s of the app (docs/integrations/microsoft-plan.md).
const _debugSha1 = '1AB9D78CDDC211B2581DB7F3F76CA1F54244B4E7';
const _uploadSha1 = '2873641DB0A12AB4560099325D5B5DFCA3634361';
const _playSha1 = '04FAE40230CBA94F963B6CD980728D662FBAA8A1';

// A SHA-256 (64 hex characters): not a SHA-1, so never a redirect key.
const _sha256Like =
    '9F86D081884C7D659A2FEAA0C55AD015A3BF4F1B2B0B822CD15D6C15B0F00A08';

// Test client: explicit clientId and tenant, so AppEnv is never read.
PluginMsalClient _client({
  String? androidRedirectUri,
  AndroidCertLookup? androidCert,
}) => PluginMsalClient(
  clientId: 'test',
  tenant: 'common',
  androidRedirectUri: androidRedirectUri,
  androidCert: androidCert,
);

void main() {
  group('msalAndroidRedirectUri', () {
    test('B2-1.1: msalAndroidRedirectUri debug SHA-1 is the debug URI', () {
      expect(msalAndroidRedirectUri(_debugSha1), kMsalAndroidDebugRedirectUri);
    });

    test('B2-1.2: msalAndroidRedirectUri upload SHA-1 is the upload URI', () {
      expect(
        msalAndroidRedirectUri(_uploadSha1),
        kMsalAndroidUploadRedirectUri,
      );
      expect(
        kMsalAndroidUploadRedirectUri,
        'msauth://tech.fenna.navigatemyday/KHNkHbChKrRWAJkyXVtd%2FKNjQ2E%3D',
      );
    });

    test('B2-1.3: msalAndroidRedirectUri Play SHA-1 is the Play URI', () {
      expect(msalAndroidRedirectUri(_playSha1), kMsalAndroidPlayRedirectUri);
      expect(
        kMsalAndroidPlayRedirectUri,
        'msauth://tech.fenna.navigatemyday/BPrkAjDLqU%2BWO2zZgHKNZi%2B6qKE%3D',
      );
    });

    test('B2-1.4: msalAndroidRedirectUri Play SHA-1 in lowercase with colons is the Play URI', () {
      expect(
        msalAndroidRedirectUri(
          '04:fa:e4:02:30:cb:a9:4f:96:3b:6c:d9:80:72:8d:66:2f:ba:a8:a1',
        ),
        kMsalAndroidPlayRedirectUri,
      );
    });

    test('B2-1.5: msalAndroidRedirectUri null, empty or SHA-256 input is the debug URI', () {
      for (final input in <String?>[
        null,
        '',
        _sha256Like,
        'Z' * 40,
        _debugSha1.substring(0, 38),
      ]) {
        expect(
          msalAndroidRedirectUri(input),
          kMsalAndroidDebugRedirectUri,
          reason: 'input: $input',
        );
      }
    });
  });

  group('PluginMsalClient.resolveAndroidRedirectUri', () {
    test('B2-1.6: resolveAndroidRedirectUri lookup returns upload SHA-1 resolves to the upload URI', () async {
      final client = _client(androidCert: () async => _uploadSha1);

      expect(
        await client.resolveAndroidRedirectUri(),
        kMsalAndroidUploadRedirectUri,
      );
    });

    test('B2-1.7: resolveAndroidRedirectUri lookup returns null resolves to the debug URI', () async {
      final client = _client(androidCert: () async => null);

      expect(
        await client.resolveAndroidRedirectUri(),
        kMsalAndroidDebugRedirectUri,
      );
    });

    test('B2-1.8: resolveAndroidRedirectUri lookup throws resolves to the debug URI', () async {
      final client = _client(
        androidCert: () async {
          throw StateError('no method channel');
        },
      );

      expect(
        await client.resolveAndroidRedirectUri(),
        kMsalAndroidDebugRedirectUri,
      );
    });

    test('B2-1.9: resolveAndroidRedirectUri explicit androidRedirectUri returns it and never calls the lookup', () async {
      var lookupCalls = 0;
      final client = _client(
        androidRedirectUri: 'msauth://x/y',
        androidCert: () async {
          lookupCalls++;
          return _uploadSha1;
        },
      );

      expect(await client.resolveAndroidRedirectUri(), 'msauth://x/y');
      expect(lookupCalls, 0);
    });
  });
}
