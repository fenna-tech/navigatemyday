# Invite links (universal links and App Links)

A group invite is `https://fenna.tech/join/<CODE>`, where the code is 4 to 12 uppercase letters or digits. The QR code holds the same URL. Opening it on a phone with the app installed opens the join flow. App code: `lib/data/links/join_link.dart`.

## App side
- iOS: the Associated Domains entitlement `applinks:fenna.tech`.
- Android: a `MainActivity` intent filter with `android:autoVerify="true"`, action VIEW, categories DEFAULT and BROWSABLE, scheme `https`, host `fenna.tech`, path prefix `/join/`.
- The older `navigatemyday://join/<CODE>` scheme is still registered on both platforms. The website's fallback page uses it for its "Open in app" button.
- Flutter's built-in deep linking is off (`FlutterDeepLinkingEnabled` in `Info.plist`, `flutter_deeplinking_enabled` in the manifest) because the `app_links` package handles links.

## Website side
The fenna.tech site (fenna repo) serves `/.well-known/apple-app-site-association` and `/.well-known/assetlinks.json` from the apex host with no redirect, plus a `/join/[code]` fallback page for people without the app. Every signing key that ships on Android (debug, upload, Play App Signing) needs its SHA-256 fingerprint in `assetlinks.json`.

## Checking it
Site files:
- `curl -sI https://fenna.tech/.well-known/apple-app-site-association` should return 200, `application/json`, no redirect.
- Apple's CDN copy: `https://app-site-association.cdn-apple.com/a/v1/fenna.tech`
- Google's check: `https://digitalassetlinks.googleapis.com/v1/statements:list?source.web.site=https://fenna.tech&relation=delegate_permission/common.handle_all_urls`

iOS simulator:

```bash
xcrun simctl openurl booted https://fenna.tech/join/ABC123
```

Android:

```bash
adb shell pm verify-app-links --re-verify tech.fenna.navigatemyday
adb shell pm get-app-links tech.fenna.navigatemyday
adb shell am start -a android.intent.action.VIEW -d "https://fenna.tech/join/ABC123"
```

`get-app-links` should show `fenna.tech: verified`.
