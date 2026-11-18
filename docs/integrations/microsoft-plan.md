# Integration plan: Microsoft (MSAL) Android redirect per signing key (B2)

Status: APPROVED (by Marcus, 2026-11-17)
Stack: flutter   Platforms: android (iOS unchanged)

## Purpose
Microsoft calendar sign-in (`MicrosoftCalendarProvider` over `PluginMsalClient`, `msal_auth` 3.5.3) must work on every Android build testers get. Microsoft requires an Android redirect URI of the form `msauth://<package>/<url-encoded base64 SHA-1 of the signing certificate>` for the certificate the running APK is signed with, declared on `BrowserTabActivity` in the manifest and registered in Entra. (MSAL itself checks the redirect against the signature only in broker mode, which is off here (integration-verifier, msal common 24.3.0), so the failure on Play builds is inferred from that requirement, not observed on a device; the per-key redirect is correct with or without the broker.) Today only the debug key's redirect exists. CI (`.github/workflows/android-play.yml`) signs with the upload key and Google Play re-signs with the Play App Signing key, so Play-installed builds (Beta 1, BT2) cannot sign in to Microsoft. This plan adds the upload and Play redirects and picks the right one at runtime. Living record of the integration: `docs/integrations/microsoft.md`.

## Auth
- Flow: unchanged (OAuth 2.0 + PKCE, public client, MSAL single account, broker off, system browser).
- Client ID / authority: unchanged (`MSAL_CLIENT_ID` `6c73dc65-375a-455a-9236-3bfd72391a66`, authority `common`).
- Redirect URIs, Android (package `tech.fenna.navigatemyday`). Hashes are base64 of the SHA-1 bytes recorded in `docs/integrations/google.md` (`echo <hex> | xxd -r -p | base64`):

  | Key | SHA-1 | Signature hash (manifest path, not encoded) | Redirect URI (Entra and Dart, URL-encoded) | Entra |
  |---|---|---|---|---|
  | Debug (`~/.android/debug.keystore`) | `1A:B9:D7:8C:DD:C2:11:B2:58:1D:B7:F3:F7:6C:A1:F5:42:44:B4:E7` | `GrnXjN3CEbJYHbfz92yh9UJEtOc=` | `msauth://tech.fenna.navigatemyday/GrnXjN3CEbJYHbfz92yh9UJEtOc%3D` | registered (2026-11-15) |
  | Upload (CI, `android/key.properties`) | `28:73:64:1D:B0:A1:2A:B4:56:00:99:32:5D:5B:5D:FC:A3:63:43:61` | `KHNkHbChKrRWAJkyXVtd/KNjQ2E=` | `msauth://tech.fenna.navigatemyday/KHNkHbChKrRWAJkyXVtd%2FKNjQ2E%3D` | registered by Marcus (2026-11-17) |
  | Play App Signing | `04:FA:E4:02:30:CB:A9:4F:96:3B:6C:D9:80:72:8D:66:2F:BA:A8:A1` | `BPrkAjDLqU+WO2zZgHKNZi+6qKE=` | `msauth://tech.fenna.navigatemyday/BPrkAjDLqU%2BWO2zZgHKNZi%2B6qKE%3D` | registered by Marcus (2026-11-17) |

  Correction: the BT2-1 report gave the upload hash as `KHNkHbChKrRWAJkzJdW138o2NDY=`; that does not encode the upload SHA-1 above and must not be registered.
  In Entra: App registrations → the app → Authentication → Android platform → add each with package `tech.fenna.navigatemyday` and the signature hash (Entra builds the redirect URI from them). The upload redirect is needed only for APKs installed straight from CI artifacts; Play-installed builds use the Play one.
- Redirect URI, iOS: unchanged.
- Runtime choice of the Android redirect (`msal_auth` takes one redirect URI per `SingleAccountPca.create`):
  - When `PluginMsalClient` first creates its PCA, it reads the APK's signing SHA-1 through the existing `navigatemyday/app_identity` method channel (`MainActivity.signingCertSha1`, Dart side `MethodChannelAndroidCertLookup` in `lib/data/places/`, which already returns a normalized 40-hex SHA-1 or null and returns null off Android).
  - It derives the redirect: `msauth://tech.fenna.navigatemyday/` + `Uri.encodeComponent(base64(sha1 bytes))`. This is MSAL's own formula (`PackageHelper`: SHA-1, base64 NO_WRAP, URL-encoded). It reads `apkContentsSigners[0]` while MSAL reads `signingCertificateHistory[0]` for a single signer; they differ only for a key with a rotation lineage, which none of ours has.
  - Lookup returns null, throws, or gives a non-SHA-1 → the debug redirect (today's behavior).
  - The result is resolved once per PCA (inside `_client()`); a failed PCA creation retries the lookup with it.
  - Rejected alternatives: a build-time `--dart-define` (CI signs with the upload key, Play re-signs afterwards, so the build cannot know the final key); a native Kotlin change (the channel exists).
- Scopes, token storage, refresh, sign-out: unchanged.

## Endpoints and contracts
No Graph or MSAL call changes. Code contract (`lib/data/calendars/microsoft/msal_client.dart`):

| Symbol | Shape | Notes |
|---|---|---|
| `kMsalAndroidDebugRedirectUri` | `const String` (unchanged value) | fallback |
| `kMsalAndroidUploadRedirectUri`, `kMsalAndroidPlayRedirectUri` | `const String`, values from the table | documentation and tests |
| `msalAndroidRedirectUri(String? certSha1)` | pure top-level function → `String` | accepts hex with or without colons, any case (normalize with `normalizeAndroidCert`); invalid or null → debug URI |
| `PluginMsalClient({clientId, tenant, String? androidRedirectUri, AndroidCertLookup? androidCert})` | `androidRedirectUri` set → used as-is (no lookup); otherwise resolved from `androidCert` (default `MethodChannelAndroidCertLookup().call`) | |
| `PluginMsalClient.resolveAndroidRedirectUri()` | `Future<String>` | `@visibleForTesting`; what `_client()` passes to `AndroidConfig.redirectUri`; a throwing lookup → debug URI |

`calendar_live_overrides.dart` keeps `PluginMsalClient()` (defaults do the lookup); change it only if the wiring needs it.

## Errors, limits and retries
- A signing key with no declared/registered redirect still fails at PCA creation or sign-in with MSAL's configuration error, mapped by `mapMsalException` as today. No new error kinds.
- No network calls added; the lookup is one method-channel call per PCA.

## Configuration and secrets
| Value | Where it lives | Secret? |
|---|---|---|
| Android signature hashes | `android/app/src/main/AndroidManifest.xml` `BrowserTabActivity` intent filter: one `<data android:scheme="msauth" android:host="tech.fenna.navigatemyday" android:path="/<hash>"/>` per key (three); comment corrected (release builds are signed with the upload key, Play re-signs) | no |
| Redirect URIs | Entra app registration (Marcus); constants in `msal_client.dart` | no |
| `assets/msal/android_options.json` | unchanged (holds no redirect) | no |

No keystore, `key.properties`, CI workflow, bundle ID or client ID changes.

## Data handling
The signing SHA-1 is public certificate data; it is not logged or stored. Nothing else changes.

## Verification checklist (integration-verifier runs every item)
- [ ] Each hash in the manifest equals `base64(SHA-1 bytes)` of the matching SHA-1 in `docs/integrations/google.md` → evidence: `echo <hex> | xxd -r -p | base64` for all three
- [ ] Manifest has three `msauth` `data` paths (debug, upload, Play), all with host `tech.fenna.navigatemyday`; the comment no longer says the debug key signs release builds → evidence: `AndroidManifest.xml`
- [ ] `msalAndroidRedirectUri` returns the three table URIs for the three SHA-1s and the debug URI for null / malformed input; the URL-encoded form matches the Entra form (`/` → `%2F`, `+` → `%2B`, `=` → `%3D`) → evidence: tests
- [ ] `PluginMsalClient` passes the resolved URI to `AndroidConfig.redirectUri`; an explicit `androidRedirectUri` skips the lookup; a throwing lookup falls back to debug → evidence: code + tests
- [ ] iOS config (`AppleConfig`, `Info.plist`) untouched → evidence: `git diff main -- ios/ lib/` shows no iOS change
- [ ] `docs/integrations/microsoft.md` lists all three Android redirects with their Entra status and how the app chooses one; no "debug key signs release builds" claim remains → evidence: grep
- [x] Console item (Marcus): both new redirects added in Entra under the Android platform → evidence: Marcus confirmed 2026-11-17 (`docs/tasks.md` B2)
- [ ] Release build compiles: `flutter build appbundle --dart-define-from-file=env/prod.json` (or `env/dev.json` if prod is missing locally)
- [ ] Smoke test (device, in Beta 1 tester notes, not blocking the PR): Play-installed build → connect Microsoft → calendars load → disconnect; debug build still connects
- [ ] No secrets in repo: `git grep -nIE "client_secret|api[_-]?key|BEGIN PRIVATE KEY"`

## Slices
1. **B2-1** test-writer: failing tests `test/data/calendars/microsoft/msal_android_redirect_test.dart` for `msalAndroidRedirectUri` (three keys, colon and lowercase input, null/malformed → debug) and `PluginMsalClient.resolveAndroidRedirectUri` (lookup result used, explicit override skips lookup, throwing/null lookup → debug).
2. **B2-2** api-integrator (effort high): `msal_client.dart` (contract above), `AndroidManifest.xml` (three paths, comment), `calendar_live_overrides.dart` (only if needed), `docs/integrations/microsoft.md` (registration table, platform config, "to verify" item 1).
3. **B2-3** docs-writer: CHANGELOG `Fixed` entry.

## Open decisions
None. Approved by Marcus 2026-11-17; both new Entra redirects added the same day.
