---
name: google-apis
description: Rules and checklists for Google Sign-In, OAuth scopes, and Google APIs (Calendar, Drive, Places, etc.) in this Flutter app. Use when writing, debugging, or verifying any Google integration code or platform config.
---
# Google integration

This project's actual usage (scopes, client IDs for the single app identity, values supplied via `env/<name>.json`, APIs called) is in `docs/integrations/google.md`. Read it first. This skill holds the general rules. Before relying on any API detail, verify it against the current package changelog or Google's docs.

## Packages
- `google_sign_in` (v7+): authentication and authorization are separate steps.
  - `GoogleSignIn.instance.initialize(clientId: ..., serverClientId: ...)` is called once at startup.
  - `authenticate()` handles identity (interactive sign-in). `attemptLightweightAuthentication()` handles silent or one-tap restore.
  - Scopes go through `authorizationClient.authorizationForScopes(scopes)` (silent check) and `authorizeScopes(scopes)` (interactive, which must come from a user gesture).
  - A server auth code, if our backend needs offline access, comes from `authorizationClient.authorizeServer(scopes)`.
- `googleapis` with `extension_google_sign_in_as_googleapis_auth` gives typed REST clients. Alternatively, call REST through our dio client with the bearer token.
- Firebase (`google-services.json` / `GoogleService-Info.plist`) is only relevant if the project uses Firebase Auth. Do not mix the two setups by accident.

## Platform config checklist (one app identity; per signing key)
**Android**
- An OAuth client of type *Android* in the Cloud console for each package name.
- SHA-1 fingerprints registered for **debug**, the **upload key**, and the **Play App Signing key**. That is three distinct fingerprints. A missing Play signing SHA-1 is the classic "works locally, fails from Play" bug.
- `serverClientId` = the **Web** client ID. Android needs it for ID tokens and server auth codes.
- Get fingerprints with `./gradlew signingReport`. For the Play signing key, use Play Console → App integrity.

**iOS**
- An OAuth client of type *iOS* for each bundle ID.
- Info.plist: `GIDClientID`, and `CFBundleURLTypes` containing the **reversed client ID** (`com.googleusercontent.apps.<id>`). `GIDServerClientID` is optional and is needed only for a server auth code.

**API keys (Places, Maps, etc.)**
- Keys shipped in the app are extractable. Always restrict them: an Android app restriction (package + SHA-1), an iOS restriction (bundle ID), plus API restrictions limited to the APIs we use.
- Prefer to proxy billable calls through our backend when cost or abuse matters.

## OAuth consent and scopes
- Request scopes **incrementally, at the point of use**, never all at sign-in.
- Classification determines review:
  - **Non-sensitive:** `openid`, `email`, `profile`, and `drive.file`. `drive.file` is preferred over full Drive.
  - **Sensitive** (Google verification required for production): e.g. Calendar scopes (`calendar.readonly`, `calendar.events`).
  - **Restricted** (verification plus an annual security assessment): e.g. full `drive`, and most Gmail scopes. Avoid them unless essential.
- Consent screen in **Testing** status: limited to 100 test users, and refresh tokens for external users expire after about 7 days. Beta testers hitting re-auth weekly is this, not a bug.
- Every scope change gets recorded in `docs/integrations/google.md` and flagged to the PM, because it may require re-verification.

## Calling APIs
- Calendar sync: use `syncToken` for incremental sync. **410 Gone** means the token is invalid, so do a full resync. Use `singleEvents=true` with `orderBy=startTime` for expanded recurrences. Handle `timeZone` explicitly, and never assume the device timezone.
- Pagination: follow `nextPageToken` until it is absent.
- Ask for only the fields you need (`fields=` for REST, or the `X-Goog-FieldMask` header for Places API (New), where it is required and drives billing).
- Error handling:
  - `401`: refresh or re-authorize once, then surface re-auth.
  - `403` with `rateLimitExceeded`/`userRateLimitExceeded`, or `429`: exponential backoff with jitter.
  - `403` with `insufficientPermissions`: the scope is missing, so trigger `authorizeScopes`. Do not retry.
  - `5xx`: backoff.
- Revoked access: if the user revokes access in their Google account, the next call fails auth. Map that to a "reconnect Google" state, not a generic error.

## Testing
- Mock at the repository boundary. Smoke tests in `integration_test/providers/` use dedicated test accounts that are added as consent-screen test users.
