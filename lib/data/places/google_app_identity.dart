/// iOS bundle ID and Android package of the app (one identity for every
/// profile). They must match `ios/Runner.xcodeproj` and
/// `android/app/build.gradle.kts`, and the key's application restriction in
/// Google Cloud (`docs/integrations/google-places.md`).
const String kIosBundleId = 'tech.fenna.NavigateMyDay';
const String kAndroidPackage = 'tech.fenna.navigatemyday';

/// The request headers Google uses to check a key's application restriction.
///
/// iOS: `X-Ios-Bundle-Identifier`. Android: `X-Android-Package` and
/// `X-Android-Cert` (the signing certificate's SHA-1 as 40 hex characters
/// without delimiters). [androidCertSha1] is null until it can be read at
/// runtime (it needs a platform plugin; see the integration doc), in which
/// case an Android-restricted key rejects the call.
///
/// Other platforms (desktop tests) send none.
Map<String, String> googleAppRestrictionHeaders({
  required bool isIos,
  required bool isAndroid,
  String? androidCertSha1,
}) {
  if (isIos) return {'X-Ios-Bundle-Identifier': kIosBundleId};
  if (isAndroid) {
    final cert = androidCertSha1?.replaceAll(':', '').toUpperCase();
    return {
      'X-Android-Package': kAndroidPackage,
      if (cert != null && cert.isNotEmpty) 'X-Android-Cert': cert,
    };
  }
  return const {};
}
