> **LEGACY (Gemini). PLANNED, NOT IMPLEMENTED unless confirmed in `docs/app-map.md` or `docs/integrations/*.md`. Code wins.** See `docs/legacy-inventory.md` → "Doc vs code disagreements". Kept in place until its planned rules are extracted into `docs/design/<feature>/spec.md`.

# Technical Architecture & Feature Parity Context (Flutter)

> Context file for future implementation phases. Captures all backend contracts, platform integrations, and persistence rules from `FEATURES.md` so nothing is lost during the Flutter build.

---

## 1. Platform & Bundle Configuration
- **App Name**: `NavigateMyDay`
- **iOS Bundle ID / Android Application ID**: `tech.fenna.NavigateMyDay`
- **Custom URL Schemes**:
  - `navigatemyday://join/<CODE>` (group invite deep link)
  - `navigatemyday://navigate?event=<id>` (widget tap -> immediate Maps launch)
  - `msauth.tech.fenna.NavigateMyDay://auth` (MSAL redirect URI)
- **App Group (iOS)**: `group.co.marcusfan.NavigateMyDay` (or updated to match provisioning for WidgetKit data sharing via `UserDefaults` key `nmd.widget.snapshot.v2`).
- **Background Refresh ID (iOS)**: `com.fenna.NavigateMyDay.refresh` (`BGAppRefreshTask`).

---

## 2. Backend Contract (`fenna.tech`)
- **Base URL**: `https://fenna.tech/api/nmd` (Health: `GET https://fenna.tech/api/health` -> `{"ok": true}`)
- **Required Headers**:
  - `Content-Type: application/json`
  - `X-Device-Id: <device-id>` (8–128 chars, persistent UUID in Keychain; never in JSON body)
  - `Authorization: Bearer <group-token>` (on `/groups/:id*`, stored per-group in Keychain)
  - `Idempotency-Key: <uuid>` (on all queued outbox mutations)
- **Sync & Error Rules**:
  - `401`: Call `POST /groups/restore` once to refresh Keychain tokens and retry.
  - `410` on `POST /sync`: Reset `cursor = null` and perform full resync.
  - Outbox protection: Skip incoming `/sync` rows whose IDs are currently pending in `outbox`.
  - Transient errors (`offline`, `5xx`): Increment `attempts` and pause flush until next sync.
  - Permanent errors (`400`, `403`, `404`, `409`): Drop rejected outbox item, reset `cursor = null`, resync, and show non-blocking notice.

---

## 3. Calendar Providers (One Active `CalendarSource` at a Time)
- **Sync Window**: Today `00:00` local through `+30 days`.
- **Per-Source Selection**: Persist `CalendarChoice { primary, extras }` per source so switching sources preserves prior choices.
- **Providers**:
  1. **Apple Calendar**: Native iOS `EventKit` channel (`EKEventStore`, Full Access check, detect `.writeOnly`, observe `EKEventStoreChanged`). ID format: `apple:<calendarItemIdentifier>:<unixStartTimestamp>`.
  2. **Google Calendar v3**: OAuth scopes `calendar.calendarlist.readonly`, `calendar.events` + ID token for group identity. Daily-reset `nextSyncToken` + `410` full resync. ID: `google:<calendarId>:<eventId>`.
  3. **Microsoft Graph v1.0**: MSAL (`User.Read`, `Calendars.ReadWrite`) + ID token. Delta query `/me/calendars/{id}/calendarView/delta` with `Prefer: outlook.timezone="UTC", odata.maxpagesize=200`. ID: `ms:<eventId>`.
- **Per-Event Travel Override**: Stored locally (`nmd.travelOverrides`) keyed by event ID.

---

## 4. Travel Time, Location & Maps Handoff
- **Location**: Low-power significant location changes + on-demand fix; persist last coordinate (`nmd.lastLocation`); re-estimate only when moved `>= 1,000 m`.
- **ETA Engine**: Native `MKDirections.calculateETA` on iOS (via platform channel) for `driving`, `walking`, `transit` (with `arrivalDate = event.start`), `cycling`.
  - Cache key: `(dest coords or lowercased address, travelMode, ~500m origin grid cell)`.
  - TTL: `10 min` normally, `2 min` if event starts within `30 min`. Max `3` concurrent requests, deduplicate in-flight. Minimum `1` min.
- **Maps Handoff**:
  - Google Maps (`https://www.google.com/maps/dir/?api=1...`, `dir_action=navigate` if `autoStart`, `|`-joined `waypoints` for `openAll`).
  - Apple Maps (`https://maps.apple.com/directions?...`, `start=0` if `!autoStart`, repeated `waypoint` params).
  - CarPlay: `comgooglemaps://` if Google Maps selected & installed, else Apple Maps.
- **TTS Announcement**: `AVSpeechSynthesizer` (via `flutter_tts` or native channel) with 8-second fallback timer before launching Maps.

---

## 5. Persistence & Native iOS Extensions
- **Secure Storage (Keychain)**: `nmd.deviceID`, `nmd.token.<groupID>`, `nmd.msal.accountID` (`kSecAttrAccessibleAfterFirstUnlock`).
- **Local Store**: Atomic JSON (`nmd-store.json`) for `privatePlaces`, `cursor`, `groups`, `groupPlaces`, `groupEvents`, `outbox`, `lastSync` with tolerant decoding and storage recovery UI.
- **Settings**: `SharedPreferences` / `UserDefaults` (`nmd.settings.v1`) covering Navigation, Calendar, Assisted Care, and Appearance settings.
- **iOS Extensions (via Xcode Runner target)**:
  - `NavigateMyDayWidget` (WidgetKit reading `WidgetSnapshot` from App Group).
  - `CarPlaySceneDelegate` (`CPListTemplate`).
  - `AppIntents` (`NextStopIntent`, `NavigateToPlaceIntent`).
  - `UNCalendarNotificationTrigger` (`leave.<eventId>`) + `BGAppRefreshTask` smart wake (`clamp(earliestLeaveBy - 20m, now + 15m, now + 60m)`).
