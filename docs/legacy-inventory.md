# Legacy migration summary (former Gemini code)

Status: the migration of the Gemini-era code is complete (M1-M8, PRs #4-#17; queue in `docs/tasks.md`). Three small leftovers remain, tracked in M15. The per-file inventory this file used to hold is in git history. Code wins over docs; specs in `docs/design/<feature>/spec.md` are the contract.

## Migrated features

| Feature | Spec (behavior rules) | Status | Task |
|---|---|---|---|
| Env config and runtime profiles | `AGENTS.md` (Build config); `env/*.example.json` | MIGRATED | M1 |
| Events | `docs/design/events/spec.md` (R1-R43) | MIGRATED | M2 |
| Groups data layer | `docs/design/groups/spec.md` (G-R1-G-R55); contract `docs/integrations/nmd-backend.md` | MIGRATED | M3 |
| Home (Next Up) | `docs/design/home/spec.md` (H-R1-H-R36) | MIGRATED | M4 |
| Theme tokens and l10n foundation | `docs/design/theme/spec.md`, `tokens.md` | MIGRATED | M5 |
| Places | `docs/design/places/spec.md` (P-R1-P-R58) | MIGRATED | M6 |
| Settings and onboarding | `docs/design/settings/spec.md` (S-R1-S-R44) | MIGRATED | M7 |
| Assisted Care | `docs/design/assisted-care/spec.md` (AC-R1-AC-R40) | MIGRATED | M8 |
| `lib/main.dart` (root, Riverpod scope) | none | MIGRATED | M2-M8 |

## How migration was verified

Each spec's behavior rules are pinned by one test per rule in `test/features/<feature>/<feature>_rules_test.dart`, named `R<n>: <rule>`. Verification per task: rule tests, `flutter analyze`, and one PR per M-task (#4-#17).

## Remaining (tracked in M15)

- `lib/app/app_shell.dart`: tab labels (`Next Up`, `Events`, `Places`, `Settings`) and the bottom bar height are literals, not l10n or tokens.
- `lib/features/events/events_strings.dart`, `lib/features/home/home_strings.dart`, `lib/features/groups/group_strings.dart`: each still has `TODO(M5)` to move the strings into `lib/l10n/app_en.arb`.
- `lib/core/config/app_env.dart`: `hasGoogleCredentials` and `hasMicrosoftCredentials` have no reader (the credentials banner is gone; `docs/design/settings/spec.md` S-R26). The other keys with no reader in `lib/` (`googleMapsApiKey`, `googleIosClientId`, `googleWebClientId`, `msalClientId`, `msalTenantId`) are also dead.

## Planned, not built

These are unbuilt plans from the former Gemini docs. `storyboard-v1.md` is deleted (history keeps it); `technical-architecture.md` stays in place until PR #18 lands and is then removed. Nothing here is a commitment until a feature spec adopts it.

- Storage recovery (storyboard S16): offer `Reset Local Data` if local storage fails to load, keeping the device ID so groups can be restored via `/groups/restore`. Likely not applicable (the app uses drift, not a JSON store); dropped unless Marcus wants it.
- iOS surfaces (S17): home-screen widget `NavigateMyDayNextUp` (dropped, see `docs/tasks.md`); CarPlay list (Next Event and Places, filtered by Assisted Care); Siri / App Intents `NextStopIntent` ("Next stop") and `NavigateToPlaceIntent` ("Take me to <place>").
- Deep links: `navigatemyday://join/<CODE>` (group invite) and `navigatemyday://navigate?event=<id>`. MSAL redirect `msauth.tech.fenna.NavigateMyDay://auth` on iOS (Android would use `msauth://tech.fenna.navigatemyday/<hash>`). No URL types or intent filters are registered.
- iOS native plans: App Group `group.co.marcusfan.NavigateMyDay`; UserDefaults key `nmd.widget.snapshot.v2`; background refresh id `com.fenna.NavigateMyDay.refresh`; wake time `clamp(earliestLeaveBy - 20m, now + 15m, now + 60m)`; notification id `leave.<eventId>`.
- ETA engine: `MKDirections.calculateETA` via a platform channel. Cache key (destination coordinates or lowercased address, travel mode, ~500 m origin grid cell); TTL 10 min, or 2 min if the event starts within 30 min; max 3 concurrent with in-flight de-duplication; minimum 1 min; re-estimate only if moved >= 1,000 m (`nmd.lastLocation`); spoken directions via `AVSpeechSynthesizer` with an 8 s fallback before launching Maps. Today non-demo builds show no ETA (events R43).
- Calendar providers (only if PR #18 does not already hold them): sync window today 00:00 local through +30 days; `CalendarChoice { primary, extras }` per source; id formats `apple:<calendarItemIdentifier>:<unixStartTimestamp>`, `google:<calendarId>:<eventId>`, `ms:<eventId>`; Google `nextSyncToken` reset daily with a full resync on 410; Microsoft delta `/me/calendars/{id}/calendarView/delta` with `Prefer: outlook.timezone="UTC", odata.maxpagesize=200`.
- Outbox (not built): skip incoming `/sync` rows whose ids are pending in the outbox; transient errors increment `attempts`; permanent 400/403/404/409 drop the item, reset the cursor, resync and show a notice.
- Settings extras (S12): Privacy Policy and Terms of Service rows, Device Name row, Siri integration row.
