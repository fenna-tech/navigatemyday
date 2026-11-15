import 'package:flutter/services.dart';

import 'package:navigatemyday/data/places/google_app_identity.dart';

/// The method channel `MainActivity.kt` answers on.
const String kAppIdentityChannel = 'navigatemyday/app_identity';

/// Reads the SHA-1 of the Android signing certificate over a method channel
/// (`MainActivity.signingCertSha1`), for Google's `X-Android-Cert` header.
///
/// Returns null off Android, when the platform side is missing or fails, and
/// when the answer is not a SHA-1 (so a wrong value is never sent).
class MethodChannelAndroidCertLookup {
  MethodChannelAndroidCertLookup({MethodChannel? channel, this._platform})
    : _channel = channel ?? const MethodChannel(kAppIdentityChannel);

  final MethodChannel _channel;
  final PlacesPlatform? _platform;

  Future<String?> call() async {
    if ((_platform ?? PlacesPlatform.current) != PlacesPlatform.android) {
      return null;
    }
    try {
      final value = await _channel.invokeMethod<String>('signingCertSha1');
      return normalizeAndroidCert(value);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
