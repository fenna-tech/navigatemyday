import 'dart:io' show Platform;

/// iOS bundle ID and Android package of the app (one identity for every
/// profile). They must match `ios/Runner.xcodeproj` and
/// `android/app/build.gradle.kts`, and the key's application restriction in
/// Google Cloud (`docs/integrations/google-places.md`).
const String kIosBundleId = 'tech.fenna.NavigateMyDay';
const String kAndroidPackage = 'tech.fenna.navigatemyday';

/// The platform the app runs on, as far as the Places key choice cares.
/// Injected so tests can pick one.
enum PlacesPlatform {
  ios,
  android,
  other;

  /// The platform of this process.
  static PlacesPlatform get current {
    if (Platform.isIOS) return PlacesPlatform.ios;
    if (Platform.isAndroid) return PlacesPlatform.android;
    return PlacesPlatform.other;
  }
}

/// Reads the SHA-1 of the app's signing certificate on Android (40 hex
/// characters), or null when it is not available. Injected so tests can fake
/// it; the production lookup is not wired yet (see `google-places.md`).
typedef AndroidCertLookup = Future<String?> Function();

final RegExp _sha1Hex = RegExp(r'^[0-9A-F]{40}$');

/// [sha1] as `X-Android-Cert` expects it: 40 uppercase hex characters, no
/// colons. Anything else (a SHA-256, a blank) is null, so a wrong value is
/// never sent.
String? normalizeAndroidCert(String? sha1) {
  final cleaned = sha1?.replaceAll(':', '').trim().toUpperCase();
  return cleaned != null && _sha1Hex.hasMatch(cleaned) ? cleaned : null;
}

/// The request headers Google uses to check a key's application restriction.
///
/// iOS: `X-Ios-Bundle-Identifier`. Android: `X-Android-Package` and, when
/// [androidCertSha1] is a valid SHA-1, `X-Android-Cert`. Other platforms
/// (desktop tests) send none.
Map<String, String> googleAppRestrictionHeaders({
  required bool isIos,
  required bool isAndroid,
  String? androidCertSha1,
}) {
  if (isIos) return {'X-Ios-Bundle-Identifier': kIosBundleId};
  if (isAndroid) {
    final cert = normalizeAndroidCert(androidCertSha1);
    return {'X-Android-Package': kAndroidPackage, 'X-Android-Cert': ?cert};
  }
  return const {};
}

/// Like [googleAppRestrictionHeaders], reading the Android certificate through
/// [androidCert]. A failing lookup is the same as no certificate.
Future<Map<String, String>> loadGoogleAppRestrictionHeaders(
  PlacesPlatform platform, {
  AndroidCertLookup? androidCert,
}) async {
  String? cert;
  if (platform == PlacesPlatform.android && androidCert != null) {
    try {
      cert = await androidCert();
    } on Object {
      cert = null;
    }
  }
  return googleAppRestrictionHeaders(
    isIos: platform == PlacesPlatform.ios,
    isAndroid: platform == PlacesPlatform.android,
    androidCertSha1: cert,
  );
}
