# Google Calendar

Users can connect one Google account to read their calendars and create, edit or delete events. The code is in `lib/data/calendars/google/`.

## Packages
- Sign-in: `google_sign_in` 7.x. The plugin keeps the session (Keychain on iOS, Credential Manager on Android). The app never stores or logs a Google token.
- API calls: REST over dio through `createProviderDio` (`lib/data/http/provider_dio.dart`). There's no `googleapis` package. Errors go through `mapProviderError`.
- The plugin sits behind the `GoogleAuth` interface (`PluginGoogleAuth`). Tests use `lib/data/fakes/fake_google_auth.dart`.

## Configuration
Client IDs come from `env/<name>.json` at build time (`GOOGLE_IOS_CLIENT_ID`, `GOOGLE_WEB_CLIENT_ID`). `env/<name>.example.json` lists the keys. iOS also needs `GIDClientID`, `GIDServerClientID` and the reversed client ID URL scheme in `ios/Runner/Info.plist`. Android needs no manifest entry, but each signing key needs its own Android OAuth client with that key's SHA-1: debug, upload, and both Play App Signing keys (classical and post-quantum).

The Google Cloud project is `navigatemyday-app` (since December 2026). The server accepts ID tokens for the iOS and web client IDs (fenna.tech `GOOGLE_CLIENT_IDS`). A package and SHA-1 pair can belong to only one Google Cloud project, so moving projects means deleting the old Android clients first.

When the client ID for the platform is empty, `GoogleAuth.isConfigured` is false and Settings shows Google as not set up.

## Scopes
| Scope | Why |
|---|---|
| `calendar.events` | Read events and create, edit or delete them |
| `calendar.calendarlist.readonly` | Read the list of calendars (name, colour, access role) |

Both are requested together when the user connects Google in Settings. The SDK adds `openid`, `email` and `profile`, and the email is used as the account label. Scopes are defined in `kGoogleCalendarScopes` (`google_auth.dart`).

**Don't add, remove or change a scope without the owner's approval.** A scope change can reset Google's app verification.

## Google API Services User Data Policy (Limited Use)
- Calendar data is used only to show the user's day in the app. It isn't sold, shared or sent to third parties or AI services.
- Calendar data is never logged. Event notes (`description`) are never requested.
- Synced events are cached on the device only, for the fetch window below, and the cache is cleared when the account is disconnected.
- Use test Google accounts and calendars for development and testing.

## Calendar API calls
Base URL `https://www.googleapis.com/calendar/v3/`, with a bearer token from `google_sign_in`.

| Call | Endpoint | Notes |
|---|---|---|
| Calendar list | `GET users/me/calendarList` | Follows `nextPageToken`. Skips deleted and hidden calendars. A calendar is writable when `accessRole` is owner or writer |
| Events, full | `GET calendars/{id}/events?singleEvents=true&showDeleted=true&timeMin&timeMax` | Returns a `nextSyncToken` on the last page |
| Events, incremental | Same, with `syncToken` instead of the time range | Cancelled events are removed. A 410 triggers one full refetch |
| Create | `POST calendars/{id}/events` | Sends `summary`, `location`, `start`, `end` only |
| Edit | `PATCH calendars/{id}/events/{eventId}` | Edits one occurrence. Moving an event to another calendar isn't supported |
| Delete | `DELETE calendars/{id}/events/{eventId}` | 404 and 410 count as success |

The fetch window is today 00:00 to 31 days later, local time, sent as UTC.

## Behaviour
- **IDs:** `CalendarEvent.id` is `google:<calendarId>:<eventId>`. Calendar IDs are percent-encoded because they can contain `#` and `@`.
- **Time:** timed events are UTC instants and must carry an offset. All-day events use the `date` field with an exclusive end, as Google sends them. Items with a missing or bad start or end are skipped.
- **Read-only calendars** (such as holidays) are refused before any request, and the UI hides edit and delete for them.
- **Retries:** GET and DELETE retry with backoff on connection errors, 429, 502 to 504 and rate-limit 403s, and honour `Retry-After`. POST and PATCH never retry.
- **401:** one silent token refresh and one retry, then the account needs to reconnect.
- **Errors:** `mapGoogleAuthError` sorts plugin errors into cancelled, not configured, offline, needs reauth or unknown. Only clear evidence that the grant is gone counts as needs reauth, so a flaky network never asks the user to reconnect.
- **Disconnect:** `disconnect()` asks Google to revoke the grant, then `signOut()` clears the session. Both are best effort, and the local cache is cleared either way.

Which calendars are synced, and how failures and writes are handled across providers, is in [calendar-sync.md](calendar-sync.md).

## Check on a device
These parts can't be unit tested:
- Connecting shows one consent screen for both scopes. Unticking a scope leaves the account not connected.
- The account comes back after an app restart. Offline, it reads as offline, not signed out.
- Airplane mode or a broken connection during a token refresh reads as offline, never needs reauth.
- Revoking access at myaccount.google.com makes the next call read as needs reauth.
- A holiday calendar lists its events and refuses writes.

Address autocomplete uses a separate API key: [google-places.md](google-places.md).
