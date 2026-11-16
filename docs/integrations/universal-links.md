# Universal links / App Links (group invites)

Drafts for the fenna.tech repo (Vercel + Neon), deployed by Marcus, so that `https://fenna.tech/join/<code>` opens the app. No account, scope, or API key is involved in the app; the app side is summarised in section 6.

## 1. Overview
- Invite URL: `https://fenna.tech/join/<CODE>`. Code = 4 to 12 ASCII letters or digits, uppercase. The QR code encodes the same URL.
- iOS needs: the Associated Domains entitlement `applinks:fenna.tech` in the app, plus `/.well-known/apple-app-site-association` on the site (universal links).
- Android needs: an intent filter with `android:autoVerify="true"` in the app, plus `/.well-known/assetlinks.json` on the site (App Links).
- Legacy fallback: `navigatemyday://join/<CODE>` stays registered as an in-app custom scheme. No website file is needed for it. It is also the target of the "Open in app" button on the fallback page.
- iOS app ID: `Q6VDNMF2TC.tech.fenna.navigatemyday`. Android package: `tech.fenna.navigatemyday` (confirmed in `android/app/build.gradle.kts`).

## 2. `/.well-known/apple-app-site-association`
```json
{
  "applinks": {
    "details": [
      {
        "appIDs": ["Q6VDNMF2TC.tech.fenna.navigatemyday"],
        "components": [
          { "/": "/join/*", "comment": "Group invite links" }
        ]
      },
      {
        "appID": "Q6VDNMF2TC.tech.fenna.navigatemyday",
        "paths": ["/join/*"]
      }
    ]
  }
}
```
The second entry (`appID` + `paths`) is the legacy format for older iOS versions.

Serving rules:
- HTTPS only, no redirect (no 301/302 to another host or path).
- No file extension in the URL.
- `Content-Type: application/json`.
- Smaller than 128 KB.
- Apple's CDN caches the file; changes can take up to a day to propagate.
- Optional, dev testing only: Apple's `?mode=developer` bypasses the CDN when the entitlement is `applinks:fenna.tech?mode=developer` (on devices with developer mode). The entitlement shipped in the app is plain `applinks:fenna.tech`.

## 3. `/.well-known/assetlinks.json`
```json
[
  {
    "relation": ["delegate_permission/common.handle_all_urls"],
    "target": {
      "namespace": "android_app",
      "package_name": "tech.fenna.navigatemyday",
      "sha256_cert_fingerprints": [
        "3E:89:63:E9:D7:6C:7F:B2:67:5B:1F:9E:D2:37:7B:86:5D:AE:AF:66:57:74:B8:96:46:A6:C2:4A:D3:CA:CE:6F",
        "<UPLOAD_KEY_SHA256 — TODO Marcus>",
        "<PLAY_APP_SIGNING_SHA256 — TODO Marcus>"
      ]
    }
  }
]
```
- First fingerprint: Android debug signing key.
- The two `<...>` entries are placeholders (JSON has no comments, so they are explained here). The upload key and the Play App Signing key do not exist yet. Replace each with the real SHA-256, or remove the entry, before deploying. An unfilled placeholder must not ship (an invalid fingerprint string breaks nothing but is noise).
- Upload key SHA-256: `keytool -list -v -keystore <upload-keystore.jks> -alias <alias>`.
- Play App Signing SHA-256: Play Console, Setup, App integrity, App signing.

Serving rules: HTTPS, `Content-Type: application/json`, no redirect.

## 4. Vercel notes (suggestion for the fenna.tech repo)
Files live in `public/.well-known/` (Next.js): `apple-app-site-association` (no extension) and `assetlinks.json`. Vercel would serve the extensionless file with a non-JSON type, so set the header in `vercel.json`:
```json
{
  "headers": [
    {
      "source": "/.well-known/apple-app-site-association",
      "headers": [{ "key": "Content-Type", "value": "application/json" }]
    }
  ]
}
```
Make sure no rewrite or redirect (for example trailing slash or www) applies to `/.well-known/*`.

## 5. `/join/[code]` fallback page
Shown when the app is not installed or the link opens in a browser.

Validation: the code must be 4 to 12 ASCII letters or digits (normalise to uppercase). Otherwise show only: "This invite link isn't valid." (generic, no details).

Copy for a valid code:
- Heading: "You're invited to a group"
- Body: "Use this code to join on NavigateMyDay:" followed by the code in large monospace, for example `ABC123`.
- Section "Get NavigateMyDay": buttons "App Store" (`<APP_STORE_URL — TODO>`) and "Google Play" (`<GOOGLE_PLAY_URL — TODO>`).
- Instructions: "Already have the app? Open NavigateMyDay, then Settings, then Groups, then enter the code."
- Button "Open in app" linking to `navigatemyday://join/<CODE>`.

## 6. In-app side (summary, no code here)
- iOS: entitlement `com.apple.developer.associated-domains` = `applinks:fenna.tech`.
- Android: `MainActivity` intent filter with `android:autoVerify="true"`, action VIEW, categories DEFAULT and BROWSABLE, scheme `https`, host `fenna.tech`, `pathPrefix` `/join/`.
- The legacy `navigatemyday` scheme is registered on both platforms.
- Flutter's built-in deep linking is disabled (`FlutterDeepLinkingEnabled` false in Info.plist, `flutter_deeplinking_enabled` false in the manifest) because the `app_links` package handles links.
- Platform file changes need PM approval before they are applied.

## 7. Verification
Site files:
- `curl -sI https://fenna.tech/.well-known/apple-app-site-association` (expect 200, `content-type: application/json`, no redirect).
- Apple CDN copy: `https://app-site-association.cdn-apple.com/a/v1/fenna.tech`.
- Google Digital Asset Links: `https://digitalassetlinks.googleapis.com/v1/statements:list?source.web.site=https://fenna.tech&relation=delegate_permission/common.handle_all_urls`.

iOS: `xcrun simctl openurl booted https://fenna.tech/join/ABC123`.

Android:
- `adb shell pm verify-app-links --re-verify tech.fenna.navigatemyday`
- `adb shell pm get-app-links tech.fenna.navigatemyday` (expect `fenna.tech: verified`)
- `adb shell am start -a android.intent.action.VIEW -d "https://fenna.tech/join/ABC123"`

## 8. Needs Marcus
- [ ] Enable Associated Domains on the App ID in the Apple Developer portal, then regenerate provisioning profiles (automatic signing does this).
- [ ] Deploy both `.well-known` files and the `/join/[code]` fallback page on fenna.tech.
- [ ] Add the upload-key and Play App Signing SHA-256 fingerprints to `assetlinks.json` once they exist, and remove any unfilled placeholders.
- [ ] Fill in the App Store and Google Play URLs on the fallback page.
