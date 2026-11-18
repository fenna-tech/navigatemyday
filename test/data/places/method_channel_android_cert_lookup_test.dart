import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/places/google_app_identity.dart';
import 'package:navigatemyday/data/places/method_channel_android_cert_lookup.dart';
import 'package:navigatemyday/data/places/places_providers.dart';
import 'package:riverpod/riverpod.dart';

import '../../support/override_utils.dart';

const String _sha1 = '00112233445566778899AABBCCDDEEFF00112233';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(kAppIdentityChannel);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  void mock(Future<Object?> Function(MethodCall call)? handler) {
    messenger.setMockMethodCallHandler(
      channel,
      handler == null
          ? null
          : (call) {
              calls.add(call);
              return handler(call);
            },
    );
  }

  setUp(calls.clear);
  tearDown(() => mock(null));

  MethodChannelAndroidCertLookup lookup([
    PlacesPlatform platform = PlacesPlatform.android,
  ]) => MethodChannelAndroidCertLookup(platform: platform);

  test('the channel name matches MainActivity.kt', () {
    expect(kAppIdentityChannel, 'navigatemyday/app_identity');
  });

  test('Android: calls signingCertSha1 and returns the SHA-1', () async {
    mock((_) async => _sha1);
    expect(await lookup().call(), _sha1);
    expect(calls.single.method, 'signingCertSha1');
  });

  test('normalizes lower case and colons', () async {
    mock((_) async => _sha1.toLowerCase());
    expect(await lookup().call(), _sha1);
  });

  test('a null answer is null', () async {
    mock((_) async => null);
    expect(await lookup().call(), isNull);
  });

  test('an answer that is not a SHA-1 (a SHA-256) is null', () async {
    mock((_) async => 'A' * 64);
    expect(await lookup().call(), isNull);
  });

  test('PlatformException is null', () async {
    mock((_) async => throw PlatformException(code: 'boom'));
    expect(await lookup().call(), isNull);
  });

  test('a missing handler (MissingPluginException) is null', () async {
    mock(null);
    expect(await lookup().call(), isNull);
  });

  test('iOS and other platforms never call the channel', () async {
    mock((_) async => _sha1);
    expect(await lookup(PlacesPlatform.ios).call(), isNull);
    expect(await lookup(PlacesPlatform.other).call(), isNull);
    expect(calls, isEmpty);
  });

  test('the provider wires the channel for the platform in use', () async {
    mock((_) async => _sha1);
    final android = ProviderContainer(
      overrides: dedupeOverrides([
        placesPlatformProvider.overrideWithValue(PlacesPlatform.android),
      ]),
      retry: noProviderRetry,
    );
    addTearDown(android.dispose);
    expect(await android.read(androidCertLookupProvider)!(), _sha1);

    final ios = ProviderContainer(
      overrides: [placesPlatformProvider.overrideWithValue(PlacesPlatform.ios)],
      retry: noProviderRetry,
    );
    addTearDown(ios.dispose);
    calls.clear();
    expect(await ios.read(androidCertLookupProvider)!(), isNull);
    expect(calls, isEmpty);
  });
}
