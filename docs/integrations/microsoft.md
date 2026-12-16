# Microsoft Calendar (Outlook)

Users can connect one Microsoft account, work, school or personal, to read their calendars and create, edit or delete events. The code is in `lib/data/calendars/microsoft/`.

## Packages
- Sign-in: `msal_auth` 3.x (native MSAL, `SingleAccountPca`). It needs iOS 16 or later. MSAL keeps the tokens (Keychain group `com.microsoft.adalcache` on iOS, encrypted storage on Android). The app stores no tokens and logs nothing about them.
- Graph calls: REST over dio through `createProviderDio` (`lib/data/http/provider_dio.dart`). Errors go through `mapProviderError`.
- Files: `msal_client.dart` (`MsalClient` interface and `PluginMsalClient`), `microsoft_calendar_provider.dart`, `graph_event_mapper.dart`, `ms_event_id.dart`. Tests use `lib/data/fakes/fake_msal_client.dart`.
- The broker (Authenticator app) is off. Sign-in opens the browser.

## Configuration
- `MSAL_CLIENT_ID` and `MSAL_TENANT_ID` come from `env/<name>.json` at build time. An empty tenant means `common`, so any work, school or personal account can sign in. When the client ID is empty, Settings shows Microsoft as not set up.
- iOS: the `msauth.$(PRODUCT_BUNDLE_IDENTIFIER)` URL type and the `msauthv2` / `msauthv3` query schemes in `Info.plist`, plus the keychain group in `Runner.entitlements`.
- Android: `BrowserTabActivity` in `AndroidManifest.xml`, with one redirect path per signing key (debug, upload and Play App Signing). `assets/msal/android_options.json` holds the account mode, the authority and the broker setting, but no client ID.
- Android picks its redirect URI at run time from the APK's signing certificate (`msalAndroidRedirectUri`), because CI signs with the upload key and Google Play re-signs. A new signing key needs a new `data` element in the manifest and a matching redirect URI in the Entra app registration. The hash is `echo <sha1 hex> | xxd -r -p | base64`.

## Scopes
| Scope | Why |
|---|---|
| `User.Read` | Account label |
| `Calendars.ReadWrite` | Read calendars and events, and create, edit or delete events |

MSAL adds `openid`, `profile` and `offline_access`. Scopes are defined in `kMicrosoftCalendarScopes`. Don't change them without the owner's approval.

Some organizations block user consent. MSAL errors `AADSTS65001`, `AADSTS90094` and `AADSTS90095` map to `forbidden` with `serverCode: admin_consent_required`, which the user can't fix by reconnecting. A sign-in that grants fewer scopes than requested maps to `serverCode: declined_scope`, and the account then needs to reconnect.

## Graph calls
Base URL `https://graph.microsoft.com/v1.0/`. Paging and delta links are followed only on that host, up to 100 pages per call.

| Call | Endpoint | Notes |
|---|---|---|
| Calendar list | `GET me/calendars?$select=id,name,hexColor,canEdit` | Writable means `canEdit`. A missing or bad `hexColor` becomes grey |
| Events | `GET me/calendars/{id}/calendarView/delta` | Sends `Prefer: outlook.timezone="UTC"`. The final `@odata.deltaLink` is the sync token. `@removed` or `isCancelled` removes the event. A 410, or a 400 while holding a token, triggers one full refetch |
| Create | `POST me/calendars/{id}/events` | Sends `subject`, `isAllDay`, `start`, `end` and `location`. Never `body` |
| Edit | `PATCH me/events/{id}` | Same fields. An empty location clears it. Moving an event to another calendar isn't supported |
| Delete | `DELETE me/events/{id}` | 404 and 410 count as success |

GET and DELETE retry on 429 and 502 to 504, and honour `Retry-After`. POST and PATCH never retry. After a 401 the provider makes one more silent token call. `msal_auth` can't force a refresh, so if the token doesn't change, the account needs to reconnect. Event bodies are never read or written.

## Time
- Event times arrive as UTC without an offset and are read as UTC.
- All-day events keep their date when Graph returns 00:00. Graph can convert an all-day midnight to the preferred zone (UTC), so any other time is moved to the device's zone and rounded to the nearest midnight. Graph's end is exclusive.
- All-day writes send midnight in the device's time zone (`flutter_timezone`, `UTC` as a fallback). Timed writes send UTC.
- The fetch window is today 00:00 to 31 days later, local time. Delta links reset daily.

## Disconnect
MSAL's sign-out clears the account and tokens on the device. The grant at Microsoft isn't revoked. The cached events are cleared even if sign-out fails. See [calendar-sync.md](calendar-sync.md).

## Check on a device
1. Sign in with a personal account and a work or school account, on iOS and Android. On Android, try a debug build and a build installed from Google Play.
2. The per-calendar delta path returns a delta link, and the next sync works with it.
3. All-day events created in different time zones show on the right day. Create and edit one in the app and check it in Outlook.
4. Editing one occurrence of a recurring event changes only that occurrence. An event with a long or HTML body keeps its body.
5. Offline on iOS reads as offline, a revoked session as needs reauth, and a tenant that blocks consent as `admin_consent_required`.
