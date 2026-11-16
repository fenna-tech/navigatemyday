---
name: microsoft-graph
description: Rules and checklists for Microsoft identity platform (Entra ID / MSAL) sign-in and Microsoft Graph API calls (Calendar, Mail, OneDrive, etc.) in this Flutter app. Use when writing, debugging, or verifying any Microsoft integration code or platform config.
---
# Microsoft integration

This project's actual usage (client ID, authority, scopes, and Graph endpoints; one app identity, values supplied via `env/<name>.json`) is in `docs/integrations/microsoft.md`. Read it first. Before relying on any detail here, verify it against current Microsoft docs.

## Packages
- There is no first-party Microsoft Flutter SDK. The common choices are a community wrapper around native MSAL (e.g. `msal_auth`) or `flutter_appauth` against the Microsoft identity platform. The choice is recorded in the integration doc. Do not switch without PM approval.
- Graph is called over REST through our dio client with the bearer token.

## App registration (Entra admin center), one per app identity
- **Public client** app. **Never** embed a client secret in the app.
- Supported account types must match the authority:
  - `https://login.microsoftonline.com/common`: work/school and personal accounts
  - `/organizations`: work/school only
  - `/consumers`: personal only
  - `/<tenant-id>`: single tenant
- Redirect URIs:
  - **iOS:** `msauth.<bundle-id>://auth`
  - **Android:** `msauth://<package-name>/<url-encoded base64 SHA-1 signature hash>`. You need one for **each signing key** (debug, upload, and Play App Signing).

## Platform config checklist
**iOS**
- `CFBundleURLTypes` contains `msauth.<bundle-id>`.
- `LSApplicationQueriesSchemes` contains `msauthv2` and `msauthv3` (for broker / Authenticator).
- Keychain Sharing entitlement includes `com.microsoft.adalcache`.
- Handle the auth callback URL in the app delegate / scene delegate, if the chosen package requires it.

**Android**
- MSAL config JSON (client ID, authority, and the `redirect_uri` matching the signature hash).
- `BrowserTabActivity` in `AndroidManifest.xml`, with an intent filter: scheme `msauth`, host = package name, path = `/<signature hash>`.
- Get the signature hash with: `keytool -exportcert -alias <alias> -keystore <ks> | openssl sha1 -binary | openssl base64`.

## Scopes and consent
- Use delegated permissions only, since this is a mobile app with a signed-in user.
- Always include `offline_access` (for the refresh token) along with `User.Read`, plus feature scopes, requested incrementally (e.g. `Calendars.Read`, `Calendars.ReadWrite`, `Mail.Read`, `Files.Read`).
- Some scopes, and some org policies, require **admin consent**. A user in such a tenant gets a consent error that the user cannot resolve. Map it to a clear "your organization must approve this app" state.
- Some Graph APIs do not support personal Microsoft accounts. Check the API's "Permissions" table for "Delegated (personal Microsoft account)" before designing a feature for both account types.
- Every scope change gets recorded in `docs/integrations/microsoft.md` and flagged to the PM.

## Token handling
- Try silent acquisition first. Fall back to interactive acquisition on `interaction_required`, `consent_required`, or `login_required` (e.g. `AADSTS50076` means MFA is required, and `AADSTS65001` means consent is missing).
- Access tokens last about an hour (the exact time varies). Never cache an expiry assumption; use the `expiresOn` value you receive.
- Do not parse or validate Graph access tokens client-side, because they are opaque to the client.

## Calling Graph
- Base URL: `https://graph.microsoft.com/v1.0`. **Do not use `/beta` in production builds.**
- Use `$select` to request only the fields you need. Use `$top` for page size, and follow `@odata.nextLink` until it is absent.
- Change tracking: use delta queries and store `@odata.deltaLink`. If the delta token is invalid or expired (e.g. `410` / `syncStateNotFound`), do a full resync.
- Calendar: send the `Prefer: outlook.timezone="<IANA or Windows tz>"` header. Event times otherwise come back in UTC. Use `calendarView` with a start and end for expanded recurrences.
- `$batch` takes up to 20 requests per batch. Handle per-request status codes inside the batch response.
- Error handling:
  - `401` (`InvalidAuthenticationToken`): silent re-acquire once, then interactive.
  - `403` (`Authorization_RequestDenied` / `ErrorAccessDenied`): a missing scope or admin consent. Do not retry.
  - `429` and `503`/`504`: **honor `Retry-After`**, then fall back to exponential backoff. Graph throttling is per app, per tenant, and per resource.
  - Log `request-id` and `client-request-id` from responses (not tokens) to help with support cases.

## Testing
- Mock at the repository boundary. Smoke tests use a dedicated test tenant/account. If the project supports both work and personal accounts, test with both.
