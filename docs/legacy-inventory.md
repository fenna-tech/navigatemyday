# Legacy migration summary (former Gemini code)

Status: the migration of the Gemini-era code is complete (M1-M8, PRs #4-#17; queue in `docs/tasks.md`). The leftovers were finished in M15. The per-file inventory this file used to hold is in git history. Code wins over docs; specs in `docs/design/<feature>/spec.md` are the contract.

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

## Remaining

None. M15 finished the leftovers: app shell tab labels and bar metrics use l10n and tokens; the three `*_strings.dart` files moved into `lib/l10n/app_en.arb` (`groupFailureMessage` for group errors); unused `AppEnv.googleMapsApiKey` removed (the credential getters were already gone; every other key has a reader).

## Planned, not built

Unbuilt plans carried from the former Gemini architecture and storyboard docs (both removed; git history keeps them). Nothing here is a commitment until a feature spec adopts it. Items with an ID are queued in `docs/tasks.md`; the rest have no task.

- **Storage recovery** (storyboard S16): offer `Reset Local Data` if local storage fails to load, keeping the device ID so groups can be restored via `/groups/restore`. Likely not applicable (the app uses drift, not a JSON store); dropped unless Marcus wants it.
- **Siri and App Intents** (storyboard S17): `NextStopIntent` and `NavigateToPlaceIntent`. MIGRATED in **M9** ("Next stop in My Day", "Go to <place> with My Day"; iOS 18+ only; `ios/Runner/AppIntents/`).
- **CarPlay list** (Next Event and Places, filtered by Assisted Care): MIGRATED in **M10** (`ios/Runner/CarPlay/`; Upcoming ≤3 + Places, follows Assisted Care). The maps hand-off there also needs `comgooglemaps://` when Google Maps is selected and installed.
- **Home-screen widget** `NavigateMyDayNextUp` (up to 8 stops from a `WidgetSnapshot`): Dropped (Marcus, 2026-11-15).
- **Deep links**: `navigatemyday://join/<CODE>` (group invite) is replaced by the universal and App Link `https://fenna.tech/join/<code>` in **M11** (M11-3 keeps the legacy scheme as a fallback). `navigatemyday://navigate?event=<id>` (widget tap, immediate Maps launch) is dropped with the widget (Marcus, 2026-11-15). MSAL redirect is `msauth.tech.fenna.navigatemyday://auth` (iOS) / `msauth://tech.fenna.navigatemyday/GrnXjN3CEbJYHbfz92yh9UJEtOc%3D` (Android), built in C1.
- **iOS native plans**:
  - App Group and the `nmd.widget.snapshot.v2` UserDefaults key: replaced in **M9-3** by `UserDefaults.standard` key `nmd.siri.snapshot` in the Runner target (no App Group; channel `nmd/siri`, contract in `docs/integrations/siri.md`).
  - Background refresh (`BGAppRefreshTask`): MIGRATED in **M14-4** as `workmanager` periodic task `tech.fenna.navigatemyday.refresh`, every 30 min (Android WorkManager too; `docs/integrations/background-refresh.md`).
  - Leave-by reminders: MIGRATED in **M14** (`lib/data/reminders/`; fire at leave-by minus a 5/10/15/20/30 min lead; notification id is a hash of the event id, payload `v1|<startsAtMs>|<eventId>`). The legacy wake-time clamp (`earliestLeaveBy - 20m`) was not carried over: the refresh runs on a fixed 30 min cadence.
- **ETA engine**: MIGRATED in **M13** (MapKit on iOS; OpenRouteService behind a proxy on Android; the 10 min / 2 min-within-30-min cache, ~500 m origin cell, single-flight and max 3 concurrent carry over). Still unplanned: minimum 1 min, and re-estimating only when the user moved >= 1,000 m. Spoken directions before the maps app opens (`AVSpeechSynthesizer`, 8 s fallback): MIGRATED in **M12** (`flutter_tts` in the app, `CarPlayAnnouncer` in CarPlay, Siri dialog; 8 s fallback kept).
- **Outbox** (not built): skip incoming `/sync` rows whose ids are pending in the outbox; transient errors (`offline`, 5xx) increment `attempts`; permanent 400/403/404/409 drop the item, reset the cursor, resync and show a notice. No task.
- **Identity on create and join** (`provider` + `idToken` as an alternative to `deviceName`): not built. The groups spec uses `deviceName` (see Device Name below).
- **Per-event travel override** (`nmd.travelOverrides`, keyed by event id): no task.
- **Route all** (`openAll` waypoints): dropped. Home spec H-R25 and H-R27 decide no multi-stop route.
- **Auto-start navigation** (`dir_action=navigate` / `start=0`): MIGRATED in **B11** (2026-11-18) from legacy `MapsHandoff.swift`, as the Settings → Navigation "Auto-start navigation" switch (default off for new and existing users). Google gets `dir_action=navigate` when on; the Apple unified URL gets `start=0` when off; the Apple legacy `daddr` URL (iOS below 18.4) always previews; Siri and CarPlay follow the setting except the `comgooglemaps://` URL. Spec: `docs/design/settings/spec.md` S-R45..S-R50.
- **Settings extras** (storyboard S12): Privacy Policy and Terms of Service rows, no task. Device Name row, no task: create and join send a platform default `deviceName`; editing it is deferred (groups spec decisions log). Siri integration row: behavior in **M9**; the row itself has no task.
