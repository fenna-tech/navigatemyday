# Tasks

The task queue, worked one task per session with `/task <ID>` or `/next` (see `.claude/skills/task/SKILL.md`). Beta releases (`BT` series) have their own queue in `docs/beta-tasks.md`. M1–M8 were the legacy migrations (history kept below); M9 onward bring the Flutter app to parity with the legacy Swift app's features (middleware only, never its UI) before the UI redesign.

**Status values:** `TODO` → `IN PROGRESS` → `PR OPEN` → `DONE` (merged into `main`), or `BLOCKED` (with the reason).
**Eligible for `/next`:** `TODO`, every dependency `DONE`, and every listed decision answered. Never stack on an unmerged branch.
**Who updates this file:** only the PM, on the task's own branch, so each status change ships with the task's PR. Agents report; the PM ticks subtask boxes (see below).

## Subtasks (M9 onward)

Each task is split into subtasks `M<n>-<k>`:

```
- [ ] **M9-1** <what> · agent: <agent> · files: <paths> · depends on: <subtask IDs or —>
      Done: <one line: what the agent did> (<commit SHA>)
```

- Every agent commits its own files (`Commit: yes`, explicit paths, its own `Co-Authored-By` trailer), also in a parallel batch (retrying `index.lock`), and never edits `docs/tasks.md`. It reports its changed files, a one-line Done note and its commit SHA; the PM then ticks the box and fills in **Done:**. (Before the techne structure, a solo agent ticked its own box and the PM committed parallel batches; entries above follow that older rule.)
- `/task` runs every subtask whose dependencies are ticked and whose **files** don't overlap another running subtask **in parallel**, one subagent each; the rest wait. Shared files (`pubspec.yaml`, `ios/Runner/Info.plist`, `ios/Runner.xcodeproj/project.pbxproj`, `android/app/src/main/AndroidManifest.xml`, `lib/l10n/app_en.arb`, `build.yaml`) are never edited by two running subtasks at once.
- Review, `tester`, `integration-verifier` and the PR stay once per task, after its subtasks, as the last subtasks.

## G0: Conventions gate (before any migration)

Every row of CLAUDE.md → "Current vs target" is `TARGET? ask Marcus`. A task may not start until the rows it lists under **Decides** have a decision recorded in that table.

## Queue

| ID | Task | Branch | Depends on | Status |
|---|---|---|---|---|
| M1 | Flavors and env config (revised: single app identity) | `misc/flavors-and-env` | G0 rows | DONE |
| M2 | Events migration | `feature/events-migration` | M1 | DONE |
| M3 | Groups data layer | `feature/groups-data-layer` | M1 | DONE |
| M4 | Home (Next Up) migration | `feature/home-migration` | M2 | DONE |
| M5 | Theme tokens and l10n foundation | `misc/theme-tokens-l10n` | G0 rows | DONE |
| M6 | Places migration | `feature/places-migration` | M1, M5 | DONE |
| M7 | Settings and onboarding migration | `feature/settings-onboarding-migration` | M1, M5 | DONE |
| M8 | Assisted Care migration | `feature/assisted-care-migration` | M4, M6, M3 | DONE |
| C1 | Calendar integration (Google, Microsoft, Apple) | `feature/calendar-integration` | M2, M7 | DONE |
| M9 | Siri and Shortcuts ("My Day") | `feature/siri-shortcuts` | C1 | DONE |
| M10 | CarPlay (Driving Task) | `feature/carplay` | C1, M9 | DONE |
| M11 | Join flow (QR, share sheet, universal links) | `feature/join-flow` | M3 | DONE |
| M12 | Announce destination | `feature/announce-destination` | M9 | DONE |
| M13 | Live travel times (ETA) | `feature/live-eta` | C1 | DONE |
| M14 | Leave-by reminders and real OS permissions | `feature/leave-by-reminders` | M13 | DONE |
| M15 | Leftover l10n/token debt | `misc/l10n-token-debt` | — | DONE |
| D1 | Redesign storyboard: navigation without a bar, earth-tone themes, branding | `feature/redesign-storyboard` | M15 | DONE |
| R0 | v2 specs: behavior rules, a11y audit, feasibility | `feature/redesign-specs` | D1 | DONE |
| R1 | Theme foundation: Earth + 3 schemes, type scale, scheme setting | `feature/redesign-theme` | R0 | DONE |
| R2 | Phosphor icons + shared v2 component library | `feature/redesign-components` | R1 | DONE |
| R3 | App shell: auto-hiding floating pill, Places/Home/Events, Settings via gear | `feature/redesign-shell` | R2 | DONE |
| R4 | Home v2: header, pinned place pills (R4-2, folded back in after R5), hero, later today, loading states | `feature/redesign-home` | R3, R5 | DONE |
| R5 | Places v2: icon + pinning model, editor, pin/unpin, delete | `feature/redesign-places` | R3 | DONE |
| R6 | Events v2: list, detail, editor, delete with Undo | `feature/redesign-events` | R3 | DONE |
| R7 | Settings v2: root + 7 grouped pages | `feature/redesign-settings` | R3 | DONE |
| R8 | Groups v2: hub, create, join (code/QR), detail, leave/delete | `feature/redesign-groups` | R7 | DONE |
| R9 | Onboarding v2 + F1 app icon and launch screen | `feature/redesign-onboarding` | R7 | DONE |
| R10 | Start-directions sheet, banners/toasts sweep, final a11y and QA pass | `feature/redesign-polish` | R4, R5, R6, R8, R9 | DONE |
| R11 | Settings polish: root contrast, value previews, Calendars disconnect for Google/Microsoft | `feature/settings-polish` | B7 | DONE |
| B1 | Slow Google calendar connect on iOS (build 414) | `fix/google-connect-slow` | R10 | DONE |
| B2 | Microsoft sign-in redirect on Android release builds | `fix/msal-android-redirect` | — | DONE |
| B3 | Migrate code to the `b7ab907` dependency upgrade (riverpod 3, freezed 4, drift 2.35) | `fix/dependency-upgrade-migration` | — | DONE |
| B4 | iOS release build crashes Xcode 26.6: stale CSQLite pin in `Package.resolved` | `fix/ios-spm-stale-pin` | B3 | DONE |
| B5 | iOS: missing `NSLocationAlwaysAndWhenInUseUsageDescription` (ITMS-90683) | `fix/ios-location-purpose-string` | B4 | DONE |
| B6 | Groups: "Couldn't sync groups" (server error) with no groups (Beta 1) | `fix/groups-sync-error` | — | DONE |
| B7 | Google session restore hangs on "Checking…" after an update; Home shows only a skeleton when the calendar can't load (Beta 1) | `fix/calendar-restore-status` | — | DONE |
| B8 | Nav pill labels show yellow double underlines (Beta 1) | `fix/nav-pill-text-style` | — | DONE |
| B9 | iOS: Home shows "Starts at" with no leave-by or travel time (Beta 1) | `fix/home-leave-by-missing` | — | DONE |
| B10 | Android CI: release bundle build killed on the runner (out of memory); drop tests on tags (both workflows) | `fix/android-ci-memory` | — | DONE |
| B11 | Directions open the route preview instead of starting navigation; add an "Auto-start navigation" setting | `fix/auto-start-navigation` | B8, B10 | DONE |
| B12 | Siri and CarPlay "next stop" goes stale: refresh the snapshot in the background, skip ended stops | `fix/siri-snapshot-background-refresh` | B11 | DONE |
| B13 | Invite links don't open the app: fenna.tech serves no `apple-app-site-association` / `assetlinks.json` (404) | `fix/universal-link-files` | — | DONE |
| B14 | Apple events with a Maps-picked place get no ETA: only the place title reaches the geocoder; carry the structured location's coordinates | `fix/apple-structured-location-eta` | B9 | PR OPEN |

Order agreed with Marcus (2026-11-15): M9 → M10 → M11 → M12 → M13 → M14. M15 shares files with M11–M13 (`lib/features/groups/**`, `lib/features/events/**`, `app_env.dart`, the arb): run it before M11 or after M13, never alongside them. Dropped: iOS home-screen widgets; legacy upgrade import (the Flutter app ships as a new App Store app, `tech.fenna.navigatemyday`).

---

### M1: Flavors and env config
- **Goal:** ~~add `dev`, `beta`, `prod` and `demo` flavors on iOS and Android, with config from `--dart-define-from-file=env/<flavor>.json`~~ → revised: one app identity; profiles dev/prod/demo via env/<name>.json; `flutter run --dart-define-from-file=env/dev.json` (`env/*.example.json` tracked; real files ignored). ~~The demo flavor is how sample data and fakes get wired in from M2 onward.~~ → revised: the demo profile (`APP_FLAVOR=demo`) is how sample data and fakes get wired in from M2 onward.
- **Scope:** `android/app/build.gradle.kts`, iOS schemes/xcconfigs, `env/*.example.json`, `lib/core/config/app_env.dart` (or its target location), and the CLAUDE.md "Flavors" and "Commands" sections.
- **Decides:** the "Flavors / env" row and the "Android release signing" row.
- **Needs Marcus first:** ~~flavor names, ID suffixes, release signing~~. Answered 2026-11-15: ~~`dev`/`beta`/`prod`/`demo`; `.dev`/`.beta`/`.demo` suffixes on iOS bundle ID and Android applicationId, prod unchanged~~ → revised: one app identity; profiles dev/prod/demo via env/<name>.json; `flutter run --dart-define-from-file=env/dev.json`; release signing from untracked `android/key.properties`, debug fallback when absent.
- **Flow:** `api-integrator` (env/config) → `integration-verifier` → `code-reviewer` (focus: config correctness, security).
- **Done when:** ~~`flutter run --flavor dev --dart-define-from-file=env/dev.json`~~ → revised: one app identity; profiles dev/prod/demo via env/<name>.json; `flutter run --dart-define-from-file=env/dev.json` builds on both platforms; `flutter analyze` is clean and tests pass; `integration-verifier` returns `READY`; there is no change to app behavior.
- **Out of scope:** moving sample data (that's M2 onward) and adding Google/Microsoft sign-in.
- Revised 2026-11-15 (fix/single-bundle-id): native flavors removed; single app identity.

### M2: Events migration
- **Goal:** migrate `lib/features/events/` per the five legacy steps. The key file is `lib/features/events/models/calendar_event.dart`, which mixes models, a controller, sample events and fixed ETAs.
- **Inventory hotspots:**
  - sample events;
  - the fixed ETA table, duplicated in `event_editor_sheet.dart`;
  - stale "now";
  - the 30-day filter drops multi-day events;
  - no all-day mapping;
  - hand-rolled 12/24h formatting;
  - local `DateTime` with no UTC;
  - the source/primary/extra calendar selection is ignored.
- **Decides:** the "State management", "Models", "Dates", "Sample data" and "Architecture / folders" rows. Answered 2026-11-15: Riverpod 2 + codegen; freezed + json_serializable; add `intl`; `lib/data/` + `lib/data/fakes/` (demo flavor and tests only). New deps approved: `flutter_riverpod`, `riverpod_annotation`, `freezed_annotation`, `json_annotation`, `intl`; dev: `riverpod_generator`, `freezed`, `json_serializable`, `build_runner`.
- **PRODUCT DECISIONs:**
  - Should Events honor the selected calendar source and primary/extra calendars (inventory Q2)?
  - Multi-day and all-day behavior.
- **Flow:**
  1. `app-bridge` (extract) → `docs/design/events/spec.md`.
  2. Marcus answers the PRODUCT DECISIONs.
  3. `test-writer` pins the current behavior.
  4. `feature-builder` moves the scaffolding into `test/fixtures/` and `lib/data/fakes/`, and puts the ETA interface plus a fake in place.
  5. `feature-builder` refactors in small diffs.
  6. `code-reviewer`, scoped per diff.
- **Done when:** every Events rule is `DECIDED` and tested; no sample data is left in production paths; the inventory rows are `MIGRATED`.
- **Out of scope:** a real ETA engine and real calendar providers.

### M3: Groups data layer
- **Goal:** move `NmdApiClient` into `lib/data/` behind a repository and a Result type; wire it into `GroupsController`, which today is built with no client; take the fake `token_$id` tokens and the seeded sample group out of production paths.
- **Inventory hotspots:**
  - the 401 → restore path is untested;
  - `syncAll` retries on 410 with no cap and swallows its errors;
  - `loadMembers` has no caller;
  - `GroupRole.canEdit` is unused;
  - `toIso8601String()` on local times sends no offset;
  - nothing is persisted.
- **Decides:** the "HTTP", "Errors", "Repositories" and "Persistence" rows. Token storage needs secure storage, which means adding a dependency: ask Marcus first. Answered 2026-11-15: dio (interceptors in `lib/data/http/`); sealed `Result<T, AppFailure>`; repositories in `lib/data/groups/`; `flutter_secure_storage` for device ID + tokens, group data in memory. New deps approved: `dio`, `flutter_secure_storage`.
- **PRODUCT DECISIONs:**
  - Do viewers get a read-only UI (Q5)? Answered 2026-11-15: yes, via `GroupRole.canEdit`.
  - Where does the backend contract doc live (Q6)? Decided 2026-11-15: `docs/integrations/nmd-backend.md`.
- **Flow:**
  1. `app-bridge` (extract) → `docs/design/groups/spec.md`.
  2. `test-writer` pins the current behavior, including the 401 and 410 paths.
  3. `api-integrator` builds the data layer.
  4. `feature-builder` rewires the controller and UI.
  5. `code-reviewer`, scoped per diff (`integration-verifier` too, if token storage changes).
- **Done when:** the UI never sees transport exceptions; the 401 and 410 paths are tested and capped; no fake tokens are left in production paths.

### M4: Home (Next Up) migration
- **Goal:** migrate `lib/features/home/`: sample Next Up stops and ETAs (`home_stop.dart`), literal leave-by strings, and "Route all" / "Start directions" stubs. Derive stops from the migrated Events data; today the two datasets disagree.
- **Decides:** nothing new (uses M2's decisions).
- **PRODUCT DECISIONs:** where the leave-by computation comes from, and the Maps handoff (planned in the legacy architecture doc, since removed). Answered 2026-11-15 (Marcus): hide leave-by until a real ETA engine exists; "Start directions"/"Go" open Apple Maps (iOS) / Google Maps (Android) via `url_launcher` with the event address and travel mode (new dep `url_launcher` approved; needs iOS `LSApplicationQueriesSchemes` and Android `<queries>`, so `integration-verifier` runs); remove "Route all"; Home shows today's remaining timed events with an address from the primary + extra calendars (all-day and multi-day excluded).
- **Flow:** same five legacy steps as M2.
- **Decided (Marcus, 2026-11-15, during M2):** multi-day events (all-day spanning several days, or timed spanning 2+ nights) do **not** appear on Home, even though the Events tab repeats them on each day.
- **Done when:** Home reads from the events repository or fake; no sample stops are left in production paths.

### M5: Theme tokens and l10n foundation
- **Goal:** add spacing, radius and type tokens; set up `flutter_localizations` + `intl` + `.arb`. Do not sweep every widget: feature migrations adopt the tokens and strings as they go. Optionally convert one small screen (e.g. `appearance_page.dart`) as the reference.
- **Decides:** the "Theme tokens location", "Hard-coded colors/spacing" and "l10n" rows. Adding `intl`/`flutter_localizations` is a dependency change: ask Marcus. Answered 2026-11-15: `lib/theme/`; literals banned in new/migrated widgets (no sweep); `flutter_localizations` (SDK) approved, en only; reference screen `appearance_page.dart`.
- **Flow:**
  1. `color-designer` / `ui-layout-engineer`, if their agent files exist; otherwise ask Marcus.
  2. `feature-builder` (tokens, l10n setup).
  3. `quick-edit` (`.arb` strings for the reference screen).
  4. `code-reviewer`.
- **Carried from M2:** call `initializeDateFormatting` at startup when adding locales (`lib/features/events/event_time_format.dart` throws for non-en_US locales without it).
- **Done when:** the tokens and l10n setup exist; the conventions in CLAUDE.md are updated; `flutter analyze` is clean.

### M6: Places migration
- **Goal:** migrate `lib/features/places/`: sample places in `place.dart` and the Go SnackBar stub. Adopt the M5 tokens and strings.
- **Decided (Marcus, 2026-11-15):**
  - "Go" opens Apple Maps (iOS) / Google Maps (Android) with the place address and the default travel mode, reusing M4's Maps launcher.
  - Saved places persist on the device with `drift` (SQLite + codegen; new deps `drift`, `drift_flutter` or `sqlite3_flutter_libs`, dev `drift_dev`, approved). Sample places only in the demo profile.
  - Place groups use the real Groups from the M3 repository (shared places = `GroupPlace`); hidden when the user has no groups. Hard-coded group strings removed.
  - Address autocomplete uses Google Places API (New) (Autocomplete + Place Details) through the existing dio stack. Key `GOOGLE_PLACES_API_KEY` in `env/<name>.json` (real files untracked, example tracked); Marcus creates and restricts the key (bundle ID / package + SHA-1). Interface + fake for demo/tests. `integration-verifier` runs.
  - Revised 2026-11-15: two keys (`GOOGLE_PLACES_API_KEY_IOS` / `_ANDROID`); `package_info_plus` approved for the Android SHA-1 header; Google lat/lng refreshed within 30 days (see `docs/design/places/spec.md` → Decisions log).
- **Flow:** `app-bridge` (extract) → `test-writer` (pin) → `api-integrator` (drift store, places repository, Google Places client, env key) → `feature-builder` slices (UI, tokens, l10n) → `tester` → `code-reviewer` → `integration-verifier`.
- **Carried from M5:** test apps built in `test/features/places/` need `AppLocalizations` delegates once strings move to `.arb` (same for Groups/Home/Events tests when those screens adopt l10n).
- **Flow:** same five legacy steps as M2.

### M7: Settings and onboarding migration
- **Goal:** migrate `lib/features/settings/` and `lib/features/onboarding/`: 9 fake calendars, unused settings fields, OS permission state that is never read, and debug/preview controls in the production UI.
- **Carried from M5:** `settings_page.dart:260` still shows `AppIconOption.label` (hard-coded English); switch to the localized lookup used in `appearance_page.dart`, then remove `label` from `app_settings.dart`. Hero-card text alpha 0.82 (4.01:1) is still open for Home (`docs/design/theme/tokens.md` §3).
- **Carried from M4 (Marcus, 2026-11-15):** Home uses the platform Maps app; reconcile or remove the unused `SettingsController.mapsApp` picker in Settings and onboarding.
- **Carried from M2 (Marcus, 2026-11-15):** with Events showing only primary + extra calendars (D1), the demo's read-only "US Holidays" sample is hidden because the holidays calendar is not an extra in the default settings. Revisit the default/demo settings here.
- **PRODUCT DECISIONs:**
  - Should onboarding be skipped by default (`hasOnboarded = true`, Q1)?
  - Remove or gate the preview controls (Q4)?
- **Decided (Marcus, 2026-11-15):**
  - Spec questions Q1–Q20 (`docs/design/settings/spec.md` §9) all decided as recommended.
  - Onboarding shows on first launch (`hasOnboarded` defaults `false`, persisted once completed).
  - Debug/preview controls ("Permission recovery preview", "Preview .writeOnly recovery", "Grant Full Access (Preview)") shown only when `APP_FLAVOR` is dev or demo.
  - Maps picker is wired up: the M4/M6 Maps launcher honors `SettingsController.mapsApp` (instead of always using the platform Maps app).
  - Settings and `hasOnboarded` persist in the existing drift DB (no new dependency).
  - OS permissions are not made real in M7: a `PermissionService` interface + fake replaces the in-memory bools; real OS permissions come with calendar-provider work.
  - Demo default settings unchanged: "US Holidays" stays hidden.
- **Flow:** same five legacy steps as M2.

### M8: Assisted Care migration
- **Goal:** migrate `lib/features/assisted_care/` on top of the migrated Home, Places and Groups.
- **PRODUCT DECISIONs:** where the Quick Places and Later Today data come from (Q3).
- **Decided (Marcus, 2026-11-15):**
  - Later Today = Home's Next Up rules (today's remaining timed events with an address, primary + extra calendars) plus the assisted group's events when `assistedGroupId` is set.
  - Quick Places = the assisted group's shared places when set; otherwise pinned/saved places; max 4.
  - Add an assisted-group selector in Settings → Assisted Care over the user's real groups (Groups repository), with "None"; hidden when the user has no groups.
  - Spec questions Q1–Q17 (`docs/design/assisted-care/spec.md`) all decided as recommended (Q6 sync once per launch + pull to refresh; Q3 no other groups' places in the fallback).
- **Flow:** same five legacy steps as M2.

### C1: Calendar integration
Done outside the M-queue in PR #18 (merged): Google Calendar, Microsoft Graph and Apple EventKit providers; accounts and sync repository with an offline drift cache; Events/Home wired to sync; temporary connect controls. Specs: `docs/integrations/calendar-sync.md`, `google.md`, `microsoft.md`, `apple-calendar.md`; reference `docs/design/calendar-integration/swift-reference.md`.

---

### M9: Siri and Shortcuts ("My Day")
- **Goal:** two App Shortcuts that work hands-free: start navigation to the next stop, and navigate to a saved place. No ETA or "leave in" speech.
- **Decided (Marcus, 2026-11-15):** alias "My Day" (`INAlternativeAppNames`); default phrases "Next stop in My Day" and "Go to <place> with My Day"; `<place>` is an App Intents entity from saved places (one parameter per phrase, Apple limit). iOS only.
- **Decided (Marcus, 2026-11-15, /next gate):** shortcuts on iOS 18+ only (`@available(iOS 18.0, *)`, maps opened with `OpenURLIntent`, app never launched); deployment target stays 16.0, so iOS 16–17 get no shortcuts.
- **Decided (PM, 2026-11-15):** intents live in the Runner target (no extension, no App Group, no entitlement or signing change); snapshot is a JSON string in `UserDefaults.standard` under `nmd.siri.snapshot`; Dart precomputes each directions URL with the existing `lib/data/maps/` URL builder so Swift only opens it.
- **Reference:** Swift `NavigateMyDay/Intents/NextStopIntent.swift`, `PlaceIntent.swift`, `Shared/WidgetSnapshot.swift` (middleware only).
- **Open:** none.
- **Subtasks:**
  - [x] **M9-1** App Intents in Swift: `NextStopIntent`, `GoToPlaceIntent`, `PlaceEntity` + query, `AppShortcutsProvider` with both phrases (`\(.applicationName)`); intents open the user's maps app directly from the snapshot (M9-3), app not launched · agent: api-integrator · files: `ios/Runner/AppIntents/**`, `ios/Runner.xcodeproj/project.pbxproj` · depends on: —
        Done: iOS 18+ App Intents (Next stop, Go to place), `PlaceEntity` query and `MyDayShortcuts` in the Runner target; read `nmd.siri.snapshot` and open its URL via `OpenURLIntent`; failures thrown as `SiriIntentError` (dialog-only results don't unify with `OpensIntent`); iOS debug build OK; nits in review follow-up (66d5b7f, 2a20e0f)
  - [x] **M9-2** "My Day" alias in `Info.plist` (`INAlternativeAppNames`) and Siri usage text if required · agent: api-integrator · files: `ios/Runner/Info.plist` · depends on: —
        Done: added `INAlternativeAppNames` ("My Day", hint "my day"); no `NSSiriUsageDescription` or entitlement needed for App Intents; plist lints OK (3177f3a)
  - [x] **M9-3** Snapshot store: Dart writes `{nextStop?, places[], mapsApp}` to shared `UserDefaults` via channel `nmd/siri`; Swift reads it (contract in `docs/integrations/siri.md`) · agent: api-integrator · files: `lib/data/siri/**`, `lib/data/maps/**` (expose a pure URL builder only), `ios/Runner/SiriSnapshotChannel.swift`, `ios/Runner.xcodeproj/project.pbxproj`, `ios/Runner/AppDelegate.swift`, `docs/integrations/siri.md` · depends on: M9-1
        Done: `SiriSnapshot` models, `MethodChannelSiriSnapshotPublisher` (`nmd/siri` `publishSnapshot`), fake, `UrlMapsLauncher.directionsUri`, `SiriSnapshotChannel.swift` + pbxproj, `docs/integrations/siri.md`; analyze, maps tests and iOS debug build OK (adcee23)
  - [x] **M9-4** Publish the snapshot whenever Home's next stop, saved places or the maps-app setting change; also call `updateAppShortcutParameters` · agent: feature-builder · files: `lib/features/siri/**`, `lib/main.dart` · depends on: M9-3
        Done: `SiriSnapshotSync` (`lib/features/siri/`) listens to Home stops, saved places and settings, builds via `buildSiriSnapshot`, dedupes ignoring `updatedAt`, serializes publishes; started in `main.dart` on iOS (312eb61)
  - [x] **M9-5** Tests: snapshot serialization, publish triggers, channel contract · agent: test-writer · files: `test/data/siri/**`, `test/features/siri/**` · depends on: M9-4
        Done: tests for snapshot JSON contract, publisher channel, `directionsUri`, builder and sync (70 pass in siri + maps folders); places-error bug found and fixed by bug-fixer; helpers moved to `test/fixtures/siri_fixtures.dart` (7460d81, f70bef1, 3c24abd)
  - [x] **M9-6** `tester` (analyze, suite, iOS build) → `integration-verifier` (plist, intents target) → `code-reviewer` → PR · agent: PM · files: `docs/tasks.md` · depends on: M9-5
        Done: tester PASS (analyze clean, 2387 pass / 10 pre-existing skips, iOS build OK); integration-verifier READY; code-reviewer APPROVE (Swift and Dart); PR opened
- **How to test (device):** "Hey Siri, next stop in My Day" opens Maps to the next stop; "Go to Home with My Day" opens Maps to Home; both appear in the Shortcuts app.

### M10: CarPlay (Driving Task)
- **Goal:** CarPlay scene listing the next stop and saved places; tap to navigate in the user's maps app.
- **Decided:** CarPlay Driving Task capability is available on the App ID `tech.fenna.navigatemyday` (Marcus confirmed). Apple templates only (`CPListTemplate`, `CPPointOfInterestTemplate`/alerts); no custom UI. iOS only. No ETAs until M13 (slot for them in the row subtitle). Builds on M9's snapshot (`lib/data/siri/**`, M9-3), hence the task-level dependency on M9.
- **Reference:** Swift `NavigateMyDay/CarPlay/CarPlaySceneDelegate.swift` (scene wiring and data flow only).
- **Decided (Marcus, 2026-11-15, /next gate):** CarPlay follows the phone's mode: with Assisted Care on (`assistedCareEnabled`), the stops and places Assisted Care shows (`assistedCareStopsProvider`, `assistedCarePlacesProvider`); otherwise Home's stops and all place entries in Places order. An "Upcoming" section with up to 3 stops, then "Places". With Google Maps selected, the car opens `comgooglemaps://` (driving) and falls back to Apple Maps when Google Maps is not installed (`LSApplicationQueriesSchemes` `comgooglemaps`); Apple Maps otherwise. Always driving mode in the car.
- **Decided (PM, 2026-11-15):** additive snapshot fields, `version` stays 1: `upcomingStops` (≤3; `title`, `address?`, `timeLabel` preformatted by Dart with the 24-hour setting, `carUrl`, `carFallbackUrl?`) and `carPlaces` (`id`, `name`, `address?`, `carUrl`, `carFallbackUrl?`); entries without `carUrl` dropped. Siri's `nextStop` = first of the same stop list, so Siri and CarPlay agree (in Assisted Care too); Siri `places` unchanged. Car URLs built in `lib/data/maps/` (pure). `SiriSnapshotChannel` posts `nmd.siri.snapshotDidChange` after each write; CarPlay observes it. Contract fixed up front, so M10-1..3 run in parallel.
- **Decided (Marcus, 2026-11-16):** iPhone only (App Store Connect already iPhone-only): `TARGETED_DEVICE_FAMILY = 1`, iPad orientations removed; this keeps `UIApplicationSupportsMultipleScenes = true` (needed for the CarPlay scene) from enabling iPad multi-window. Signing moves to Xcode automatic signing (`CODE_SIGN_STYLE = Automatic`, team Q6VDNMF2TC) so profiles pick up the CarPlay Driving Task entitlement.
- **Open:** none.
- **Subtasks:**
  - [x] **M10-6** iPhone-only + explicit automatic signing on the Runner target · agent: api-integrator · files: `ios/Runner.xcodeproj/project.pbxproj`, `ios/Runner/Info.plist` · depends on: M10-1, M10-2
        Done: `TARGETED_DEVICE_FAMILY = 1` in all project configs, iPad orientations removed from Info.plist, `CODE_SIGN_STYLE = Automatic` added to Runner Debug/Release/Profile; plist lint OK, `flutter build ios --no-codesign --debug` OK (2847fa2)
  - [x] **M10-1** CarPlay entitlement + scene manifest (`UIApplicationSceneManifest` CarPlay role) + `LSApplicationQueriesSchemes` `comgooglemaps` · agent: api-integrator · files: `ios/Runner/Runner.entitlements`, `ios/Runner/Info.plist` · depends on: —
        Done: `com.apple.developer.carplay-driving-task` entitlement, CarPlay scene config (`CarPlaySceneDelegate`), `comgooglemaps` query scheme; `UIApplicationSupportsMultipleScenes` set to true for the CarPlay scene (verify on device); plists lint OK (416306c)
  - [x] **M10-2** `CarPlaySceneDelegate.swift`: list template from the M9 snapshot (next stop + places), tap → maps hand-off, refresh on snapshot change · agent: api-integrator · files: `ios/Runner/CarPlay/**`, `ios/Runner.xcodeproj/project.pbxproj`, `ios/Runner/AppIntents/SiriSnapshot.swift` (decode new fields), `ios/Runner/SiriSnapshotChannel.swift` (post notification) · depends on: —
        Done: `CarPlaySceneDelegate` list (Upcoming, Places) from the snapshot, tap → `carUrl` then `carFallbackUrl`, alert on failure, refresh on `nmd.siri.snapshotDidChange`; lenient decoding of the new arrays in `SiriSnapshot.swift`; Swift typechecks (full iOS build after M10-3) (24854a4, a2e4975)
  - [x] **M10-3** Snapshot additions CarPlay needs (`upcomingStops`, `carPlaces`, car URLs, Assisted Care source) · agent: api-integrator · files: `lib/data/siri/**`, `lib/data/maps/**`, `lib/features/siri/**`, `docs/integrations/siri.md`, `docs/integrations/maps.md` · depends on: —
        Done: `upcomingStops` (≤3) and `carPlaces` in the snapshot, following Assisted Care; `CarMapsUrls` (driving, `comgooglemaps://` + Apple fallback); sync coalesces publishes via `Timer.run` and retries only on primary-source changes; siri.md, maps.md updated; analyze and data/siri/home/assisted-care tests green (acee1e1)
  - [x] **M10-4** Tests for the snapshot additions · agent: test-writer · files: `test/data/siri/**`, `test/features/siri/**` · depends on: M10-3
        Done: `car_maps_urls_test.dart` (URLs, encoding, driving, fallback, OS version), snapshot contract and builder CarPlay cases, new `siri_snapshot_sync_carplay_test.dart` (Assisted Care source switch, toggle, one publish per change, retry rules); 0 bugs, 0 skips; data/siri, features/siri, data/maps tests and analyze green (0621ee1, 98ff50f)
  - [x] **M10-5** `tester` → `integration-verifier` (entitlement, scene manifest) → `code-reviewer` → PR · agent: PM · files: `docs/tasks.md` · depends on: M10-1, M10-4, M10-6
        Done: tester PASS (analyze clean, 2459 pass / 10 pre-existing skips, iOS build OK with `CarPlaySceneDelegate`); integration-verifier READY (entitlement, scene manifest; re-check of iPhone-only + automatic signing READY); code-reviewer APPROVE x2 + re-review APPROVE; app map refreshed (c92036c); PR opened
- **How to test:** Xcode → I/O → External Displays → CarPlay (or CarPlay Simulator from Additional Tools); then a real head unit.

### M11: Join flow (QR, share sheet, universal links)
- **Goal:** replace the dead join UI: real QR scanner, generated QR code, system share sheet, and invite links that open the app.
- **Decided (Marcus, 2026-11-15):** invite links are `https://fenna.tech/join/<code>` (universal links on iOS, App Links on Android); the QR encodes the same URL. fenna.tech is Vercel + Neon and hosts `/.well-known/apple-app-site-association` (app ID `Q6VDNMF2TC.tech.fenna.navigatemyday`, paths `/join/*`), `/.well-known/assetlinks.json` (SHA-256 per signing key) and a `/join/[code]` fallback page. The website files live in the fenna.tech repo, not here.
- **Needs Marcus:** enable **Associated Domains** on the App ID; SHA-256 fingerprints (debug now, upload/Play later); deploy the two `.well-known` files and fallback page (the PM drafts them).
- **Decided (Marcus, 2026-11-16, /next gate):** dependencies approved: `app_links`, `mobile_scanner`, `qr_flutter`, `share_plus` (current stable versions; M11-3 adds all four to `pubspec.yaml`). Android debug signing SHA-256 `3E:89:63:E9:D7:6C:7F:B2:67:5B:1F:9E:D2:37:7B:86:5D:AE:AF:66:57:74:B8:96:46:A6:C2:4A:D3:CA:CE:6F` goes in the `assetlinks.json` draft (M11-1); the upload/Play key isn't created yet, so the draft carries a clearly marked placeholder plus the `keytool` command. Associated Domains on the App ID and deploying the fenna.tech files stay "Needs Marcus" (PR Open items); they don't block the code. Legacy `navigatemyday://join/<code>` stays as a fallback.
- **Decided (PM, 2026-11-16):** cloud session (Linux, no Xcode): no Swift; iOS changes limited to `Runner.entitlements` and the `Info.plist` camera string. `tester` runs `flutter analyze`, full `flutter test` and `flutter build apk --debug`; `minSdk` raised only if a plugin requires it. iOS build and `mobile_scanner` pod install are verified on Marcus's Mac before merge.
- **Open:** none.
- **Subtasks:**
  - [x] **M11-1** Draft `apple-app-site-association`, `assetlinks.json` and the fallback page copy for Marcus to deploy · agent: api-integrator · files: `docs/integrations/universal-links.md` · depends on: —
        Done: AASA (`/join/*`), assetlinks (debug SHA-256 + marked upload/Play placeholders with `keytool`), Vercel headers, `/join/[code]` fallback copy, verification commands, Needs-Marcus checklist (f484e6c)
  - [x] **M11-2** Associated Domains entitlement (`applinks:fenna.tech`) and Android App Links intent filter (`autoVerify`) · agent: api-integrator · files: `ios/Runner/Runner.entitlements`, `ios/Runner/Info.plist` (legacy scheme, `FlutterDeepLinkingEnabled` false), `android/app/src/main/AndroidManifest.xml` · depends on: —
        Done: `applinks:fenna.tech`; `autoVerify` https filter (`fenna.tech`, `/join/`); legacy `navigatemyday://join` on iOS and Android; Flutter deep linking off on both; plist/XML parse OK (135fc9d)
  - [x] **M11-3** Deep-link handling: parse `/join/<code>` (and legacy `navigatemyday://join/<code>`) → open the join flow with the code prefilled; adds all M11 packages (`app_links`, `mobile_scanner`, `qr_flutter`, `share_plus`; approved 2026-11-16) · agent: api-integrator · files: `pubspec.yaml`, `pubspec.lock`, `lib/data/links/**`, `lib/main.dart`, `lib/features/groups/groups_hub_page.dart` (prefill only), `lib/features/settings/settings_page.dart` (hub route name only) · depends on: M11-2
        Done: `JoinLinks` parser, `DeepLinkSource` (+ `app_links` impl; its stream already emits the launch link once), `pendingJoinCodeProvider`; `main.dart` routes links to the hub (no stacking; onboarding via S-R4) and the hub prefills the code, no auto-join; 4 M11 packages added (fe30a39)
  - [x] **M11-4** QR scanner screen replacing the placeholder dialog (camera permission copy, torch, manual-entry fallback) · agent: feature-builder · files: `lib/features/groups/groups_hub_page.dart`, `lib/features/groups/widgets/qr_scan_sheet.dart`, `lib/l10n/app_en.arb`, `ios/Runner/Info.plist` (camera usage), `android/app/src/main/AndroidManifest.xml` (CAMERA) · depends on: M11-3
        Done: `QrScanSheet` (mobile_scanner; torch, permission-denied/unavailable states, not-an-invite message, enter-code fallback) fills the hub code field, no auto-join; 10 `qrScan*` arb keys; iOS camera usage text; Android CAMERA + optional camera feature (5c163cf)
  - [x] **M11-5** Invite sheet: real QR from the invite URL; Share opens the system share sheet with the URL · agent: feature-builder · files: `lib/features/groups/widgets/group_invite_members_sheet.dart`, `lib/l10n/app_en.arb` (share text) · depends on: M11-4 (arb)
        Done: invite sheet shows a real dark-on-light QR (qr_flutter) of https://fenna.tech/join/<CODE>; Share uses share_plus via InviteShareService; legacy scheme removed; l10n keys added (362b43f)
  - [x] **M11-6** Tests: link parsing, join prefill, scanner result handling (fake scanner), share invocation · agent: test-writer · files: `test/data/links/**`, `test/features/groups/**` · depends on: M11-4, M11-5
        Done: tests for join-link parsing, deep-link routing and hub prefill, QR scan result handling (fake scanner) and share/copy/QR in the invite sheet; stale M11 expectations in groups_rules_test (G-R29/G-R30 https link, G-R37 rewritten for the camera sheet via a hub test seam) fixed (af5cde6, 3355022, d11f394)
  - [x] **M11-7** `tester` → `integration-verifier` (entitlements, intent filter, AASA/assetlinks contents) → `code-reviewer` → PR · agent: PM · files: `docs/tasks.md` · depends on: M11-1, M11-6
        Done: tester PASS (analyze clean, 2507 pass / 10 pre-existing skips, `flutter build apk --debug` OK, minSdk 24 unchanged, merged manifest has the App Links + legacy filters and CAMERA); integration-verifier READY; code-reviewer APPROVE x2 + re-review APPROVE of the fixes (da23885, 6b9630c); iOS build and pod install unverified (no Mac); PR opened
- **Parallel:** M11-1 ∥ M11-2; then M11-3, M11-4, M11-5 in sequence (they share `groups_hub_page.dart`, the arb and the manifest).

### M12: Announce destination
- **Goal:** optional spoken "Heading to <place>, <address>" before the maps app opens, from the app and from Siri.
- **Reference:** Swift `NavigateMyDay/Data/Navigation/DestinationAnnouncer.swift` (speak, then open Maps; open anyway if speech fails or takes too long).
- **Decided (Marcus, 2026-11-16, /next gate):** setting "Announce destination" defaults **off** (new and existing users). Phone speech uses the `flutter_tts` package (dependency approved). With the setting on, CarPlay speaks the sentence before opening Maps, and Siri's reply becomes the full sentence with the address (Siri's own voice, said once); with it off, Siri keeps "Heading to <name>." and CarPlay stays silent.
- **Decided (PM, 2026-11-16):** sentence as the Swift reference: "Heading to <address>." when the name is empty or equals the address, else "Heading to <name>, at <address>." (l10n keys in `app_en.arb`, built by a pure Dart function in `lib/data/announce/`). Speak, then open Maps; open anyway on error or after 8 s. Snapshot (additive, `version` stays 1): top-level `announce` bool, and an `announcement` string on `nextStop`, `places`, `upcomingStops` and `carPlaces` entries, built in Dart; Swift only speaks/uses it.
- **Decided (Marcus, 2026-11-16):** keep `flutter_tts` even though it is CocoaPods-only: iOS now uses CocoaPods (`ios/Podfile`) alongside Swift Package Manager plugins; builds run `pod install`. Address pronunciation cleanup is in M12 (M12-7): a pure Dart normalizer used by `destinationAnnouncement()`, so app, Siri and CarPlay speak the same cleaned text. A per-place "Say it as" field is a later task.
- **Decided (Marcus, 2026-11-16, later):** every saved place announces its **name only** ("Heading to Home."), coordinates or not. An event whose location text is raw coordinates is reverse-geocoded with the phone's geocoder (`geocoding` package: iOS CLGeocoder, Android Geocoder; no key, dependency approved) and announces "Heading to <title>. In the area of: <address>." ("Heading to <title>." if no address is found). Other events keep "Heading to <title>, at <address>.".
- **Decided (Marcus, 2026-11-16, later):** spoken event addresses are shortened to **unit + street, city**: no province/state, postal/ZIP code or country. The event text is looked up with the phone's geocoder (`geocoding`, forward for text, reverse for coordinates) to get structured parts; if that fails or exceeds its time budget, trailing postal code, state/province and country are stripped from the text by rules. The out-of-area check (say province/state/country when it differs from the user's) is **not** in M12: it is M13-9, after M13-1 adds location.
- **Open:** none.
- **Subtasks:**
  - [x] **M12-8** Announce targets: place (name only) vs event (shortened "unit + street, city" via forward geocoding with text-rule fallback, or reverse-geocoded area for coordinate locations); geocoder result keeps province/state/country for M13-9; `geocoding` package, coordinate detection, geocode cache and timeout within the 8 s budget; callers pass the target kind · agent: api-integrator · files: `pubspec.yaml`, `pubspec.lock`, `lib/data/announce/**`, `lib/data/geocoding/**`, `lib/data/fakes/fake_reverse_geocoder.dart`, `lib/features/announce/**`, `lib/features/home/home_page.dart`, `lib/features/events/widgets/event_detail_sheet.dart`, `lib/features/assisted_care/assisted_care_home_page.dart`, `lib/features/places/providers/places_notifier.dart`, `lib/l10n/**`, `ios/Podfile.lock`, `ios/Runner/Info.plist` (only if the geocoder needs a usage string) · depends on: M12-3, M12-7
        Done: `AnnounceTarget` (place: name only; event: title + short address) + async `buildAnnouncement`; `geocoding ^5.0.1` behind `AddressGeocoder` (3 s budget, LRU cache, text-rule fallback `stripRegionSuffix`, coordinate detection, reverse "In the area of"); callers pass the target; analyze, iOS and APK builds OK (af0e724, 0361e56, a8186d2)
  - [x] **M12-7** Address speech normalizer (St/Ave/Dr/Blvd…, N/S/E/W, `#`/unit, house numbers in pairs; "St" before a name → Saint) used by `destinationAnnouncement()`; Android TTS `<queries>`; finish CocoaPods integration (`pod install` changes to `project.pbxproj`, `Podfile.lock`) · agent: api-integrator · files: `lib/data/announce/**`, `android/app/src/main/AndroidManifest.xml`, `ios/Podfile`, `ios/Podfile.lock`, `ios/Runner.xcodeproj/project.pbxproj`, `ios/Runner.xcworkspace/**`, `.gitignore` · depends on: M12-1
        Done: `speakableAddress` (street types, directionals, units, house numbers in pairs, Saint) used by `destinationAnnouncement`; Android TTS `<queries>`; CocoaPods integrated (Podfile `platform :ios, '16.0'`, Podfile.lock, pbxproj, workspace); iOS + APK builds OK (87f9d4d, 321a9b6)
  - [x] **M12-1** `DestinationAnnouncer` interface + `flutter_tts` implementation with timeout fallback, sentence builder and its l10n keys · agent: api-integrator · files: `pubspec.yaml`, `pubspec.lock`, `lib/data/announce/**`, `lib/data/fakes/fake_destination_announcer.dart`, `lib/l10n/**` · depends on: —
        Done: `DestinationAnnouncer` + `FlutterTtsDestinationAnnouncer` (8 s timeout, never throws), provider, fake, `destinationAnnouncement()` + 2 l10n keys; `flutter_tts ^4.2.5` (CocoaPods Podfile + xcconfig includes) (e711372)
  - [x] **M12-2** Setting "Announce destination" (persisted, default off, drift migration) · agent: api-integrator · files: `lib/data/settings/**`, `lib/data/db/**`, `lib/data/fakes/*settings*` · depends on: —
        Done: `announceDestination` (default false) in `AppSettings`, drift column, schema v4 migration (guarded `from >= 2`), repository; migration tests (0aef7c8)
  - [x] **M12-3** Call the announcer before every maps hand-off (Home, Events detail, Places, Assisted Care) + Settings toggle row · agent: feature-builder · files: `lib/features/settings/providers/settings_notifier.dart`, `lib/features/home/home_page.dart`, `lib/features/events/widgets/event_detail_sheet.dart`, `lib/features/places/providers/places_notifier.dart`, `lib/features/assisted_care/assisted_care_home_page.dart`, `lib/features/settings/settings_page.dart`, `lib/features/announce/**`, `lib/l10n/**` · depends on: M12-1, M12-2
        Done: `AnnouncedDirections` (single-flight; opened/failed/busy) wraps every in-app maps hand-off (Home, Event detail, Assisted Care, Places); Settings switch after Leave-by alerts; `setAnnounceDestination` (daa7737)
  - [x] **M12-4** Siri/CarPlay: add the `announce` flag to the snapshot and its publisher; Swift speaks before opening maps when it is on · agent: api-integrator · files: `ios/Runner/AppIntents/**`, `ios/Runner/CarPlay/**`, `ios/Runner.xcodeproj/project.pbxproj`, `lib/data/siri/**`, `lib/features/siri/**`, `docs/integrations/siri.md` · depends on: M12-1, M12-2, M12-7, M12-8
        Done: snapshot `announce` + per-entry `announcement` (Dart builds via `buildAnnouncement`, `SiriSnapshotSync` computes concurrently only when on, latest state wins); Siri dialog = sentence, CarPlay speaks via `CarPlayAnnouncer` then opens Maps; docs/integrations/siri.md updated; analyze, siri tests, iOS debug build OK (afe44be, fa2bf9e)
  - [x] **M12-5** Tests · agent: test-writer · files: `test/data/announce/**`, `test/features/**` · depends on: M12-3, M12-4, M12-7, M12-8
        Done: 353 new tests (speech, short address, coordinates, buildAnnouncement, geocoder cache, TTS announcer, AnnouncedDirections, callers, Settings row, Siri/CarPlay snapshot, stale-geocode race); `announce_fixtures.dart` overrides the announcer and geocoder in shared harnesses (fixed the 5 failing places go tests); full suite and analyze green, no bugs found (d8d13c9, bdd70c0)
  - [x] **M12-6** `tester` → `code-reviewer` → PR · agent: PM · files: `docs/tasks.md` · depends on: M12-5
        Done: tester PASS (analyze clean, 2825 pass / 10 pre-existing skips, timer tests stable x3, iOS + APK builds OK); code-reviewer 3 scoped reviews (APPROVE, APPROVE, CHANGES REQUESTED) → fixes → re-review APPROVE; integration-verifier not required (no auth/signing/env; manifest `<queries>` + CocoaPods only); PR opened

### M13: Live travel times (ETA)
- **Goal:** real ETAs and leave-by times for events and stops, replacing `NoEtaEstimator`.
- **Decided (Marcus, 2026-11-15):** iOS uses Apple MapKit (`MKDirections`, with traffic) via a native channel. Android uses open-source OSM routing with **no traffic** (accepted Android drawback): OpenRouteService behind a proxy endpoint on `fenna.tech/api` (key `ORS_API_KEY` in Vercel env, already created; never in the app). Self-hosted Valhalla later if volume grows. Caching as Swift: 10 min per (destination, mode, ~500 m origin cell), 2 min within 30 min of an event; identical in-flight requests share one call; max 3 concurrent.
- **Reference:** Swift `NavigateMyDay/Data/Navigation/TravelEstimator.swift`.
- **Decided (Marcus, 2026-11-16):** location via the `geolocator` package (foreground, while-in-use). The proxy lives at `/api/nmd/eta` under the existing `NMD_API_BASE_URL` (no new app env key), requires the `X-Device-Id` header the app already sends, and is rate limited per device and per IP. The location prompt happens in onboarding: the existing Location switch on the permissions step (S0) calls `PermissionService.requestLocation`, which M13-1 makes real; ETA code never prompts, and without permission ETAs are unknown (`null`).
- **Needs:** location permission (foreground) — real permission service for location lands here; the proxy endpoint in the fenna.tech repo (PM drafts the handler).
- **Open (design, for the redesign):** an Android "times exclude traffic" note.
- **Subtasks:**
  - [x] **M13-1** Location: real location permission + current position service (replace the "unknown" location part of `PermissionService`) · agent: api-integrator · files: `pubspec.yaml`, `lib/data/location/**`, `lib/data/permissions/**`, `ios/Runner/Info.plist`, `android/app/src/main/AndroidManifest.xml` · depends on: —
        Done: geolocator ^14.1.2; `LocationService`/`GeolocatorLocationService` (2 min cache, single-flight, never prompts), `LocationAwarePermissionService` decorator; live classes injected via `locationLiveOverrides()` (EventKit pattern, build.yaml generator limit); location provider stays a plain `Provider`; Info.plist when-in-use string, Android coarse+fine (1b5e092)
  - [x] **M13-0** Async `EtaEstimator` contract (`Future<int?> estimateMinutes(...)`), callers adapted with no behavior change (`NoEtaEstimator`/demo fake) · agent: api-integrator · files: `lib/data/eta/eta_estimator.dart`, `lib/data/eta/no_eta_estimator.dart`, `lib/data/fakes/fixed_eta_estimator.dart`, `lib/features/events/providers/events_provider.dart` · depends on: —
        Done: `EtaEstimator` async; fakes return `SynchronousFuture`; `EventsNotifier` keeps sync `etaMinutes`/`etaMinutesFor` via a (destination, mode) memo that publishes when async results land (1826d01)
  - [x] **M13-2** iOS MapKit estimator via channel `nmd/eta` · agent: api-integrator · files: `ios/Runner/EtaChannel.swift`, `ios/Runner.xcodeproj/project.pbxproj`, `ios/Runner/AppDelegate.swift`, `lib/data/eta/mapkit_eta_estimator.dart` · depends on: M13-0
        Done: `MapKitRouteTimeSource` + `ios/Runner/EtaChannel.swift` (`MKDirections.calculateETA`, traffic-aware driving, 10 s timeout, errors → null); swiftc typecheck only, full iOS build pending (758be96)
  - [x] **M13-3** Draft the fenna.tech proxy handler (`/api/nmd/eta`: ORS directions, server-side key, rate limit, cache headers) for Marcus to deploy · agent: api-integrator · files: `docs/integrations/eta-proxy.md` · depends on: —
        Done: `docs/integrations/eta-proxy.md`: contract, Next.js route handler, Upstash rate limit (needs `UPSTASH_REDIS_REST_URL`/`_TOKEN`), deploy steps, curl smoke tests; error bodies `{error, code}` (18cc556)
  - [x] **M13-4** Android ORS-proxy estimator · agent: api-integrator · files: `lib/data/eta/ors_eta_estimator.dart`, `lib/core/config/app_env.dart`, `env/*.example.json` · depends on: M13-0, M13-3
        Done: `RouteTimeSource`/`GeoPoint` interface; `OrsRouteTimeSource` over the existing NMD dio (no group token), transit → null, Retry-After backoff (a2a652b)
  - [x] **M13-5** Caching / single-flight / concurrency layer over both estimators, and provider selection per platform · agent: api-integrator · files: `lib/data/eta/eta_estimator_provider.dart`, `lib/data/eta/caching_eta_estimator.dart` · depends on: M13-2, M13-4
        Done: `CachingEtaEstimator` (10/2 min result TTL, 24 h/1 h geocode cache, single-flight, max 3 concurrent) selected per platform via `etaLiveOverrides()` (MapKit iOS, ORS Android) and wired in `main()` with `locationLiveOverrides()`; added `AddressGeocoder.coordinates` (`locationFromAddress`) and `EtaEstimator` `eventStart` (d5cd55f)
  - [x] **M13-6** Wire async ETAs into Events, Home, Assisted Care (loading state, null = unknown) · agent: feature-builder · files: `lib/features/{events,home,assisted_care}/**` · depends on: M13-5, M13-1
        Done: `Events.etaMinutesFor(eventStart:)` with a 2 min stale-while-revalidate memo (pending shows nothing), Home passes stop start, `AnnouncedDirections` and Siri sync pass `CurrentAreaResolver`; Assisted Care untouched (no ETA, AC-R8) (d4897de)
  - [x] **M13-7** Tests · agent: test-writer · files: `test/data/eta/**`, `test/data/location/**`, `test/features/**` · depends on: M13-6
        Done: ~281 tests: caching estimator (TTLs, cells, single flight, concurrency, cap), ORS/MapKit sources, flavor/platform selection, geolocator service and permission, location-aware permission service, geocoder `coordinates`, out-of-area suffix and area resolver, Events ETA memo, Home stops, announce and Siri area; 1 skipped for a BUG: ORS source requests `eta` without a leading slash (`/api/nmdeta` under the default base URL) (83213ad)
  - [x] **M13-8** `tester` → `integration-verifier` (location permission strings, no key in app) → `code-reviewer` → PR · agent: PM · files: `docs/tasks.md` · depends on: M13-7
        Done: tester 3187 pass / 0 fail / 10 pre-existing skips, iOS sim + Android debug builds OK; integration-verifier READY; code-reviewer APPROVE x2 + re-review (fixes 35bc8bd, 77ad7d1, 65c6838, 58424d4; tests b2d983d); ORS path bug fixed (226fae6)
  - [x] **M13-9** Out-of-area announce (M12 follow-up, Marcus 2026-11-16): when the destination's province/state or country (from the M12 geocoder result) differs from the user's current one (reverse-geocoded position from M13-1, cached), the announcement adds it ("…, Seattle, Washington" / "…, Vancouver, British Columbia, Canada") · agent: api-integrator · files: `lib/data/announce/**`, `lib/features/siri/**` · depends on: M13-1
        Done: `CurrentAreaResolver` (30 min cache, 1.5 s budget), pure `outOfAreaSuffix`, `buildAnnouncement(userArea:)`, `computeSiriAnnouncements(areaResolver:)`; callers wired in M13-6 (e69e24f)
- **Parallel:** M13-0 ∥ M13-1 ∥ M13-3; then M13-2 ∥ M13-4 (M13-1 edits `Info.plist`, M13-2 edits `project.pbxproj` and `AppDelegate.swift`: no overlap).

### M14: Leave-by reminders and real OS permissions
- **Goal:** one local notification before leave-by for each upcoming event with a location.
- **Decided (Marcus, 2026-11-15):** default 10 minutes before leave-by, user-adjustable; no separate "leave now" alert; **local notifications + background refresh** first (server push only later, if testers report late/missed reminders). Calendar data stays on device.
- **Reference:** Swift `AppModel.swift` (reminder scheduling), `NavigateMyDayTests/BackgroundRefreshTests.swift` (15–60 min cadence).
- **Decided (Marcus, 2026-11-16):** lead-time choices 5/10/15/20/30 min (default 10); the existing "Leave-by reminders" toggle is the master switch (off cancels all pending, on schedules); notification permission is requested the first time the toggle is turned on (denied → toggle shows a link to OS settings); dependencies approved: `flutter_local_notifications`, `timezone`, `flutter_timezone`, `workmanager`. Android: AGP 9.1.0 → 9.1.1+ and compileSdk 36 → 37, which `flutter_local_notifications` 23 requires (Marcus, 2026-11-16).
- **Subtasks:**
  - [x] **M14-1** Notification permission + scheduling service (`flutter_local_notifications` recommended), real notification part of `PermissionService` · agent: api-integrator · files: `pubspec.yaml`, `lib/data/notifications/**`, `lib/data/permissions/**`, `ios/Runner/AppDelegate.swift`, `android/app/src/main/AndroidManifest.xml` · depends on: —
        Done: `NotificationScheduler` (flutter_local_notifications + timezone, inexact scheduling), fake/no-op variants, live override, `NotificationAwarePermissionService`; iOS delegate, Android receivers + desugaring
  - [x] **M14-2** Lead-time setting (persisted, default 10) · agent: api-integrator · files: `lib/data/settings/**` · depends on: —
        Done: `AppSettings.leaveByLeadMinutes` (choices 5/10/15/20/30, default 10), drift column + schema v5 migration, repo normalizes on read
  - [x] **M14-3** Reminder planner: from events + ETAs + lead time → the set of scheduled notifications; reschedule on change; cancel removed/past · agent: api-integrator · files: `lib/data/reminders/**` · depends on: M14-1, M14-2
        Done: `planReminders` (pure, RM-2..RM-6) plus `ReminderSync` (RM-1, RM-7..RM-9, serialized, last call wins) and `reminderSyncProvider` in `lib/data/reminders/`; copy via `ReminderCopy` and arb keys `reminderTitle`/`reminderBody`
  - [x] **M14-4** Background refresh (iOS BGAppRefresh, Android WorkManager) that re-syncs and reschedules · agent: api-integrator · files: `pubspec.yaml`, `lib/data/background/**`, `ios/Runner/Info.plist`, `AppDelegate.swift`, `android/**` · depends on: M14-3
        Done: `workmanager` periodic refresh (30 min, `tech.fenna.navigatemyday.refresh`) re-syncs calendars (cache fallback; Apple via cache) and reschedules; shared `liveOverrides()`; AGP 9.1.1 + compileSdk 37
  - [x] **M14-5** Settings: lead-time picker; notification permission prompt flow; tapping a reminder opens the event · agent: feature-builder · files: `lib/features/settings/**`, `lib/features/events/**`, `lib/l10n/app_en.arb` · depends on: M14-3
        Done: "Remind me" lead-time picker, permission request on toggle-on (recovery sheet when refused, inline Allow hint), `ReminderCoordinator` foreground sync, reminder tap opens the event (cold start included)
  - [x] **M14-6** Tests (planner rules incl. DST/time-zone, all-day skipped, reschedule) · agent: test-writer · files: `test/data/reminders/**`, `test/data/notifications/**`, `test/features/settings/**` · depends on: M14-4, M14-5
        Done: 189 tests for the planner (RM-2..6, DST/time zones), `ReminderSync` (RM-1, 7..10, serialization), background runner and registration, notification fakes and permission decorator, lead-time persistence, Settings leave-by UI and reminder tap to event; no bugs found
  - [x] **M14-7** `tester` → `integration-verifier` (permissions, background modes) → `code-reviewer` → PR · agent: PM · files: `docs/tasks.md` · depends on: M14-6
        Done: tester 3451 passed / 10 skipped, integration-verifier READY, code-reviewer APPROVE (2 scoped reviews + re-reviews after fixes)

### M15: Leftover l10n/token debt
- **Goal:** finish what the migrations left: no hard-coded user strings or spacing in these files.
- **Subtasks:**
  - [x] **M15-1** `lib/app/app_shell.dart` tab labels → l10n, literals → tokens · agent: feature-builder · files: `lib/app/app_shell.dart`, `lib/l10n/app_en.arb` · depends on: —
        Done: tab labels localized (`navTabNextUp`, `navTabEvents`, reused `placesTitle`/`settingsTitle`), border width → `AppStroke.hairline`; nav-bar metrics tokenized in a follow-up
  - [x] **M15-2** Move `events_strings.dart`, `home_strings.dart`, `group_strings.dart` (`TODO(M5)`) into the arb and delete them · agent: quick-edit · files: those three files, their importers, `lib/l10n/app_en.arb` · depends on: M15-1 (arb)
        Done: the three `*_strings.dart` files deleted; 31 arb keys (events/home/groups), `groupFailureMessage`, importers and tests use `AppLocalizations`
  - [x] **M15-3** Remove dead `AppEnv` keys and their `env/*.example.json` entries (verify no readers) · agent: api-integrator · files: `lib/core/config/app_env.dart`, `env/*.example.json` · depends on: —
        Done: removed unused `GOOGLE_MAPS_API_KEY` (`AppEnv.googleMapsApiKey`) and its example entries; all other keys have readers
  - [x] **M15-4** Pre-existing a11y: Events header overflow at 2.0 text scale; 44 dp buttons in event editor/detail sheets; Maps-failed SnackBar hidden behind the detail sheet · agent: feature-builder · files: `lib/features/events/**` · depends on: M15-2 (shares `lib/features/events/**`)
        Done: Events header title now flexes (2 lines, ellipsis) so it fits at 2.0 text scale, editor and detail sheet controls have 48 dp targets via `AppSizes.minTapTarget`, and the detail sheet has its own messenger so the Maps-failed SnackBar shows above it.
  - [x] **M15-5** Tests updated (unskip the header-overflow test) · agent: test-writer · files: `test/**` · depends on: M15-1..4
        Done: header overflow test unskipped (320 dp, 2.0 scale); detail sheet tap target guidelines and 48 dp sizes, Maps-failed SnackBar hit-test above the sheet, sheet dismissal and semantics, tab labels and `groupFailureMessage` (16 variants) covered; 2 bugs found (editor title field 46 dp, nav bar 1 px overflow at 2.0 scale), fixed in `82ef9ee` and their tests unskipped
  - [x] **M15-6** `tester` → `code-reviewer` → PR · agent: PM · files: `docs/tasks.md` · depends on: M15-5
        Done: tester 3481 passed / 9 skipped, integration-verifier READY (env key removal), code-reviewer APPROVE + re-review after fixes

### D1: Redesign storyboard (navigation, color, branding)
- **Goal:** design-only (Figma + `docs/design/redesign/`, nothing under `lib/`): explore navigation without a bottom bar, an earth-tone default theme plus alternates, and logo concepts, so Marcus can choose before any build task.
- **Decided (Marcus, 2026-11-16):** navigation is either a **floating** bar (detached pill, not edge-docked) or **no bar at all**: 3 contrasting clickable options (1 floating-bar, 2 no-bar) after Mobbin research; earth tones are the default theme, plus 3 user-selectable alternates (Settings → Appearance), each light and dark; Branding page refines the legacy route-and-stops mark (2–3 refinements) plus 3–4 fresh directions; research runs through the connected claude.ai Mobbin connector (the project Mobbin MCP is not authorized). Baseline: Figma page "Current State" (`docs/design/current-state/flow.md`).
- **Decided after review (Marcus, 2026-11-16):**
  - **Navigation:** floating pill (Option A family) that **auto-hides** after a few seconds of inactivity and returns on any tap (the tap still acts on content). It never hides with VoiceOver/TalkBack on, follows Reduce Motion, and never hides while a sheet or keyboard is open. Order: **Places | Home | Events**, Home in the middle and the default.
  - **Settings:** a header gear icon on Home opens Settings; Groups is reached from Settings.
  - **Home:** pinned places shown as pills.
  - **Create place:** the user picks a name, an address and an icon.
  - **Themes:** Earth (default) plus Forest, Coast and Dusk, all selectable in Appearance, each in light and dark.
  - **Colour calls (tokens.md):** accepted all three. Dark `primaryFill` is a light accent with a dark label; badges are retuned to the earth family; Earth/Forest status colours rely on icon + label under CVD.
  - **Logo:** **F1 Sunrise with a stop** (Branding `95:2`).
  - **Icons:** **Phosphor** (`phosphor_flutter`, MIT) replaces CupertinoIcons in the redesign: regular weight by default, fill for selected states. The dependency is approved; there was no comparison page.
  - **Mocks:** the exploration pages stay unchanged. The finalized redesign gets a new Figma page (next task).
- **Subtasks:**
  - [x] **D1-1** Navigation context: what every route, deep link (reminder tap, join links), Assisted Care no-bar mode, Siri and CarPlay need from navigation · agent: app-bridge · files: `docs/design/redesign/context.md` · depends on: —
        Done: `context.md` with NC-1..NC-16 must-haves (deep links, Assisted Care precedent, back/a11y gaps, routing constraints); app-map.md found stale
  - [x] **D1-2** Mobbin research: iOS floating tab bars and navigation without a tab bar (planner, calendar, maps, travel apps) · agent: ui-researcher brief via a research agent (connected Mobbin) · files: `docs/design/redesign/research.md` · depends on: —
        Done: `research.md`: 18 Mobbin searches, ~55 cited screens, 7 pattern families; recommends floating 3-tab pill, "today" feed, home hub
  - [x] **D1-3** Palettes: Earth (default) + 3 alternates, light and dark, semantic roles mapped to `AppPalette`, measured contrast · agent: color-designer · files: `docs/design/redesign/tokens.md` · depends on: —
        Done: `tokens.md`: Earth (default), Forest, Coast, Dusk × light/dark, 35 roles + `navSurface`/`navShadow`, contrast all passing, CVD notes, Figma variable plan; 3 PRODUCT DECISIONs deferred to D1-6
  - [x] **D1-4** Branding page: logo refinements + new directions, app icon / wordmark / small sizes, in the Earth palette · agent: canvas-designer · files: Figma page "Branding", `docs/design/redesign/branding.md` · depends on: D1-3
        Done: Figma page "Branding" (`93:16`): current mark + R1–R3 refinements + F1–F4 new directions, theme variants; designer picks R2, F4 (`7fc239d`)
  - [x] **D1-5** Navigation decision storyboard: 3 no-bar options as clickable prototypes on the core screens, in the Earth palette, plus a theme swatch frame · agent: canvas-designer · files: Figma page "Redesign – Navigation", `docs/design/redesign/flow.md` · depends on: D1-1, D1-2, D1-3
        Done: Figma page "Redesign – Navigation" (`94:519`): options A floating pill, B today feed, C hub (11 frames each, 148 links), `Theme` variables (4 schemes × light/dark), swatches, decision frame (`0f5cdaa`)
  - [x] **D1-6** Marcus picks navigation option, palettes and logo; record decisions; open the design PR · agent: PM · files: `docs/tasks.md`, `docs/design/redesign/*` · depends on: D1-4, D1-5
        Done: decisions recorded above; design PR pending the finalized page

### R-series: v2 redesign build (from Figma page `v2`)
Source of truth: Figma page `v2` (`114:2`), `docs/design/v2/brief.md`, `docs/design/v2/flow.md`, `docs/design/redesign/tokens.md`, `docs/design/redesign/context.md` (NC-1..NC-16). Design decisions are in D1 above. The legacy Swift app is not a reference for any of this.
- **Decided (Marcus, 2026-11-16, v2 review):**
  - Events editor has **no all-day toggle** (spec D3 stands; remove the row from v2 during R0).
  - Save is **disabled until there is a title** (replaces R29's error).
  - A last group owner sees **"Delete the group instead"** (with confirmation) rather than an owner-transfer screen.
  - Group roles (Owner/Editor/Viewer) **are shown** to users.
- **Decided (Marcus, 2026-11-16, R0 feasibility, `docs/design/v2/feasibility.md` PD-1..PD-13):**
  - **Routing:** `go_router` with `StatefulShellRoute` (dependency approved; adopted in R3).
  - **Places:** shared places can be pinned (local pin table). Places keeps search and the shared section; the Siri phrase and "Move to group" stay in the editor. "+ Pin" opens a pick-a-place sheet; the default icon is a map pin.
  - **Groups:** non-owners see their role only (no member list or count). Join keeps prefill + tap Join and the viewer choice.
  - **Events:** end-before-start keeps the silent fix (R31/R32). Delete uses a delayed delete with Undo. The Notes field is dropped.
  - **Leave-by:** Home and event detail show "Leave by", hidden when there is no ETA (reverses H-R16).
  - **Assisted Care:** the no-bar mode stays one screen. "Show page bar" becomes "Show navigation pill". A reminder tap opens the event sheet there. The unused simple-display toggle is dropped.
  - **Onboarding:** keeps "Join a shared group" and asks for notification permission as a step. The coach mark shows on fresh installs only.
  - **Starting directions:** the sheet always shows. The mock map is dropped and real Maps opens.
  - **About and logos:** `package_info_plus` is approved for the version number. Use official Apple/Google/Microsoft logos as assets. The privacy row stays hidden until Marcus gives a URL.
- **Decided (Marcus, 2026-11-16, spec open items):**
  - **Hero ETA (OI-1):** "Live ETA n min" on iOS when driving; "ETA n min" otherwise. No "updated" age.
  - **Default calendar (OI-4):** a "Default for new events" row in Settings → Calendars, chosen among the checked, writable calendars.
  - **Places Save (OI-5):** disabled until name and address are valid.
  - **Places filter chips (OI-2):** dropped.
  - **"+ Pin" with nothing to pin (OI-3):** shows an empty message and an "Add a place" button.
  - **Notifications "Not now" in onboarding (OI-6):** reminders stay on, and Settings shows the "Allow notifications" banner.
  - **Pill guard:** auto-detect assistive tech, plus an "Always show navigation" toggle (Settings → Appearance) that turns auto-hide off.
  - **Undo window:** a pending delete hides the event everywhere (Home, reminders, Siri). Undo restores it and re-plans its reminder.
- **Decided (2026-11-16, R0-3 accessibility audit `docs/design/v2/a11y.md`):**
  - The PM accepts the audit's three vetoes:
    - A hidden pill stays in the semantics tree, keeps its actions and is restored by focus. It uses no `IgnorePointer`.
    - Events use native date/time pickers.
    - The hero ETA chip fill becomes `scrim` at 0.20.
  - **Marcus PD-A1:** "Always show navigation" also keeps Undo/Retry toasts open until they are dismissed.
  - **Marcus PD-A2:** "Announce destination" goes through the screen reader (`sendAnnouncement`) while one is running.
- **Privacy URL (Marcus):** https://www.fenna.tech/apps/navigate/privacy. The About & support Privacy row links here.
- **App icon assets:** R0-4 exports the F1 SVG masters from Figma into `assets/branding/`. R9-3 adds `scripts/build_assets.sh` (rsvg-convert + ImageMagick) to generate every iOS/Android icon and launch asset. There is no manual export and no `flutter_launcher_icons`.
- **Schema versions:** each task that adds drift columns bumps the schema in merge order (R1 → v6, then R5-1, then the coach-mark flag). Rebase onto the latest schema before bumping.

### R0: v2 specs
- **Goal:** turn the v2 Figma flows into checkable specs before any build.
- **Subtasks:**
  - [x] **R0-1** Feasibility of v2 against the code: data each screen needs, new model fields (place `icon`, `pinned`, `pinOrder`), the delete-group endpoint, theme scheme persistence; output `NEEDS API` / `CONFLICT` items · agent: app-bridge (feasibility) · files: `docs/design/v2/feasibility.md` · depends on: —
        Done: `feasibility.md`: 94 rows (55 OK, 17 NEEDS MODEL, 3 NEEDS API, 15 CONFLICT, 2 new component, 2 PD), 13 PDs, 13 FIGMA CHANGE items
  - [x] **R0-2** Behavior rules per area (shell/nav, home, places, events, settings, groups, onboarding, start directions, system states) with rule IDs (V-NAV-n, V-HOME-n, …), all screen states, and layout specs; apply the four review decisions above · agent: ui-layout-engineer · files: `docs/design/v2/spec.md` · depends on: R0-1
        Done: `docs/design/v2/spec.md`: 195 behavior rules (V-GLB 12, V-NAV 27, V-HOME 19, V-PL 23, V-EV 25, V-SET 20, V-GR 21, V-ONB 16, V-DIR 10, V-SYS 12, V-AC 10) with the go_router route table, per-area old-rule mapping, component mapping, 20 FIGMA CHANGE items and 6 open items; questions for app-bridge in `questions.md`
  - [x] **R0-3** Accessibility audit (veto): pill auto-hide guards, semantics/position for the pill, focus order, 48 dp targets, text scaling, sheets and toasts announcements, Reduce Motion · agent: a11y-designer · files: `docs/design/v2/a11y.md` · depends on: R0-2
        Done: `docs/design/v2/a11y.md`: verdict BLOCK with 3 vetoes (hidden-pill semantics in V-NAV-10/11, custom date/time wheels in V-EV-14, hero ETA chip contrast 3.7 to 4.0), 122 rules, 25 SPEC CHANGE, 13 FIGMA CHANGE, 2 PRODUCT DECISION
  - [x] **R0-4** Figma fixes from R0-1..3 (`FIGMA CHANGE:` items, remove the all-day row) · agent: canvas-designer · files: Figma page `v2`, `docs/design/v2/flow.md` · depends on: R0-3
        Done: 31 FIGMA CHANGE items, a11y vetoes and component asks applied on page v2 (3 parallel canvas-designers + component pass); F1 SVG masters in `assets/branding/`
  - [x] **R0-5** PM: resolve `NEEDS API`/`CONFLICT`/`PRODUCT DECISION` items with Marcus, refresh `docs/app-map.md` (stale on deep links and notifications), open PR · agent: PM · files: `docs/tasks.md`, `docs/app-map.md` · depends on: R0-4
        Done: decisions recorded; `docs/app-map.md` rewritten against the code; `AGENTS.md` dependencies and data domains corrected; PR opened

### R1: Theme foundation
- **Goal:** the four schemes in code, selectable and persisted; no screen redesign yet.
- **Decided (Marcus, 2026-11-16):** started stacked on the unmerged design branch `feature/redesign-storyboard` (PR #28), in parallel with R0; the PR targets that branch. Earth default, Forest/Coast/Dusk selectable; all three color-designer calls accepted (dark `primaryFill` = light accent + dark `primaryForeground`; retuned badges; Earth/Forest status relies on icon + label under CVD). Type scale from the v2 sizes in `docs/design/v2/flow.md` (34/32/30/22/20/17/16/15/14/13/12 + `text/section-label`), platform system font (Inter was a Figma stand-in). Setting is enum `AppColorScheme { earth, forest, coast, dusk }`, default earth, drift schema v6 with a migration test. R1-4's Appearance row is temporary (full redesign in R7).
- **Subtasks:**
  - [x] **R1-1** `AppPalette` instances for Earth/Forest/Coast/Dusk × light/dark per `tokens.md`, plus the roles `navSurface`/`navShadow`; the dark `primaryFill` model; retuned badges · agent: feature-builder · files: `lib/theme/**` · depends on: —
        Done: `AppPalette` has 37 roles (+`navSurface`/`navShadow`); eight instances `earthLight`…`duskDark` from tokens.md; `light`/`dark` alias Earth
  - [x] **R1-2** Persisted `colorScheme` setting (enum, default Earth; drift schema bump) · agent: api-integrator · files: `lib/data/settings/**`, `lib/data/db/**` · depends on: —
        Done: `colorScheme` (earth/forest/coast/dusk, default earth) persisted in drift, schema v6 with migration and tests.
  - [x] **R1-3** Type scale and spacing tokens from the v2 text styles (`text/section-label` and the others) · agent: feature-builder · files: `lib/theme/**` · depends on: R1-1
        Done: `AppFontSize` (v2 sizes 12–34), `AppTextStyles.sectionLabel`, `AppPalette.of(scheme, brightness)`, `AppTheme.build(scheme, brightness)`; TextTheme slots unchanged, system font; no new spacing tokens (v2 uses the existing scale)
  - [x] **R1-4** Root wiring: `MaterialApp` reads the scheme and mode; a temporary scheme row in Appearance (the full Appearance redesign is R7) · agent: feature-builder · files: `lib/app/**`, `lib/main.dart`, `lib/features/settings/appearance_page.dart`, `lib/l10n/app_en.arb` · depends on: R1-1, R1-2
        Done: MaterialApp builds light/dark themes from settings.colorScheme; temporary scheme picker (CupertinoSlidingSegmentedControl) added to Appearance with l10n keys and SettingsNotifier.setColorScheme.
  - [x] **R1-5** Tests (palette contrast rules, setting migration, scheme switch) → tester → code-reviewer → PR · agent: test-writer, then PM · files: `test/theme/**`, `test/data/settings/**` · depends on: R1-3, R1-4, R1-6
        Done: palette values/contrast/theme-builder/type-scale tests (`test/theme/app_palette_v2_test.dart`), picker + scheme-switch widget tests (`test/features/settings/settings_color_scheme_test.dart`); migration tests came with R1-2; tester 3829 pass / 9 pre-existing skips; code-reviewer APPROVE (d9ad076, 6849d36)
  - [x] **R1-6** Call sites with a white label on `primaryFill` (`onAccent`/`Colors.white`) switch to `primaryForeground`; the warning-filled action button switches to the tint model (`warningSoft` + `warning`), per tokens.md 3.1 · agent: feature-builder · files: `lib/features/places/places_page.dart`, `lib/features/events/widgets/event_detail_sheet.dart`, `lib/features/groups/groups_hub_page.dart`, `lib/features/groups/widgets/group_invite_members_sheet.dart`, `lib/features/settings/calendar_picker_page.dart` · depends on: —
        Done: white labels on `primaryFill` (places, event detail, groups hub, invite sheet) now `primaryForeground`; calendar-picker warning button is `warningSoft` + `warning`

### R2: Icons and shared components
- **Goal:** Phosphor everywhere, plus the v2 component library as Flutter widgets mapped to the Figma components.
- **Decided (Marcus, D1 / R2 brief, 2026-11-17):** `phosphor_flutter` approved; Regular by default, Fill for selected or active. Shared widgets live in `lib/ui/`. Out of scope: the nav pill and auto-hide (R3), feature screen restyles (R4–R9), converting existing widgets beyond the icon swap, the official Apple/Google/Microsoft logos (R7/R9 assets). The R0 a11y audit isn't pushed yet, so spec.md (R0 branch, section 12 and V-SYS) is the contract; Marcus runs a follow-up if `a11y.md` changes anything.
- **Decided (PM, 2026-11-17):**
  - `AppIcons` (`lib/theme/app_icons.dart`): one semantic `AppIcon` per use with `regular` + `fill` Phosphor constants (`PhosphorIconsRegular`/`PhosphorIconsFill`, const for icon tree-shaking), a `mirrorInRtl` flag for directional glyphs, and `AppIcons.placeIcon(key)` for the 16 V-PL-12 picker keys (unknown/null → map pin). Status glyphs (success, warning, error) and selected/on states use `fill`; everything else `regular`. `cupertino_icons` is removed from `pubspec.yaml` once unused.
  - Section 12 components built in R2: `AppButton`, `AppSwitch`, `AppSegmented`, `AppRadioRow`, `AppCheckboxRow`, `AppChip`, `AppField`, `StepProgress`, `LargeTitleBar`, `SheetContainer`, `SheetWithActions`, `AppBanner`, `AppToast`/`ToastHost`/`ToastController`, `AppSkeleton`, `PlacePill`/`AddPinPill`, `PinButton`, `EventRow`, `PlaceRow`, `SettingRow`, `SettingsToggleRow`, `ThemeCard`, `IconPickerCell`, `SuggestionRow`, `InviteQr`, `TorchButton`, `RoleChip`, `AvatarInitial`. Deferred: `NavPill` and `CoachMark` (R3, anchored to the pill), `HomeHeader` and `HeroNextStop` (R4, need Home's ETA states), `DateTimeChip` (R6, events-local per spec), `StartDirectionsSheet` (R10-1).
  - New tokens only where these widgets need them: `AppRadius.xxl`/`sheet`, `AppSizes` component sizes, `AppMotion` durations/curves/timers/press scale, `AppOpacity`, `AppTextStyles.largeTitle`/`rowTitle`/`sheetTitle`/`buttonLabel`. Widget strings in `app_en.arb` under the `ui` prefix.
  - Icon-finder updates in existing tests go to `test-writer` (R2-1b) so `feature-builder` never edits tests.
- **Subtasks:**
  - [x] **R2-1** Add `phosphor_flutter` (approved). Build an icon map `lib/theme/app_icons.dart` (regular + fill), then replace every `CupertinoIcons` use · agent: feature-builder · files: `pubspec.yaml`, `lib/theme/app_icons.dart`, all icon call sites · depends on: —
        Done: All 133 CupertinoIcons uses in 21 files now go through the new AppIcons map (Phosphor); placeOff uses mapPinLine because the package has no slash pin; cupertino_icons removed. Phosphor fonts then vendored (the package doesn't compile on Flutter 3.47) (681c185, 311fe01)
  - [x] **R2-1b** Update existing tests that find icons by `CupertinoIcons` to the `AppIcons` glyphs · agent: test-writer · files: `test/features/**` (icon finders only) · depends on: R2-1
        Done: 16 test files find `AppIcons` glyphs; no `CupertinoIcons` left in `test/` (fa225b4)
  - [x] **R2-2** Shared widgets in `lib/ui/` (decide the folder in the work order): buttons (4 kinds × states), toggle row, segmented, radio/checkbox rows, chip, field, `SheetWithActions`, sheet container, banner, toast host, skeletons, large-title app bar, role chip, avatar initial, icon picker cell · agent: feature-builder (several parallel slices) · files: `lib/ui/**` · depends on: R2-1
        Done: tokens + `ui` strings (2d7b3cd); 31 widget files in `lib/ui/` plus barrel `ui.dart` in 8 slices (6c98388, 707547f, fee4bd3, d3ced4a, 1656ccd, bea42d8, 3bd14c9, ffb36ae, 1d6bab7); RTL mirroring via glyphs (809329d)
  - [x] **R2-3** Widget and golden tests for every shared widget (light/dark, 1.3× text) → tester → code-reviewer → PR · agent: test-writer, then PM · files: `test/ui/**` · depends on: R2-2
        Done: `test/ui` harness, guards, widget/a11y tests and 20 goldens (5751792..c3ab13e); 4 bugs fixed by bug-fixer; R0 a11y audit applied to the shared widgets (4300031..a94c520); reviews A APPROVE, B/C fixed and re-reviewed APPROVE; analyze clean, 4566 + 12 tests pass, 9 pre-existing skips

### R3: App shell and navigation
- **Contract:** `docs/design/v2/spec.md` section 2 (V-NAV-1..28, route table 2.1, back 2.2, pill visibility 2.4), section 11 (V-AC-2..4, V-AC-10); `docs/design/v2/a11y.md` D-1 and A11Y-NAV-1..12.
- **Decided (Marcus, 2026-11-16):**
  - Routing: `go_router` with `StatefulShellRoute.indexedStack` (PD, dependency approved).
  - The coach mark moves to **R9** (with its `coachMarkSeen` flag, keeping the schema order). R3 only leaves a "hold the pill visible" hook for it.
  - R3 adds the persisted `alwaysShowNavigation` setting (drift schema **v7**; R5-1 bumps after it), a temporary toggle row in Appearance (R7 restyles it), and wires it into the pill timer and persistent toasts. "Show page bar" is renamed "Show navigation pill" (copy only; column unchanged).
  - Route scope: shell branches, `/onboarding`, `/home/settings`, `/home/settings/groups`, `/join/:code`, and the reminder entries `/events/:id` and `/home/event/:id`. Settings subpages, the calendar picker and group detail stay `Navigator` pushes on the root navigator until R7/R8 convert them.
- **Decided (PM, 2026-11-16):**
  - `/events/:id`, `/home/event/:id` and `/join/:code` are entry routes handled in the router `redirect`: they store the id or code (shell-level `pendingReminderEventProvider` in `lib/app/`, existing `pendingJoinCodeProvider`) and redirect to `/events`, `/home` or `/home/settings/groups`. The shell opens the event detail sheet on the root navigator once the event is in `eventsProvider` (one refresh, then drop). `pendingEventIdProvider` and the Events page listener are removed.
  - Every `showModalBottomSheet` in `lib/features/**` and `lib/ui/` uses `useRootNavigator: true`, so sheets cover the pill (V-NAV-25).
  - `AppScrollReveal` (A11Y-GLB-12 focus reveal) is built with the lists it serves in R4–R6; R3 provides `NavPillClearance` and pads the existing branch roots with it.
  - Home gets a temporary 48 dp gear in its current header (R4 rebuilds the header).
- **Subtasks:**
  - [x] **R3-0** Persisted `alwaysShowNavigation` (bool, default false): table column, drift schema v7 + migration test, `AppSettings` field, repository mapping, `SettingsNotifier.setAlwaysShowNavigation` · agent: api-integrator · files: `lib/data/settings/**`, `lib/data/db/**`, `lib/features/settings/providers/settings_notifier.dart`, `test/data/settings/**`, `test/data/db/**` · depends on: —
        Done: `alwaysShowNavigation` (default false) persisted, drift schema v7 with migration + round-trip tests; `SettingsNotifier.setAlwaysShowNavigation` (058cdd5)
  - [x] **R3-1** Add `go_router`; `NavPill` widget (V-NAV-2..4, 10, 11, 15; A11Y-NAV-1..5, 9) with the hidden-pill hit-test render object; `NavPillClearance`; pill tokens and strings · agent: feature-builder · files: `pubspec.yaml`, `pubspec.lock`, `lib/ui/nav_pill.dart`, `lib/ui/nav_pill_clearance.dart`, `lib/ui/ui.dart`, `lib/theme/app_sizes.dart`, `lib/theme/app_motion.dart`, `lib/l10n/app_en.arb`, `lib/l10n/app_localizations*.dart` · depends on: —
        Done: `go_router` ^18.1.4; `NavPill` (hit-test gate, semantics tab roles, fade keeping semantics, text-scale sizing) and `NavPillClearance` in `lib/ui/`; `navPill*` tokens, `pillIdle`, nav alphas in `AppOpacity`; pill strings (102dd7b)
  - [x] **R3-2** Router and shell: `GoRouter` (routes, redirects, keys), shell with the three branches, pill auto-hide controller (V-NAV-9..12, 28), shell-level state (V-NAV-24), ToastHost, Android back (V-NAV-16), reminder and join link handling (V-NAV-18, 19, 22), `MaterialApp.router` · agent: feature-builder (effort high) · files: `lib/app/**`, `lib/main.dart` · depends on: R3-0, R3-1
        Done: `GoRouter` (`StatefulShellRoute.indexedStack`, redirects for onboarding/AC/entry routes), `AppShell` with pill auto-hide (`PillVisibilityController`), shell-level services, app-wide `ToastHost`, Android back, reminder/link entry via `goDismissingOverlays`; covered state from `ModalRoute.isCurrent` instead of an observer; A11Y-NAV-11 initial focus deferred to R6 (event sheet) and R8 (hub) (dec7b4a)
  - [x] **R3-3** Call sites: Home gear + empty-state branch links, AC gear, Settings Groups row, remove `pendingEventIdProvider`, `NavPillClearance` on branch roots, `useRootNavigator: true` on sheets, temporary "Always show navigation" row, "Show navigation pill" copy · agent: feature-builder · files: `lib/features/home/home_page.dart`, `lib/features/events/events_page.dart`, `lib/features/events/providers/pending_event_provider.dart` (delete), `lib/features/places/places_page.dart`, `lib/features/assisted_care/assisted_care_home_page.dart`, `lib/features/settings/settings_page.dart`, `lib/features/settings/appearance_page.dart`, files under `lib/features/**` and `lib/ui/sheet_container.dart` that call `showModalBottomSheet` (that argument only), `lib/l10n/app_en.arb`, `lib/l10n/app_localizations*.dart` · depends on: R3-1
        Done: Home gear + empty-state `goBranch`, AC gear and Settings Groups row via `context.go`, `pendingEventIdProvider` removed, `NavPillClearance` on branch roots, `useRootNavigator: true` on all 10 sheets, temporary "Always show navigation" row, "Show navigation pill" copy (64707f2)
  - [x] **R3-4** Tests for V-NAV/V-AC rules and A11Y-NAV, plus fixing existing tests broken by the shell change → tester → integration-verifier (deep links, reminder payload) → code-reviewer → PR · agent: test-writer, then PM · files: `test/app/**`, `test/ui/nav_pill*`, existing tests that pump `AppShell`, `HomePage(onSwitchTab:)` or `pendingEventIdProvider` · depends on: R3-2, R3-3
        Done: existing suite adapted (d4f67a3); pill/shell/router rule tests (d17029b) and review-fix regressions (737e9e0, a4b2100); tests found 4 shell bugs, fixed (84f4df0, 28a90c6, 3685e94); integration-verifier READY; code-reviewer A + B APPROVE, re-review APPROVE; analyze clean, 4733 pass, 17 skips (goldens on macOS + older known bugs)
- **Open (device checks, Marcus):** `a11y.md` section 8 items 1 and 2: which assistive tools set `accessibleNavigation` (VoiceOver, Switch Control, TalkBack, Switch Access) and the spoken pill label.

### R4: Home v2
- **Contract:** `docs/design/v2/spec.md` section 3 (V-HOME-1..19) plus V-NAV-14 / V-NAV-21; `docs/design/v2/a11y.md` A11Y-HOME-1..12 and A11Y-GLB-12; R-series decisions above (hero ETA OI-1, leave-by PD-6, ETA chip `scrim` 0.20).
- **Decided (Marcus, 2026-11-17):** R4 runs in parallel with R5 instead of waiting for R5-1; its dependency is R3 only. **R4-2** (pinned place pills row and "+ Pin") moves out of this PR into a follow-up (queue row R4-2, branch `feature/redesign-home-pins`) that depends on R5 merging, because it needs R5-1's place model (`icon`, `pinned`, `pinOrder`, `pinnedPlacesProvider`). R4 leaves the layout slot for the row ready and adds no place model or drift change (R5 owns `lib/data/places/**` and `lib/data/db/**`).
- **Decided (PM, 2026-11-17):**
  - `HomeHeader` and `HeroNextStop` (deferred from R2) live in `lib/ui/` (plain values, no feature imports); `AppScrollReveal` (A11Y-GLB-12) is built here in `lib/ui/app_scroll_reveal.dart` and used by Home; Places/Events adopt it in R5/R6.
  - ETA tri-state (M-7): `EtaReading` (pending / known / unavailable) from a new `Events.etaReadingFor`; `etaMinutesFor` delegates to it. `HomeStop.etaPending`. Loading (M-8): `HomeStopsState.isLoading` while calendar access is unread or the events cache has not emitted yet (`Events.hasLoadedCache`). Offline (M-9, Home only): the last refresh failed offline or by timeout, the same predicate as the Events page; the watchable sync-status model stays with R6.
  - Location-off banner shows when the location status is `denied`. Visual order header then banner (frames `141:5713`/`141:5805`); traversal reads the banner first (V-HOME-1) via semantic sort keys.
  - Hero and Later-today Directions keep today's hand-off until R10-1 builds the Starting directions sheet (V-DIR); the Home detail sheet (H-R29) is kept as is.
- **Subtasks:**
  - [x] **R4-0** ETA tri-state, cache-loaded flag, `HomeStop.etaPending`, `HomeStopsState.isLoading` · agent: feature-builder · files: `lib/features/events/providers/events_provider.dart`, `lib/data/eta/eta_reading.dart`, `lib/features/home/models/**`, `lib/features/home/providers/**` · depends on: —
        Done: `EtaReading` (pending/known/unavailable) via `Events.etaReadingFor`, `Events.hasLoadedCache` (true also with no calendars chosen), `HomeStop.etaPending`, `HomeStopsState.isLoading` (8f85078)
  - [x] **R4-0b** Home v2 strings · agent: feature-builder · files: `lib/l10n/app_en.arb`, `lib/l10n/app_localizations*.dart` · depends on: —
        Done: Home v2 strings (header, leave-by, ETA lines, updating, Later today, banners with Figma copy, announcement) (66b08eb)
  - [x] **R4-0c** `AppScrollReveal` (A11Y-GLB-12) and the visible toast height it needs · agent: feature-builder · files: `lib/ui/app_scroll_reveal.dart`, `lib/ui/app_toast.dart`, `lib/ui/ui.dart` · depends on: —
        Done: `AppScrollReveal` (render proxy inflates `showOnScreen` by pill clearance + visible toast; focus path), `ToastController.visibleHeight`/`visibleBottomOffset` (e6f968a, ad904ef)
  - [x] **R4-1a** `HomeHeader` (eyebrow, date heading, gear 48) · agent: feature-builder · files: `lib/ui/home_header.dart` · depends on: R4-0b
        Done: `HomeHeader` in `lib/ui/`: one header node (spoken date), 48 dp Settings gear (b1deeb9)
  - [x] **R4-3a** `HeroNextStop` (default / updating / empty; leave-by headline helper) · agent: feature-builder · files: `lib/ui/hero_next_stop.dart`, `lib/features/home/home_headline.dart` · depends on: R4-0b
        Done: `HeroNextStop.stop`/`.empty` in `lib/ui/` (merged text node, own Directions and spinner nodes, scrim 0.20 chip) and `homeHeadline`/`isLiveEta` in `lib/features/home/home_headline.dart` (c02edb3)
  - [x] **R4-1/3/4** Home page rewrite: header + gear to `AppRoutes.settings`, banner slot, pinned-row slot, hero, Later today with `EventRow`, skeleton timing, banners, auto-advance announcement, `AppScrollReveal`; remove the old cards · agent: feature-builder · files: `lib/features/home/home_page.dart`, `lib/features/home/widgets/**`, `lib/ui/ui.dart` · depends on: R4-0, R4-0c, R4-1a, R4-3a
        Done: `HomePage` rebuilt on `HomeHeader`, `HeroNextStop`, `EventRow` Later today, banners, `AppLoadingSwitcher` skeleton, auto-advance announcement and `AppScrollReveal`; pinned row slot left for R4-2; v1 cards and unused `homeGo`/`homeLaterSubtitleEta` removed (c927831, b3534e4, ad904ef)
  - [x] **R4-5** Tests (V-HOME rules, A11Y-HOME, goldens for header and hero) → tester → code-reviewer → PR · agent: test-writer, then PM · files: `test/features/home/**`, `test/ui/home_header*`, `test/ui/hero_next_stop*`, `test/ui/app_scroll_reveal*`, `test/features/events/**` (ETA tri-state only), tests broken by the rewrite · depends on: R4-1/3/4
        Done: v2 rule tests (V-HOME-3..5 skipped for R4-2), widget/golden tests for `HomeHeader`/`HeroNextStop`, `AppScrollReveal`, ETA tri-state and loading tests, existing suites moved to v2 finders (3545b9c, 0cdd64c, c1f13fc, 56827bd, 366b79a); tester 4890 pass / 12 skips; review A APPROVE, review B fixed (ad904ef) and re-review APPROVE
  - [x] **R4-2** Pinned place pills row (V-HOME-3..5, A11Y-HOME-3, 4, 11): `HomePinnedRowSlot` renders `pinnedPlacesProvider` as `PlacePill`s + trailing `AddPinPill`; tap = today's directions hand-off (`PlacesActions.go`) until R10-1; "+ Pin" opens the pick-a-place sheet over `unpinnedPlacesProvider` (A to Z), pick → `PlacesActions.pin` + "Pinned to Home" toast; empty sheet → "Add a place" → `goBranch(places)` + add editor via a new `placesAddRequestProvider`; wraps at 2.0 · agent: feature-builder · files: `lib/features/home/widgets/home_pinned_row_slot.dart`, `lib/features/home/widgets/pick_place_sheet.dart`, `lib/features/places/providers/places_add_request.dart`, `lib/features/places/places_page.dart` (listener only), `lib/l10n/app_en.arb`, `lib/l10n/app_localizations*.dart` · depends on: R5 (merged)
        Done: `HomePinnedRowSlot` pills from `pinnedPlacesProvider` + `AddPinPill`, `Wrap` at 2.0, pick-a-place sheet (A to Z, pin + toast, focus back to "+ Pin", loading/error, empty → Places add editor via pending `placesAddRequestProvider`) (f371693, 78bd7ec, 2ab78f9, 3ef45a7)
  - [x] **R4-6** PM-review fixes: keep the last loaded Home body while re-loading (no hero blink), a failed calendar-permission read ends loading instead of a forever skeleton, "Updating travel time" spoken once · agent: feature-builder · files: `lib/features/home/home_page.dart`, `lib/features/home/providers/**`, `lib/features/home/widgets/home_hero.dart`, `lib/ui/hero_next_stop.dart` · depends on: —
        Done: kept body on same-source reload (cleared on source switch), failed permission read ends loading and shows the permission empty state, "Updating travel time" spoken once (ca27ee1, 0e09e80, 4f52ea1, 305a5e0)
  - [x] **R4-7** Tests for R4-2 and R4-6 (un-skip V-HOME-3..5) → tester → code-reviewer → push · agent: test-writer, then PM · files: `test/features/home/**`, `test/ui/hero_next_stop*` · depends on: R4-2, R4-6
        Done: pinned-row and pick-sheet tests, V-HOME-3..5 un-skipped, regressions for every fix (5a58811, b661388, cccb0d5, b69b2c5); 5097 pass / 0 fail; code-reviewer APPROVE (findings fixed)

### R5: Places v2
- **Contract:** `docs/design/v2/spec.md` section 4 (V-PL-1..23, states 4.2, old rules 4.4); `docs/design/v2/a11y.md` A11Y-PL-1..14 (a11y wins where it is more specific, e.g. the icon-clear hint and announcement in A11Y-PL-8).
- **Decided (Marcus, R0/spec):** shared places can be pinned through a local pin table; "+ Pin" opens a pick-a-place sheet (built in R4); the default icon is a map pin; Save disabled until name and address are valid; filter chips dropped.
- **Decided (PM, 2026-11-17):**
  - **One pin table for all pins.** `place_pins(place_id TEXT PK, pin_order INT NOT NULL)` holds private and shared pins, so V-PL-5's single sequence is one `MAX(pin_order) + 1`. `saved_places.is_pinned` is dropped (table rebuild in the migration) after backfilling `place_pins` by name (case-insensitive) then `createdAt`, then id. `saved_places.icon TEXT NULL` is added and backfilled from `category` (V-PL-21). Drift schema **v8**.
  - `SavedPlace` gets `String? icon` and `int? pinOrder` (read through a join; `isPinned` becomes a getter `pinOrder != null`). `PlacesRepository.update` never changes pins. `create(..., bool pin = false)` appends a pin in the same transaction. `delete(id)` also removes the pin, except `delete(id, keepPin: true)`, which the move-to-group flow uses so the pin carries over (V-PL-18).
  - `PlacePinsRepository` (`lib/data/places/place_pins_repository.dart`) owns pins: `watchPins()` (place id → order), `pin(id)` (append, idempotent), `unpin(id)`, `unpinAll(ids)`. Drift and fake implementations.
  - `PlaceEntry` gets `pinOrder`, `isPinned` and `icon` for both kinds (shared icon is always null, P-R41).
  - **Stable API for R4 (Home):** `pinnedPlacesProvider` and `unpinnedPlacesProvider` in `lib/features/places/providers/places_providers.dart`, plus `PlacesActions.pin(String placeId)` → `Result<int, AppFailure>` (the new `pinOrder`) / `unpin(String placeId)` → `Result<void, AppFailure>` (call with `entry.id`; works for private and shared places). R4-2 builds the Home pills and the pick-a-place sheet on these; R5 does not touch `lib/features/home/**`.
  - **Shared-pin cleanup:** `groups_notifier.dart` is a riverpod_generator input and cannot import the drift providers, so a hand-written keep-alive provider in `lib/features/places/providers/` diffs the Groups state and unpins shared ids that left it (tombstone, leave, delete, revoke). Pins whose place is not loaded yet are hidden, never deleted.
  - Strings are added up front (R5-0) so the UI slices can run in parallel without touching `app_en.arb`.
- **Subtasks:**
  - [x] **R5-0** Strings for R5 (toasts, unpin sheet, editor Required/hints/subtitle, discard sheet, refresh and search announcements) · agent: quick-edit · files: `lib/l10n/app_en.arb`, `lib/l10n/app_localizations*.dart` · depends on: —
        Done: 26 Places v2 strings; `placeEditorPinTitle` now "Pin to Home"; pin semantics reuse `uiPinToHome` from `PinButton`
  - [x] **R5-1** Place model: `icon`, pins table (`pinOrder`), drift v8 migration, `PlacePinsRepository`, `PlaceEntry` pin/icon, `pinnedPlacesProvider`, `unpinnedPlacesProvider`, `PlacesActions.pin/unpin`, shared-pin cleanup · agent: api-integrator (effort high) · files: `lib/data/places/**`, `lib/data/db/**`, `lib/data/fakes/fake_places_repository.dart`, `lib/data/fakes/fake_place_pins_repository.dart`, `lib/data/fakes/sample_places.dart`, `build.yaml`, `lib/features/places/providers/**`, compile-only call sites, `test/data/places/**`, `test/data/db/**` · depends on: —
        Done: `place_pins` (one sequence, private + shared), `SavedPlace.icon/pinOrder`, schema v8 migration (backfill pins + icons, drop `is_pinned`), `PlacePinsRepository`, `pinnedPlacesProvider`, `unpinnedPlacesProvider`, `PlacesActions.pin/unpin`, shared-pin cleanup; 2097 data/provider tests pass
  - [x] **R5-4** Unpin, delete and discard confirmation sheets (`showUnpinPlaceSheet`, `showDeletePlaceSheet`, `showDiscardPlaceChangesSheet`) · agent: feature-builder · files: `lib/features/places/widgets/place_confirm_sheets.dart` · depends on: R5-0
        Done: `showUnpinPlaceSheet`, `showDeletePlaceSheet`, `showDiscardPlaceChangesSheet` on `SheetWithActions` (root navigator; dismissal = false)
  - [x] **R5-2** List: large title with "+", search, `PlaceRow` rows with pin button, sections, empty / no match / loading / error, refresh action; remove filter chips and `PlaceRowCard` · agent: feature-builder · files: `lib/features/places/places_page.dart`, `lib/features/places/places_selection.dart`, `lib/features/places/widgets/place_row_card.dart` (delete), `lib/ui/place_row.dart` (additive), `buildPlacesSections` call sites in `lib/features/siri/siri_snapshot_builder.dart` and `lib/features/assisted_care/providers/assisted_care_places_provider.dart` · depends on: R5-0, R5-1
        Done: v2 list (large title +, search with announcements, `PlaceRow` + pin/unpin sheet + toasts, sections only with shared, empty/no match/skeleton/error, Refresh action); `PlacesFilter` removed, `pinned` by `pinOrder` for CarPlay/AC; `PlaceRowCard` deleted
  - [x] **R5-3** Editor: field order, icon picker, Pin to Home row, Save disabled until valid, saving state, toast, dirty guard, delete via R5-4 sheet · agent: feature-builder (effort high) · files: `lib/features/places/widgets/place_editor_sheet.dart`, `lib/ui/icon_picker_cell.dart` (clear hint only) · depends on: R5-0, R5-1
        Done: v2 editor (field order, icon picker with clear hint, Pin to Home row, Save disabled until valid with hints, saving state, dirty guard via discard sheet, delete/move via sheets, read-only pin); swipe-down disabled, scrim/back/Esc go through the guard; `confirmPlaceDelete` removed
  - [x] **R5-5** Rule tests for V-PL/A11Y-PL and fixing existing places tests → tester → code-reviewer → PR · agent: test-writer, then PM · files: `test/features/places/**`, existing tests that break · depends on: R5-2, R5-3, R5-4
        Done: Places suite re-pointed (9ca2967), V-PL/A11Y-PL rule suite (c33cee6, adbf7b3), review-fix tests (b555747); 4 test-found bugs fixed (9b019ef, eb8ac94, 3c88038); review fixes (c082d09, 7947e67); code-reviewer A + B APPROVE, re-review APPROVE; analyze clean, 4875 pass, 10 skips (A11Y-PL-8 keyboard NOT BUILT + older known)

### R6: Events v2
- **Contract:** `docs/design/v2/spec.md` section 5 (V-EV-1..25), section 10 (V-SYS), V-NAV-14; `docs/design/v2/a11y.md` A11Y-EV-1..13 and A11Y-SYS; feasibility Y3 (skeleton) and Y6 (sync-failed banner); R-series decisions above (no all-day toggle, Save disabled until titled, PD-5 silent end fix, PD-11 delayed delete, Notes dropped, Undo window, PD-A1, VETO-2 native pickers).
- **Run overnight in parallel with R7 (Marcus, 2026-11-17):** no questions; the PM picks the option closest to the spec and lists each call in the PR's Open items. R6 does not touch `lib/features/settings/**`, `lib/data/settings/**`, `lib/app/**` or the drift schema; it does not wire the editor to R7's "Default for new events" (follow-up after both merge). Shared files (`lib/l10n/app_en.arb`, `CHANGELOG.md`, `docs/tasks.md`) are edited additively.
- **Decided (PM, 2026-11-17):**
  - **Pending delete lives in `Events`** (`lib/features/events/providers/events_provider.dart`): one undoable `pending` id plus a `committing` set; both are filtered out of the published state, so Home, the reminder plan and the Siri/CarPlay snapshot drop the event at once. API: `beginPendingDelete(id)` (sync, validates like `deleteEvent`), `undoPendingDelete(id)`, `commitPendingDelete()` (moves pending to committing synchronously, then deletes; an id leaves `committing` when it is gone from the source or the delete fails, so the row never flashes back), `pendingDeleteId`/`pendingDeleteEvent`. Nothing is persisted, so a killed app keeps the event.
  - **The toast drives the commit:** `ToastRequest.onClosed(ToastCloseReason)` (expired, dismissed, action, cleared), `show()` returns its request, `dismiss(request)`. Every close except `action` commits. Persistent mode (PD-A1) therefore has no timer for free. The Events page also commits on app pause/hide and when the router leaves `/events` (the shell has no branch-leave toast clear yet; that stays with R10-2). A new delete commits the previous one first and dismisses its toast.
  - **Sync status model (Y3/Y6):** `Events.isRefreshing` (state republished at refresh start and end), `hasSyncedOnce`, `isFirstLoad` (no events and the cache not loaded, or the first sync still running) and `syncStatus` (`EventsSyncStatus`: ok, offline, needsReauth, adminConsent, denied, failed; offline only when every failure is offline/timeout). Banner priority: failed kinds over offline (V-SYS-4). Home keeps its own offline predicate (not in scope).
  - **"Fix"** on the re-auth and admin-consent banners pushes `AppRoutes.settings` (the Calendars page is not routed until R7); deep-linking to Settings > Calendars is a follow-up.
  - **Directions** keeps today's hand-off until R10-1 builds the Starting directions sheet (as R4 did).
  - Undo focus: `eventsRestoredFocusProvider` (`StateProvider<String?>`) set by the Undo flow; the list scrolls to and focuses that row, then clears it.
- **Subtasks:**
  - [x] **R6-0** Events v2 strings · agent: quick-edit · files: `lib/l10n/app_en.arb`, `lib/l10n/app_localizations*.dart` · depends on: —
        Done: Events v2 strings, plus R6-0b replacing the hard-coded empty state, day labels and mode names (f6c1588, db44050)
  - [x] **R6-A** `Events` state: pending delete, sync status, `isRefreshing`/`hasSyncedOnce`/`isFirstLoad`, restore-focus provider · agent: feature-builder (effort high) · files: `lib/features/events/providers/events_provider.dart`, `lib/features/events/models/events_sync_status.dart`, `lib/features/events/providers/event_restore_focus.dart` · depends on: —
        Done: `beginPendingDelete`/`undoPendingDelete`/`commitPendingDelete` (pending + committing hidden in `_merge`), `isRefreshing`, `hasSyncedOnce`, `isFirstLoad`, `syncStatus`, `eventsRestoredFocusProvider` (ea9ca36)
  - [x] **R6-T** Toast close callback, `show()` returns the request, `dismiss(request)` · agent: feature-builder · files: `lib/ui/app_toast.dart` · depends on: —
        Done: `ToastCloseReason` + `onClosed` (fires once: expired, dismissed, action, cleared), `show()` returns the request, `dismiss(request)` (4b75811)
  - [x] **R6-S** Delete-event and discard-changes confirmation sheets · agent: feature-builder · files: `lib/features/events/widgets/event_confirm_sheets.dart` · depends on: R6-0
        Done: `showDeleteEventSheet`, `showDiscardEventChangesSheet` on `SheetWithActions` (788f1ad)
  - [x] **R6-4** Delete-with-Undo flow (toast, Undo, commit, error toast, announcements) · agent: feature-builder · files: `lib/features/events/event_delete_flow.dart` · depends on: R6-0, R6-A, R6-T
        Done: `startEventDelete`/`undoEventDelete`/`commitEventDeleteNow`; toast `onClosed` commits only its own pending id; toast `announcement` so the host reads the Undo hint once (c024a73)
  - [x] **R6-1** List: large title "+", day groups with `EventRow`, skeleton, refresh label + "Refresh"/"Undo delete" actions, banners, `AppScrollReveal`, restore focus, commit on pause/leave; delete `EventRowCard` · agent: feature-builder (effort high) · files: `lib/features/events/events_page.dart`, `lib/features/events/widgets/event_row_card.dart` (delete), `lib/features/events/widgets/events_skeleton.dart`, `lib/features/events/widgets/events_sync_banner.dart` · depends on: R6-0, R6-A, R6-T
        Done: v2 list: large title +, `EventRow` groups, `EventsSkeleton`, `EventsSyncBanner`, refresh label + Refresh/Undo delete actions, `AppScrollReveal`, restore focus, commit on pause/leave; `EventRowCard` deleted (ce0ebd9)
  - [x] **R6-2** Detail sheet: info rows, travel card with leave-by, mode override, read-only variant, Delete via R6-S + R6-4, removed-event close · agent: feature-builder · files: `lib/features/events/widgets/event_detail_sheet.dart`, `lib/features/events/event_leave_by.dart` · depends on: R6-0, R6-A, R6-S
        Done: detail v2: info rows, travel card + leave-by (`event_leave_by.dart`), mode segmented, Directions/Edit/Delete with disabled reasons, delete via sheet + Undo flow, removed-event close (396ddee)
  - [x] **R6-3** Editor: field order, no all-day/Notes, Save disabled until titled, native pickers, saving/error, "Event added" toast, discard guard · agent: feature-builder (effort high) · files: `lib/features/events/widgets/event_editor_sheet.dart`, `lib/features/events/widgets/event_date_time_pickers.dart` · depends on: R6-0, R6-S
        Done: editor v2: no all-day/Notes, Save disabled until titled, native pickers (`event_date_time_pickers.dart`), calendar field, saving/error, Event added toast, discard guard (fd48dc4)
  - [x] **R6-5** Tests (V-EV, A11Y-EV, V-SYS for Events; existing suites moved to v2) → tester → code-reviewer → PR · agent: test-writer, then PM · files: `test/features/events/**`, `test/ui/app_toast*`, tests broken by the rewrite · depends on: R6-1, R6-2, R6-3, R6-4
        Done: v2 list/state/Undo suites (694fb73), detail/editor suites + cross-feature labels (ac4abc9), shared-widget tests (437f162); fixes found by tests and review (a2bf17f, 572fe92, 6db6b5d, 7bbcc3c, 1e4fcae, 8ae5164); analyze clean, 5335 pass, 13 skips (3 Events: V-EV-9 until R10-1, offline announcement wording, LargeTitleBar order); reviews A and B APPROVE after fixes

### R7: Settings v2
- **Contract:** `docs/design/v2/spec.md` section 6 (V-SET-1..21), V-NAV-23, V-NAV-28 and the route table 2.1; `docs/design/v2/a11y.md` A11Y-SET-1..13; the R-series decisions above.
- **Carried from R3:** move the "Show navigation pill" row from Appearance to the Assisted Care page, shown only while Assisted Care is on (V-NAV-23, V-SET-13); restyle the temporary "Always show navigation" row (V-SET-21); route the Settings subpages and the calendar picker (still `Navigator.push`); fix the Leave-by "Remind me" row overflow at 390 dp (found in R3 tests).
- **Decided (Marcus, 2026-11-17):**
  - **Version row:** add `package_info_plus` (approved in PD-13) for "Version x.y.z (build)" only; never for signatures. The `AGENTS.md` dependency note is updated.
  - **Official logos (V-SET-16):** fetched from each vendor's own brand/identity guideline pages and committed under `assets/branding/logos/` with `README.md` (source URL, license/usage terms, date). Google "G" mark, Microsoft four-square logo, Apple logo or Apple Calendar mark only if Apple's guidelines permit it for a "connect your account" row; otherwise the row keeps its current icon (Open item). R9 onboarding reuses these assets.
  - **Default calendar:** persisted as a new setting (drift schema **v9**, owned by R7; R6 does not touch the schema). The event editor is **not** wired to it in R7 (R6 owns `lib/features/events/**` tonight): follow-up.
  - **Overnight rule:** no stops for questions; the PM picks the option most consistent with the spec and lists it under the PR's Open items.
- **Decided (PM, 2026-11-17):**
  - **Default calendar model:** new column `default_calendar_ids` (TEXT JSON, `{source: calendarId}`, default `'{}'`), `AppSettings.defaultCalendarIds` (`Map<CalendarSource, String>`), backfilled in the v9 migration from each source's `CalendarChoice.primaryId` (so today's editor default carries over). `CalendarChoice` keeps meaning "checked calendars" (primary + extras) and is not otherwise changed. A pure `resolveDefaultCalendarId` applies the V-SET-10 prune fallback (stored id if checked, in the catalog and writable; else the first checked writable calendar in catalog order; else `''` = "None").
  - **Files:** one page per file under `lib/features/settings/pages/`; `settings_page.dart` becomes the root; `appearance_page.dart` and `calendar_picker_page.dart` keep their paths. Every page uses a shared `SettingsScaffold` (`LargeTitleBar` + 48 dp back, 16 dp margins, no pill). `lib/app/settings_route_page.dart` is removed; the router builds the pages directly.
  - **Routes:** `AppRoutes.settingsNavigation|Reminders|Calendars|CalendarPicker|AssistedCare|Appearance|About` (paths from spec 2.1), all `parentNavigatorKey: rootNavigatorKey`, children of `/home/settings` (picker a child of `calendars`).
  - **Privacy link:** a small `ExternalUrlLauncher` in `lib/data/links/` (`url_launcher`, external mode) so the row is testable with a fake.
  - Strings are added up front (R7-0) so the page slices run in parallel without touching `app_en.arb`.
- **Subtasks:**
  - [x] **R7-0** Settings v2 strings (root values, page titles and sections, chips, banners, sheets, About, a11y labels) · agent: feature-builder · files: `lib/l10n/app_en.arb`, `lib/l10n/app_localizations*.dart` · depends on: —
        Done: 49 Settings v2 strings (reused existing keys where copy matched); Figma not viewable from the cloud session, so sheet/banner copy is unverified (341e99c)
  - [x] **R7-0b** Default calendar setting: column + drift v9 migration (backfill from `primaryId`), `AppSettings.defaultCalendarIds`, repository mapping, `resolveDefaultCalendarId`, `SettingsNotifier.setDefaultCalendar` · agent: api-integrator (effort high) · files: `lib/data/settings/**`, `lib/data/db/**`, `lib/data/calendars/calendar_catalog.dart`, `lib/data/fakes/` settings fakes, `lib/features/settings/providers/settings_notifier.dart`, `lib/features/settings/models/app_settings.dart`, `test/data/settings/**`, `test/data/db/**`, `test/data/calendars/calendar_catalog*` · depends on: —
        Done: `default_calendar_ids` (schema v9, backfilled from `primaryId`), `AppSettings.defaultCalendarIds`, `resolveDefaultCalendarId`/`defaultCalendarCandidates`, `SettingsNotifier.setDefaultCalendar`; codec moved to `calendar_choice_codec.dart`; 2145 data tests pass (d6fb4f0)
  - [x] **R7-0c** `package_info_plus` + `appVersionProvider`; `ExternalUrlLauncher`; `AGENTS.md` dependency note · agent: feature-builder · files: `pubspec.yaml`, `pubspec.lock`, `lib/data/app_info/**`, `lib/data/links/external_url_launcher.dart`, `AGENTS.md` · depends on: —
        Done: `package_info_plus` ^10.2.2 (SPM, no new transitive packages), `appVersionProvider`, `ExternalUrlLauncher` + `ExternalLinks.privacyPolicy`, AGENTS.md note (8b884a0)
  - [x] **R7-0d** `SettingsScaffold` + `AppRoutes` settings paths · agent: feature-builder · files: `lib/features/settings/widgets/settings_scaffold.dart`, `lib/app/app_routes.dart` · depends on: —
        Done: `SettingsScaffold` (large title, 48 dp back, 16 dp margins, `fallbackLocation`) and seven `AppRoutes.settings*` paths (b896e82); plus `SettingsSectionLabel` (f3bbc45)
  - [x] **R7-0e** Official logo assets + `README.md` (sources, terms, date) + pubspec asset entry · agent: quick-edit · files: `assets/branding/logos/**`, `pubspec.yaml` (assets only) · depends on: R7-0c
        Done: official Microsoft logo (SVG + exact 21/42/63 px PNGs) and README; Google not added (proxy blocks download; bare G not covered by Google's terms), Apple logo not allowed (08a017e)
  - [x] **R7-1** Root: large title + 7 `SettingRow`s with values (V-SET-1, 2, 12; A11Y-SET-1, 13) · agent: feature-builder · files: `lib/features/settings/settings_page.dart` · depends on: R7-0, R7-0d
        Done: root with seven `SettingRow`s, values and one button node per row (5bc00b0)
  - [x] **R7-2a** Navigation and Reminders pages, "Turn off reminders?" sheet, chips wrap (390 dp fix) (V-SET-4..7, 17, 20; A11Y-SET-2, 3, 5, 6) · agent: feature-builder · files: `lib/features/settings/pages/navigation_settings_page.dart`, `lib/features/settings/pages/reminders_settings_page.dart`, `lib/features/settings/widgets/turn_off_reminders_sheet.dart` · depends on: R7-0, R7-0d
        Done: Navigation and Reminders pages, Turn off reminders? sheet, wrapping chips (390 dp fix), permission row/banners (9b7b034); focus returns to the toggle via `SettingsToggleRow.focusNode` (1b4a12e)
  - [x] **R7-2c** Assisted Care page with "Show navigation pill" (V-SET-13, V-NAV-23; A11Y-SET-11) · agent: feature-builder · files: `lib/features/settings/pages/assisted_care_settings_page.dart` · depends on: R7-0, R7-0d
        Done: Assisted Care page; dependent rows incl. Show navigation pill only while on; announcement on enable (4b60fab)
  - [x] **R7-2d** Appearance page: theme cards, mode, 24 h, restyled "Always show navigation"; "Show navigation pill" removed (V-SET-14, 20, 21; A11Y-SET-3, 8, 9) · agent: feature-builder · files: `lib/features/settings/appearance_page.dart` · depends on: R7-0, R7-0d
        Done: Appearance with theme-card radio group, mode segmented, 24 h, restyled Always show navigation; Show navigation pill removed (f960e77)
  - [x] **R7-2e** About & support page: Replay onboarding, Privacy link, Version, dev/demo debug rows (V-SET-15, 19; A11Y-SET-10) · agent: feature-builder · files: `lib/features/settings/pages/about_settings_page.dart` · depends on: R7-0, R7-0c, R7-0d
        Done: About & support with Replay onboarding, Privacy, static Version row, dev/demo debug rows (83f4f77)
  - [x] **R7-2b** Calendars page (source radio rows with logos, Default for new events row + sheet, Choose calendars, Disconnect sheet, banners) and checkbox picker (V-SET-8..11, 16; A11Y-SET-4, 7) · agent: feature-builder (effort high) · files: `lib/features/settings/pages/calendars_settings_page.dart`, `lib/features/settings/widgets/remove_calendar_account_sheet.dart`, `lib/features/settings/widgets/default_calendar_sheet.dart`, `lib/features/settings/calendar_picker_page.dart` · depends on: R7-0, R7-0b, R7-0d, R7-0e
        Done: Calendars page (source radio rows, Microsoft logo, Default for new events + sheet, Choose calendars, Disconnect sheet, Manage in iOS Settings, banners) and checkbox picker with `CalendarPickerPage.nextChoice` (08794e7)
  - [x] **R7-1b** Router: settings subpage and picker routes, remove `settings_route_page.dart` (V-SET-3, spec 2.1) · agent: feature-builder · files: `lib/app/app_router.dart`, `lib/app/settings_route_page.dart` (delete) · depends on: R7-1, R7-2a..e
        Done: seven settings subroutes + `calendars/choose` on the root navigator; `SettingsRoutePage` removed (64e0314)
  - [x] **R7-3** Tests (V-SET rules, A11Y-SET, router, existing settings tests moved to v2) → tester → integration-verifier (dependency, disconnect) → code-reviewer → PR · agent: test-writer, then PM · files: `test/features/settings/**`, `test/app/**`, tests broken by the rewrite · depends on: R7-1b
        Done: V-SET/A11Y-SET rule suites + route tests (5c20491), existing suites moved to v2 (2581a3d); tests found 4 bugs, fixed (9996ff7); review findings fixed (de79e69); integration-verifier READY; code-reviewer A + B APPROVE, re-review APPROVE; analyze clean, 5232 pass, 11 skips (R6 editor follow-up + older known)

### R8: Groups v2
- **Contract:** `docs/design/v2/spec.md` section 7 (V-GR-1..21) and route table 2.1; `docs/design/v2/a11y.md` A11Y-GR-1..10; `docs/design/v2/feasibility.md` G1..G11; the R-series decisions above.
- **Decided (Marcus, 2026-11-17):** feasibility G10 confirmed `DELETE /groups/:id` (`deleteGroup`, `GroupsNotifier.deleteGroup`); an owner can never leave and roles can't change, so the owner gets "Delete group" + a `SheetWithActions` confirmation, never an owner-transfer screen. No endpoint change, so no `integration-verifier`. Roles shown; non-owners see their role only. Join keeps prefill + tap Join and "Join as viewer". G5: no distinct backend status yet. Overnight rule: no stops; the PM picks the option closest to the spec and lists it under the PR's Open items.
- **Decided (PM, 2026-11-17):**
  - **Join failure (V-GR-7):** `NotFoundFailure` on join shows "Code not found" (spec V-GR-7); every other kind uses the existing `groupsFailure*` copy. Open item until A-2 is answered.
  - **Files:** sheets move out of the hub: `widgets/create_group_sheet.dart` (create + "Group created" invite step), `widgets/group_invite_sheet.dart` (shared `GroupInviteContent` + owner invite sheet with Rotate), `widgets/join_group_sheet.dart` (join + "Joined" step), `widgets/group_row.dart`; detail sections in `widgets/group_members_card.dart` and `widgets/group_shared_sections.dart`. `group_invite_members_sheet.dart` is deleted.
  - **Route:** `/home/settings/groups/:groupId` (`AppRoutes.groupDetail(id)`) on the root navigator; every detail open uses it.
  - **Roles:** `GroupRole.label` is removed; UI uses `RoleChip` / `uiRole*` (V-GR-17).
  - Strings are added up front (R8-0) so the slices run in parallel without touching `app_en.arb`.
- **Subtasks:**
  - [x] **R8-0** Groups v2 strings · agent: feature-builder · files: `lib/l10n/app_en.arb`, `lib/l10n/app_localizations*.dart` · depends on: —
        Done: 72 `groups*` keys (hub, create/invite, join/scan, detail, sheets, toasts) (144337e); l10n regenerated by the PM after installing Flutter in the container
  - [x] **R8-1** Hub: rows with role chip + owner member count, skeleton, empty, sync banner, pinned Create/Join bar, join-link prefill (V-GR-1..3, 18, 20, 21; A11Y-GR-1, 2) · agent: feature-builder · files: `lib/features/groups/groups_hub_page.dart`, `lib/features/groups/widgets/group_row.dart` · depends on: R8-0
        Done: hub with `GroupRow` (role chip, owner count), skeleton, empty, sync banner, Refresh action, pinned/scrolling Create/Join bar, join-link prefill via `showJoinGroupSheet` (fd816bd)
  - [x] **R8-2** Create sheet + "Group created" invite step + owner invite sheet with Rotate (V-GR-4, 5, 16; A11Y-GR-3, 4) · agent: feature-builder · files: `lib/features/groups/widgets/create_group_sheet.dart`, `lib/features/groups/widgets/group_invite_sheet.dart` · depends on: R8-0
        Done: create sheet + Group created step, `GroupInviteContent` (QR, spelled-out code, link, Share, Copy), owner invite sheet with Rotate (e0b4997)
  - [x] **R8-3** Join sheet (code, viewer switch, Code not found, prefill) + "Joined" step + scanner restyle (V-GR-6..9, 18; A11Y-GR-5..8) · agent: feature-builder · files: `lib/features/groups/widgets/join_group_sheet.dart`, `lib/features/groups/widgets/qr_scan_sheet.dart` · depends on: R8-0
        Done: join sheet (code formatter, viewer switch, Code not found, prefill/link replace, Joined step) and scanner on a 0.6 scrim with Enter code instead first (765ec0f)
  - [x] **R8-4** Detail (owner members card + remove, Invite row, shared places/events, Leave / Delete group sheets, auto-pop), detail route, `GroupRole.label` removal (V-GR-10..15, 17; A11Y-GR-9, 10) · agent: feature-builder (effort high) · files: `lib/features/groups/group_detail_page.dart`, `lib/features/groups/widgets/group_members_card.dart`, `lib/features/groups/widgets/group_shared_sections.dart`, `lib/features/groups/widgets/group_invite_members_sheet.dart` (delete), `lib/app/app_router.dart`, `lib/app/app_routes.dart`, `lib/data/groups/models/group_models.dart`, `lib/data/fakes/fake_groups_repository.dart` · depends on: R8-0
        Done: owner/non-owner detail, members card with remove, shared sections, Leave/Delete sheets, auto-pop, `/home/settings/groups/:groupId`, `GroupRole.label` removed, old invite/members sheet deleted (41de076)
  - [x] **R8-5** Tests (V-GR rule suite, A11Y-GR, existing groups tests moved to v2) → tester → code-reviewer → PR · agent: test-writer, then PM · files: `test/features/groups/**`, `test/app/**`, tests broken by the rewrite · depends on: R8-1..R8-4
        Done: V-GR-1..21 rule suite (bb06d45), A11Y-GR-1..10 checks (34a3bdf), existing suites moved to v2 (be299ee); tests found 4 bugs, fixed (36de89e, 72e1bc7, 76023d1); review A + B APPROVE, minors fixed (1e0d612), re-review APPROVE; analyze clean, 5972 pass, 9 skips (1 R8 open item + 8 older known)

### R9: Onboarding v2 and app icon
- **Contract:** `docs/design/v2/spec.md` section 8 (V-ONB-1..16), V-NAV-20; `docs/design/v2/a11y.md` A11Y-ONB-1..10, A11Y-NAV-6, A11Y-GLB-8, GLB-14; `docs/design/v2/feasibility.md` O1..O9, M-6; the R-series decisions above.
- **Decided (Marcus, 2026-11-17):**
  - **R9-3 artwork:** every icon and launch asset is generated from the SVG masters on main (`assets/branding/f1-icon-light.svg`, `f1-icon-dark.svg`, `f1-mark.svg`) by `scripts/build_assets.sh` (rsvg-convert + ImageMagick); the PNGs are committed. Clears the "Needs Marcus first" flag.
  - **Splash:** the native launch screen carries F1 (feasibility O1); no in-app splash and no 1.5 s delay. V-ONB-11 and A11Y-ONB-1 are rewritten to match. `f1-mark.svg` stands in for the legibility-tuned `122:118` if Figma is not reachable.
  - Onboarding keeps "Join a shared group" and the notifications step ("Not now": reminders stay on, Settings shows the banner, OI-6). Coach mark on fresh installs only.
  - Schema: `coachMarkSeen` is drift **v10** (after R7's v9), migration sets it true where `has_onboarded = 1`.
- **Decided (PM, 2026-11-17):**
  - `coachMarkSeen` plumbing also touches `lib/data/settings/**`, `AppSettings` and `SettingsNotifier` (`markCoachMarkSeen()`); `replayOnboarding()` sets it true, so a replay never shows the coach mark.
  - The coach mark is mounted by `CoachMarkHost` (in `lib/features/onboarding/`) in `AppShell`'s stack just before the pill (one-line mount in `lib/app/app_shell.dart`); it uses R3's `pillHoldVisibleProvider`.
  - Native launch: F1 app icon (light or dark variant, rounded) centred on the Earth `background` (`#F6EFE6` light, `#1B1511` dark); no wordmark (launch screens can't localize text). Android 12+ uses the system splash API with the F1 mark.
  - iOS app icon: one 1024 px single-size entry with any/dark/tinted appearances (deployment target 16.0). Android: adaptive icon (gradient background, cream mark foreground, monochrome layer) plus legacy `ic_launcher.png` per density.
  - The onboarding debug recovery preview is not carried over (it lives in About since R7, S-R12).
- **Subtasks:**
  - [x] **R9-0** `coachMarkSeen` (bool, default false): column, drift v10 + migration (true where onboarded) + test, `AppSettings` field, repository mapping, fakes, `SettingsNotifier.markCoachMarkSeen()`, `replayOnboarding()` sets it · agent: api-integrator · files: `lib/data/settings/**`, `lib/data/db/**`, `lib/data/fakes/` settings fakes, `lib/features/settings/models/app_settings*.dart`, `lib/features/settings/providers/settings_notifier.dart`, `test/data/settings/**`, `test/data/db/**`, `drift_schemas/**` · depends on: —
        Done: `coach_mark_seen` (schema v10, existing onboarded installs marked seen), `AppSettings.coachMarkSeen`, `markCoachMarkSeen()`, replay sets it; demo fake starts seen; 132 data tests pass (2e494da)
  - [x] **R9-0b** Onboarding v2 and coach-mark strings · agent: feature-builder · files: `lib/l10n/app_en.arb`, `lib/l10n/app_localizations*.dart` · depends on: —
        Done: 31 onboarding/coach-mark keys; reuses `onboardingStepLabel`, `onboardingJoinGroup`, `onboardingContinue`, `onboardingBackTooltip`, calendar source names (59a145e)
  - [x] **R9-1** Native launch screen with F1 (iOS storyboard + LaunchImage light/dark + launch colour; Android launch drawables, night variants, v31 splash styles) · agent: feature-builder · files: `ios/Runner/Base.lproj/LaunchScreen.storyboard`, `ios/Runner/Assets.xcassets/LaunchImage.imageset/**`, `ios/Runner/Assets.xcassets/LaunchBackground.colorset/**`, `android/app/src/main/res/drawable*/**`, `android/app/src/main/res/values*/**`, `scripts/build_assets.sh` · depends on: R9-3
        Done: iOS `LaunchBackground` colour + light/dark `LaunchImage` in the storyboard (120 pt), Android launch drawables + night, API 31 splash styles; spec V-ONB-1/11, A11Y-ONB-1 updated (5402c3d) (57e3dc9)
  - [x] **R9-2a** Onboarding chrome: `OnboardingStepScaffold` (progress, Back, heading focus, action bar that scrolls when too tall) and `OnboardingEntrance` (stagger, Reduce Motion) · agent: feature-builder · files: `lib/features/onboarding/widgets/**` · depends on: R9-0b
        Done: `OnboardingStepScaffold` (Back, progress, focusable heading, action bar that scrolls when > 1/3 of the viewport) and `OnboardingEntrance` (stagger + rise; one fade under Reduce Motion; `reverse` for Back) (bfd0656)
  - [x] **R9-2b** The six steps and `OnboardingFlow` (state, focus/announce, Android back, connect, permissions, maps/mode, theme, Finish, Join) · agent: feature-builder (effort high) · files: `lib/features/onboarding/onboarding_flow.dart`, `lib/features/onboarding/steps/**` · depends on: R9-0, R9-0b, R9-2a
        Done: `OnboardingFlow` rewritten as six keyed steps in `steps/` (connect with silent cancel and inline error, real permission requests, maps/mode, live theme, Finish/Join guarded), focus + announce on every step change, Android back; Skip/Not now strings (7f54a72) (2d9952f)
  - [x] **R9-2c** `CoachMark` + `CoachMarkHost` (show rules, suppression, pill hold, announce, dismiss) and its mount in `AppShell` · agent: feature-builder (effort high) · files: `lib/features/onboarding/coach_mark.dart`, `lib/features/onboarding/coach_mark_host.dart`, `lib/app/app_shell.dart` (mount only) · depends on: R9-0, R9-0b
        Done: `CoachMark` + `CoachMarkHost` mounted before the pill: fresh installs only, suppressed and marked seen under assistive navigation or Always show navigation, pill hold, polite announcement, dismissed by Got it, Escape or any pointer (global route) (5d91872)
  - [x] **R9-3** `scripts/build_assets.sh` and the generated F1 app icons (iOS any/dark/tinted, Android adaptive + monochrome + legacy) · agent: feature-builder · files: `scripts/build_assets.sh`, `ios/Runner/Assets.xcassets/AppIcon.appiconset/**`, `android/app/src/main/res/mipmap-*/**` · depends on: —
        Done: `scripts/build_assets.sh`; iOS single-size 1024 any/dark/tinted (no alpha), Android legacy + adaptive (background, foreground, monochrome) (4c0f9c9)
  - [x] **R9-4** Tests (V-ONB, A11Y-ONB, coach mark, launch assets present) and existing tests moved to v2 → tester → code-reviewer → PR · agent: test-writer, then PM · files: `test/features/onboarding/**`, `test/app/**`, tests broken by the rewrite · depends on: R9-1, R9-2b, R9-2c, R9-3
        Done: shell/Home/AC/settings/router tests kept clear of the coach mark (aca53e6); v2 onboarding + coach-mark rule suites (2c2aee6); 52 dp secondary actions (1fdbf6c); review B fixes: calendar source only on Ok, 300 ms double-tap guard, Back blocked while busy, Escape gate, storyboard capability (2ba24cb), with tests (0a577a5, 03204cc); code-reviewer A APPROVE, B re-review APPROVE; integration-verifier not needed (no auth/scope/signing/env change); analyze clean, 5560 pass, 14 skips (pre-existing)

### R10: Start directions, system states and final pass
- **Contract:** `docs/design/v2/spec.md` section 9 (V-DIR-1..11) and section 10 (V-SYS-1..12), V-HOME-3, 9, 15, 18, V-EV-9; `docs/design/v2/a11y.md` A11Y-DIR-1..6, A11Y-SYS-1..11, A11Y-AC-3, D-2, D-3, D-4, section 8 (device checks); `docs/design/v2/feasibility.md` A-3; the R-series decisions above. Every rule is `DECIDED`; nothing open.
- **Decided (PM, 2026-11-17):**
  - **Entry points (V-DIR-1):** Home hero Directions, Home pinned pill, Home detail sheet Directions, Events detail Directions open the sheet. **Assisted Care keeps its direct one-tap hand-off** (not listed in V-DIR-1; care recipients); only its failure SnackBar becomes the error toast (A11Y-AC-3). `PlacesActions.go` stays for Assisted Care.
  - **Files:** the feature lives in `lib/features/directions/`: `directions_destination.dart` (model + factories from `HomeStop`, `PlaceEntry`, Events detail), `start_directions_flow.dart` (`showStartDirections`), `widgets/start_directions_sheet.dart`, `widgets/directions_handoff_view.dart` (presentational).
  - **A-3 / V-DIR-11 in `AnnouncedDirections`:** `DestinationAnnouncer.stop()`; `AnnouncedDirections.cancel()` and result `cancelled` (cancel before the launch call stops speech and skips the launch; after it, no-op); optional precomputed `sentence` (the sheet's line is what is spoken); optional `screenReaderAnnounce` callback: when given, TTS is skipped, the callback gets the sentence once and Maps opens without waiting. The flow passes `A11yAnnouncer.announce` when `MediaQuery.accessibleNavigationOf` is true. This is a local interface change, not an integration change: logic-builder, no integration plan.
  - **Branch-leave toast clear (V-SYS-6, left over from R6):** when the shell's branch changes and the current toast is persistent, the shell calls `ToastController.clear()`.
  - **Device checks** (a11y section 8, items 4 to 16) need hardware; they go to the PR's Open items for Marcus. The beta release is not part of this PR: after merge, `integration-verifier` (release check) → `release-manager` on `misc/release-<version>` with Marcus's `APPROVED TO RELEASE`.
- **Subtasks:**
  - [x] **R10-0** Starting directions strings · agent: feature-builder (haiku) · files: `lib/l10n/app_en.arb`, `lib/l10n/app_localizations*.dart` · depends on: —
        Done: 16 `directions*` keys (sheet, strip, announce line, hand-off, semantics) (472e9b9)
  - [x] **R10-1a** `DestinationAnnouncer.stop()` + cancellable, screen-reader-aware `AnnouncedDirections.open` (A-3, V-DIR-6, V-DIR-11) · agent: logic-builder (effort high) · files: `lib/data/announce/destination_announcer.dart`, `lib/data/announce/flutter_tts_destination_announcer.dart`, `lib/data/fakes/fake_destination_announcer.dart`, `lib/features/announce/announced_directions.dart` · depends on: —
        Done: `DestinationAnnouncer.stop()`, `AnnouncedDirections.cancel()`/`isInFlight`, result `cancelled`, precomputed `sentence`, `screenReaderAnnounce` (TTS skipped; a throwing callback is swallowed and Maps still opens, accepted); 318 announce tests pass (d4062c3)
  - [x] **R10-1b** `StartDirectionsSheet` + `DirectionsHandoffView` (V-DIR-2, 3, 9, 10; A11Y-DIR-1..6) · agent: component-builder · files: `lib/features/directions/widgets/start_directions_sheet.dart`, `lib/features/directions/widgets/directions_handoff_view.dart` · depends on: R10-0
        Done: `StartDirectionsSheet` (title initial focus, one-node destination and strip, announce line, stacks at 1.3) and `DirectionsHandoffView` (labelled progress, Cancel first, back/Escape = Cancel); a leave-by time wins over Now (e00970f)
  - [x] **R10-1c** `DirectionsDestination` + `showStartDirections` flow (announce line, Open, hand-off, Cancel, failure toast; V-DIR-1..9, 11) · agent: logic-builder · files: `lib/features/directions/directions_destination.dart`, `lib/features/directions/start_directions_flow.dart` · depends on: R10-0, R10-1a
        Done: `DirectionsDestination` (+ `fromHomeStop`, `fromPlace`, `fromEvent`) and `showStartDirections` (announce line with 3 s base-sentence fallback, hand-off route with Cancel, screen-reader path, failure toast); Open before the line is ready lets `AnnouncedDirections` build it during the cancellable hand-off (accepted) (c4aa356)
  - [x] **R10-1d** Wire the four entry points to `showStartDirections`, drop their SnackBars (V-DIR-1, V-HOME-3, 9, 15, V-EV-9) · agent: wiring-builder · files: `lib/features/home/home_page.dart`, `lib/features/home/widgets/home_pinned_row_slot.dart`, `lib/features/events/widgets/event_detail_sheet.dart` · depends on: R10-1b, R10-1c
        Done: hero, Home detail sheet, pinned pill and Events detail Directions open `showStartDirections`; SnackBar plumbing removed (Events detail's transparent Scaffold too); 18 Home/Events tests that expected a direct launch or a SnackBar fail as expected, rewritten in R10-4 (bdc56be)
  - [x] **R10-2** System-states sweep: Assisted Care failure toast + screen-reader flag, `PlacesActions.go` flag, shell clears a persistent toast on branch leave; confirm no `SnackBar`/`AlertDialog` left in `lib/features` (V-SYS-4, 6, 8, 9; A11Y-AC-3) · agent: feature-builder · files: `lib/features/assisted_care/assisted_care_home_page.dart`, `lib/features/places/providers/places_notifier.dart`, `lib/app/app_shell.dart` · depends on: R10-1a
        Done: Assisted Care error toast + screen-reader flag, `PlacesActions.go(screenReaderAnnounce:)` (`cancelled` is Ok), shell clears a persistent toast on branch change; 4 AC tests moved from SnackBar to the toast; no SnackBar/dialog code left in `lib/features`, `lib/app` (1f46613)
  - [x] **R10-3** a11y-designer audit of the built app (code) against `a11y.md` A11Y-DIR, A11Y-SYS and the open area rows; findings routed to their builders · agent: a11y-designer · files: `docs/design/v2/a11y-audit.md` · depends on: R10-1d, R10-2
        Audit: PASS WITH CHANGES, 0 HIGH, 6 MED, 4 LOW (0703831). Routed: F-1 feature-builder; F-3, 7, 9, 10 component-builder; F-4, 8 logic-builder; then F-2, 5, 6 (entry points, Home detail sheet on `SheetContainer`) feature-builder
        Done: fixes F-1 focusNode on AppButton/hero (f9efbaa); F-3, 7, 9, 10 hand-off route semantics, stable announce line, narrow strip (599fbdd); F-4, 8 announce after the pop, preparing feedback (4fbd83a); F-2, 5, 6 focus return to the opener, Home detail sheet on `SheetContainer`, growing Directions button (38fa7d6), later-today rows return focus too (724b05e)
  - [x] **R10-4** Tests (V-DIR rule suite, unskip V-EV-9, V-SYS-8 no-SnackBar check, AC toast, branch-leave clear) → tester → code-reviewer ∥ qa-reviewer → final-reviewer → PR · agent: test-designer, test-writer, then PM · files: `test/features/directions/**`, `test/features/announce/**`, tests broken by the change · depends on: R10-1d, R10-2, R10-3
        Done: new suites: announce cancel, destination, Starting directions rules + V-SYS-8 scan, shell toast branch (8878582); Home/Events/announce_callers moved to the sheet (844d754, 7ebe508, 4570fe6), S-R30 + analyzer cleanup (fb0b673); bug found by tests: shell cleared the toast during build, fixed post-frame (fe0e1f6); review B fix: focus nodes live until dispose, shell clears only the toast it saw (ad31757); review A nit: motion token (1671a31); 6 duplicate tests removed (403be1b); code-reviewer A and B APPROVE, qa-reviewer APPROVE; final tester at 403be1b: analyze clean, 5847 pass, 8 skips. No integration-verifier: no auth, scope, signing or env change.

### B1: Slow Google calendar connect on iOS
- **Report (Marcus, 2026-11-16, TestFlight build 414, iPhone):** after the Google consent screen the app shows "Connecting" for an unreasonably long time, then connects and loads calendars. Latency, not a hard failure. Marcus: fix after the redesign (before the beta release).
- **Suspects (PM read, unverified):** `GoogleAuth.signIn` (`lib/data/calendars/google/google_auth.dart`) always calls `authorizeScopes` after `authenticate(scopeHint:)` before checking `authorizationForScopes` (a second round trip on iOS); no timeout on the non-interactive connect steps (`GoogleAuth.signIn`, `CalendarAccounts._connect`, first catalog/events fetch); check whether the first fetch runs before the status turns `connected`.
- **Flow:** techne bug flow: test-designer → test-writer (failing repro test) → fix by the owning builder (api-integrator for `lib/data/calendars/`, effort high) → tester → integration-verifier → code-reviewer ∥ qa-reviewer → final-reviewer → PR. No OAuth client, URL scheme or consent-config changes without Marcus. Ask Marcus for the rough duration and whether a second Google sheet appeared; an Xcode console log from a debug build helps.
- **Answers (Marcus, 2026-11-17):** "Connecting" lasted 10–30 s; only one Google sheet appeared; no console log, go ahead from code and a repro test. Beta 1 after B1 merges: `minor` → v0.3.0.
- **Decided (PM, 2026-11-17):**
  - **Cause (confirmed in `google_sign_in_ios` 6.4.0):** `authorizeScopes` (prompting) always calls GIDSignIn `addScopes`, which for scopes `authenticate(scopeHint:)` already granted fails with `scopesAlreadyGranted` and is followed by `getRefreshedAuthorizationTokens`; `authorizationForScopes` then refreshes again. That is two to three extra native/network round trips after consent.
  - **Fix:** `PluginGoogleAuth.signIn` checks silently first: `authenticate(scopeHint:)` → `authorizationForScopes(scopes)`; only when that is null, `authorizeScopes` then `authorizationForScopes`, at most twice (keeps today's "ask once more" when a scope is unticked), then `needsReauth`. No change to `GoogleAuth`'s interface, scopes, client ids, URL schemes or consent config.
  - **No timeouts added:** the connect does finish; a timeout would turn a slow success into a failure.
  - **Test seam:** tests fake `GoogleSignInPlatform.instance` (`google_sign_in_platform_interface` 3.1.0, `MockPlatformInterfaceMixin`) and count `clientAuthorizationTokensForScopes` calls with `promptIfUnauthorized: true`.
- **Subtasks:**
  - [x] **B1-1** Failing repro tests for `PluginGoogleAuth.signIn` call counts · agent: test-writer (sonnet: platform-interface fake) · files: `test/data/calendars/google/google_auth_sign_in_test.dart` · depends on: —
        Done: `_FakeGoogleSignInPlatform` scripts silent vs prompting token calls; case 1 fails (1 prompting call, expected 0), cases 2–3 pass; transitive `google_sign_in_platform_interface` import with `depend_on_referenced_packages` ignore (d26fd5a)
  - [x] **B1-2** Silent-check-first `signIn`; note in `docs/integrations/google.md` · agent: api-integrator (effort high) · files: `lib/data/calendars/google/google_auth.dart`, `docs/integrations/google.md` · depends on: B1-1
        Done: `signIn` checks `authorizationForScopes` silently first; `authorizeScopes` only for a missing scope (at most twice), then `needsReauth`; google.md flow updated; google tests +77 pass (c99c65c)
  - [x] **B1-3** CHANGELOG `Fixed` entry · agent: docs-writer · files: `CHANGELOG.md` · depends on: B1-2
        Done: one `Fixed` bullet under Unreleased (4b0b01d)
  - [x] **B1-4** tester → integration-verifier (release check, Google) → code-reviewer ∥ qa-reviewer → final-reviewer → PR · agent: PM · files: — · depends on: B1-2, B1-3
        Done: tester @ afa9f43 analyze clean, 5842 pass / 0 fail / 16 skip; integration-verifier B1 READY (Android signing SHA-1s pre-existing); code-reviewer and qa-reviewer APPROVE; final-reviewer READY; PR #43

### B2: Microsoft sign-in redirect on Android release builds
- **Report (BT2-1 release check, 2026-11-17):** the Android MSAL redirect exists only for the debug key: `android/app/src/main/AndroidManifest.xml` `BrowserTabActivity` path `/GrnXjN3CEbJYHbfz92yh9UJEtOc=` and `kMsalAndroidDebugRedirectUri` in `lib/data/calendars/microsoft/msal_client.dart`. CI (`.github/workflows/android-play.yml`) signs with the upload key and Play re-signs with the Play App Signing key, so Microsoft sign-in fails on Play-installed builds. `docs/integrations/microsoft.md` says the upload/Play redirects were "not created yet", and it and the manifest comment wrongly say the debug key signs release builds.
- **Decided (Marcus, 2026-11-17):** fix before Beta 1; BT2 (`docs/beta-tasks.md`) waits on B2.
- **Decided (PM, 2026-11-17):**
  - **Signature hashes** (base64 of the SHA-1 bytes in `docs/integrations/google.md`, computed with `xxd -r -p | base64`): debug `GrnXjN3CEbJYHbfz92yh9UJEtOc=` (matches today's manifest), upload `KHNkHbChKrRWAJkyXVtd/KNjQ2E=`, Play App Signing `BPrkAjDLqU+WO2zZgHKNZi+6qKE=`. The upload hash given in the BT2-1 report (`KHNkHbChKrRWAJkzJdW138o2NDY=`) does not match the upload SHA-1 and is not used.
  - **Runtime choice:** the app reads its signing SHA-1 through the existing `navigatemyday/app_identity` channel (`MainActivity.signingCertSha1`, `MethodChannelAndroidCertLookup`) when the MSAL client is first created, and derives `msauth://tech.fenna.navigatemyday/<url-encoded base64 hash>`; no lookup result → the debug redirect. No Kotlin change, no build-time define (Play re-signs after CI, so CI cannot know the final key). Plan: `docs/integrations/microsoft-plan.md`.
- **Approved (Marcus, 2026-11-17):** plan APPROVED; upload and Play redirects added in Entra.
- **Decided (Marcus, 2026-11-17):** `main` fails `flutter analyze` (~227 errors) since `b7ab907 pub updates` (riverpod 2→3, riverpod_generator 2→4, freezed 3→4, drift 2.28→2.35), in files B2 does not touch. B2 finishes on a scoped gate: analyze clean for B2's files, Microsoft/calendar tests green; the PR's Open items note `main` is red. The migration is B3. BT2 needs B2 and B3.
- **Flow:** integration plan (Marcus APPROVES; adds the two Entra redirects) → test-writer (failing repro tests for redirect selection) → api-integrator (effort high) → tester → integration-verifier (plan checklist) → code-reviewer ∥ qa-reviewer → final-reviewer → PR. Out of scope: `env/prod.json` stale keys, iOS, Google.
- **Subtasks:**
  - [x] **B2-1** Failing repro tests for Android redirect selection · agent: test-writer · files: `test/data/calendars/microsoft/msal_android_redirect_test.dart` · depends on: plan APPROVED
        Done: 9 cases for `msalAndroidRedirectUri` (three keys, colon/lowercase, null/invalid → debug) and `resolveAndroidRedirectUri` (lookup used, null/throw → debug, override skips lookup); fail to compile before B2-2 (1e72eee)
  - [x] **B2-2** Redirect per signing key: manifest paths, runtime selection, wiring, docs · agent: api-integrator (effort high) · files: `android/app/src/main/AndroidManifest.xml`, `lib/data/calendars/microsoft/msal_client.dart`, `lib/data/calendars/calendar_live_overrides.dart`, `docs/integrations/microsoft.md` · depends on: B2-1
        Done: redirect derived at runtime from the signing SHA-1 (debug fallback), three manifest paths, microsoft.md updated; `calendar_live_overrides.dart` unchanged; Microsoft tests 98 pass (d65874a)
  - [x] **B2-3** CHANGELOG `Fixed` entry · agent: docs-writer · files: `CHANGELOG.md` · depends on: B2-2
        Done: one `Fixed` bullet under Unreleased (f66cd6c); after verification: malformed-input cases added to B2-1.5 (7e6c48d), microsoft.md derivation note (70fa612), plan wording (b05a94f)
  - [x] **B2-4** tester → integration-verifier (plan checklist) → code-reviewer ∥ qa-reviewer → final-reviewer → PR · agent: PM · files: — · depends on: B2-2, B2-3
        Progress: tester @ f66cd6c scoped gate PASS (B2 files analyze clean, Microsoft 98/98; 5 calendar/places files fail to load on stale riverpod codegen = B3); integration-verifier all items PASS except release build BLOCKED by B3 and device smoke DEFERRED to Beta 1 notes (MSAL checks redirect vs signature only in broker mode, so the Play failure was inferred, not observed); code-reviewer and qa-reviewer APPROVE @ 7e6c48d (follow-up: move cert lookup out of `lib/data/places/`); final-reviewer READY; PR #50

### B3: Migrate code to the dependency upgrade (`b7ab907 pub updates`)
- **Report (PM, 2026-11-17, found in B2):** `b7ab907 pub updates` on `main` bumped `flutter_riverpod`/`riverpod` ^2.6.1 → ^3.5.0, `riverpod_annotation` → ^4.0.8, `riverpod_generator` → ^4.0.10, `freezed` → ^4.0.3, `drift`/`drift_dev` 2.28.0 → ^2.35, `drift_flutter` → ^0.3.1. `flutter analyze` on `main` now reports ~227 errors (e.g. riverpod's `Override` no longer exported: `lib/data/calendars/calendar_live_overrides.dart`, `test/support/calendar_test_overrides.dart`). Release builds for BT2 likely fail too.
- **Decided (PM, 2026-11-18):** public provider names stay unchanged (`@Riverpod(name:)` where generator 4 would drop the `Notifier` suffix); riverpod 3's default auto-retry is turned off app-wide (`retry` returns null on every `ProviderContainer`) so failures surface as before (no behavior change); riverpod 3 pausing is neutralized where it changed behavior: `PlacesActions` stays alive, the two places `StreamProvider`s keep delivering while paused, `_HomeBranchRoot` reacts via `ref.listen`; mechanical API migration may span more than ~3 files per subtask, grouped by owner.
- **Decided (Marcus, 2026-11-17):** keep the upgrade and migrate the code to it (not revert); separate task from B2; BT2 waits on it. Needs its own session, subtasks and plan (dependency change: Marcus approves anything beyond the versions already in `pubspec.yaml`). No version changes beyond `pubspec.yaml`; generated files regenerated with `build_runner`, never hand-edited.
- **Flow:** tester baseline → subtasks by area (riverpod imports/`Override`, codegen regen, freezed 4 classes, drift 2.35), each to the builder that owns its files → tester (analyze, full tests, `flutter build appbundle` and `flutter build ios --no-codesign` with `env/prod.json`) → code-reviewer ∥ qa-reviewer → final-reviewer → PR.
- **Done when:** `flutter analyze` is clean, the full test suite passes, both builds succeed, PR open. BT2 (Beta 1) waits on B2 and B3.
- **Subtasks:**
  - [x] **B3-0** Baseline analyze errors grouped by area · agent: tester · files: — · depends on: —
        Done: 204 errors (lib 164, test 40), 20 warnings, 3 infos; all riverpod 3 (42 in stale `*.g.dart`, legacy `StateProvider`/`Override`/`ProviderRef`/`valueOrNull`); no freezed 4 or drift 2.35 errors (1a54974)
  - [x] **B3-1** Regenerate riverpod codegen for riverpod_generator 4 (functional providers take `Ref`), `build.yaml` comment · agent: logic-builder (effort high: generator/analyzer behavior) · files: the 10 riverpod `generate_for` inputs in `build.yaml` + their `.g.dart`, `build.yaml` · depends on: B3-0
        Done: all generator inputs and `.g.dart` clean; freezed 4/drift 2.35 outputs regenerated as a side effect; `build.yaml` comment: analyzer now handles dot shorthands (scoping kept); 196 errors left (17abe51)
  - [x] **B3-2** Keep provider names: `@Riverpod(name: ...)` so generator 4 still emits `groupsNotifierProvider` and `permissionStatusNotifierProvider` (104 references) · agent: logic-builder · files: `lib/features/groups/providers/groups_notifier.dart`, `lib/features/settings/providers/permission_status_provider.dart` + `.g.dart` · depends on: B3-1
        Done: both names restored with `@Riverpod(name:, keepAlive: true)`; no other generator name changed (3eb9e3e)
  - [x] **B3-3** `Override` from `package:riverpod/misc.dart` in the live overrides · agent: api-integrator (effort low: import only) · files: `lib/data/{background/live_overrides,calendars/calendar_live_overrides,eta/eta_live_overrides,location/location_live_overrides,notifications/notifications_live_overrides}.dart` · depends on: B3-0
        Done: 5 files import `Override` from `package:riverpod/misc.dart`; analyze clean (671603a)
  - [x] **B3-4** Hand-written providers to riverpod 3 (`AutoDisposeNotifier` → `Notifier`, legacy `StateProvider` import, `valueOrNull` → `value`) · agent: logic-builder · files: `lib/features/*/providers/**` (non-generated), `lib/app/pending_reminder_event.dart`, `lib/features/siri/siri_snapshot_sync.dart` · depends on: B3-0
        Done: `Notifier` for `Events`/`PlacesActions`, legacy `StateProvider` import, `.value`; one `ref.mounted` guard in `assisted_care_sync_provider` `_run`; auto-retry on `savedPlacesProvider`/`calendarsBySourceProvider` flagged for QA (a31377f)
  - [x] **B3-5** UI layer to riverpod 3 (`valueOrNull` → `value`, legacy `StateProvider`/`StateController` import) · agent: feature-builder · files: `lib/app/{app_shell,reminder_coordinator}.dart`, `lib/features/events/{event_delete_flow,widgets/event_editor_sheet}.dart`, `lib/features/home/{home_page,widgets/home_pinned_row_slot,widgets/pick_place_sheet}.dart`, `lib/features/places/places_page.dart`, `lib/features/settings/pages/{about,calendars,reminders}_settings_page.dart` · depends on: B3-4
        Done: `.value` in 9 files, legacy imports in `app_shell`/`event_delete_flow`; analyze clean (cec661d)
  - [x] **B3-6** Tests and test support to riverpod 3 (`Override` from misc, legacy `StateProvider`, `valueOrNull`, deprecated `exists`, internal `copyWithPrevious`) · agent: test-writer (sonnet: API migration across ~25 files) · files: `test/**` with analyze issues · depends on: B3-4
        Done: 56 test files; `Override`/legacy/`.value`/`p.exists`; `copyWithPrevious` call dropped (riverpod 3 applies it); `test/support/override_utils.dart` `dedupeOverrides` (riverpod 3 rejects double overrides); analyze 0 issues; 5818 pass / 32 fail / 8 skip (b486e01)
  - [x] **B3-7** Docs: `AGENTS.md` (Riverpod 3, lifted drift pins, generator may import Flutter), `pubspec.yaml` comments, CHANGELOG `Fixed` · agent: docs-writer · files: `AGENTS.md`, `pubspec.yaml` (comments only), `CHANGELOG.md` · depends on: B3-1
        Done: AGENTS.md Riverpod 3 + generator notes, stale pin comment removed from pubspec.yaml, CHANGELOG Fixed (2f5d2a6)
  - [x] **B3-8** Fix the 32 riverpod 3 runtime failures (Assisted Care AC-R3/R17–R20/R26–R28 empty data; Places read-failure error card vs auto-retry; `UnmountedRefException` in `PlacesActions`) · agent: logic-builder (model opus, effort high: cause unclear) · files: `lib/main.dart`, `lib/data/background/*` container setup, the failing providers · depends on: B3-6
        Done (partial): `noProviderRetry` on both app containers; causes found: retry timers, `PlacesActions` disposed while unlistened, `StreamProvider` pause without listeners, `ref.watch` paused under `TickerMode` off (a4a1efe)
  - [x] **B3-9** `PlacesActions` not auto-disposed; `savedPlacesProvider`/`placePinsProvider` keep delivering while paused (riverpod 2 semantics, incl. the background container with no widgets) · agent: logic-builder · files: `lib/features/places/providers/places_notifier.dart`, `lib/features/places/providers/places_providers.dart` · depends on: B3-8
        Done: `placesActionsProvider` plain `NotifierProvider`; `_UnpausableStream` wraps the two places streams; assisted_care + places tests 459 pass / 0 fail (c756869)
  - [x] **B3-10** `_HomeBranchRoot` swaps while hidden under Settings (AC-R3): rebuild from `ref.listen`, not a paused `ref.watch` · agent: wiring-builder (sonnet: riverpod 3 pause semantics) · files: `lib/app/app_router.dart` · depends on: B3-8
        Done: `_HomeBranchRoot` `ConsumerStatefulWidget` with `listenManual` (not paused by `TickerMode`); AC-R3 and `test/app/` pass (78e9fe2)
  - [x] **B3-11** Test containers mirror the app: `retry: noProviderRetry` · agent: test-writer · files: `test/**` that build a `ProviderContainer`/`ProviderScope` · depends on: B3-8
        Done: `retry: noProviderRetry` on 78 root containers in 50 files; analyze 0 issues; full suite 5850 pass / 0 fail / 8 skip (d6a23ee)
  - [x] **B3-12** Gate: tester (analyze, full tests, `flutter build appbundle` + `flutter build ios --no-codesign` with `env/prod.json`) → code-reviewer ∥ qa-reviewer → final-reviewer → PR · agent: PM · files: — · depends on: B3-1..B3-11
        Progress: tester @ 667d0f3 analyze 0, format clean, 5850 pass / 0 fail / 8 skip, regen no diff; appbundle BLOCKED (no Android SDK, `dl.google.com` denied by network policy); iOS BLOCKED (Linux, no Xcode); code-reviewer APPROVE (5 LOW), qa-reviewer APPROVE (2 MED gap notes, LOW)
        Done: re-reviews APPROVE (code @ d261024, tests @ 3318090); main (B2) merged (a074aa0); final-reviewer READY @ a074aa0: analyze clean, 5863 pass / 0 fail / 8 skip; builds BLOCKED here (Open items); PR #51
  - [x] **B3-13** Review LOWs: `event_delete_flow` uses `package:riverpod/legacy.dart`; stale comments in `siri_snapshot_sync.dart:174` and `places_notifier.dart:33-35` · agent: logic-builder · files: those 3 · depends on: B3-12
        Done: `riverpod/legacy.dart` in `event_delete_flow`; two stale comments fixed (987027b)
  - [x] **B3-14** `AGENTS.md`: `Override` from `package:riverpod/misc.dart` or `flutter_riverpod/misc.dart` (matching the code) · agent: docs-writer · files: `AGENTS.md` · depends on: B3-12
        Done: one-sentence import-path note matching the code (e2d0cd8)
  - [x] **B3-15** Tests for the gaps: `noProviderRetry` returns null; `savedPlacesProvider`/`placePinsProvider` keep delivering while a subscription is paused · agent: test-writer · files: `test/core/provider_retry_test.dart`, `test/features/places/providers/places_stream_pause_test.dart` · depends on: B3-12
        Done: T1–T4 pass; T3/T4 fail with `_UnpausableStream` reverted; full suite 5854 pass / 0 fail / 8 skip (d6aa766)
        Fix (qa-reviewer): T2 throws `Exception` (riverpod 3 never retries an `Error`); fails with retry on (3 builds) (3318090)

### B4: iOS release build crashes Xcode 26.6 (stale CSQLite pin)
- **Found:** v0.3.0 iOS TestFlight run 44236883463, step "Flutter build (no codesign)": Xcode 26.6 aborts while resolving Swift packages, `NSInvalidArgumentException ... count of array (22) differs from count of index set (21)`. Nothing uploaded.
- **Cause (likely, not reproducible here: local Xcode is 27.0):** B3 moved `sqlite3` 2.9.4 → 3.9.1 and `sqlite3_flutter_libs` → 0.6.0+eol, so the generated plugin package no longer depends on `CSQLite`, but both committed `Package.resolved` files still pin `csqlite`. Xcode 27 drops the stale pin on its own (the local `flutter build ipa` in BT2-2 deleted exactly that block); Xcode 26.6 crashes on it.
- **Decided (Marcus, 2026-11-17):** fix as B4, then tag `v0.3.1` (patch) for both platforms; the `v0.3.0` tag stays.
- **Fix:** delete the `csqlite` pin from both `Package.resolved` files, nothing else (no `project.pbxproj` changes: Xcode 27's re-serialization stays out, CI runs Xcode 26.6). Add a 0.3.1 changelog entry. No repro test: the failure is in Xcode's package resolution, not app code; proof is a local iOS build that leaves the files unchanged, then the v0.3.1 CI run.
- **Subtasks:**
  - [x] **B4-1** Remove the `csqlite` pin from both `Package.resolved` files; add `## [0.3.1]` to `CHANGELOG.md` · agent: feature-builder (haiku: lock-file and changelog edit) · files: `ios/Runner.xcworkspace/xcshareddata/swiftpm/Package.resolved`, `ios/Runner.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`, `CHANGELOG.md` · depends on: —
    Done: csqlite pin removed from both `Package.resolved` (8 deletions each, files identical, valid JSON); `## [0.3.1]` changelog entry (85ce8f7)
  - [x] **B4-2** `flutter build ios --release --no-codesign` with `env/prod.json`: passes and leaves both `Package.resolved` files unchanged; analyze + tests · agent: tester · files: — · depends on: B4-1
    Done: `flutter build ios --release --no-codesign` with prod passes on Xcode 27.0 and leaves both `Package.resolved` unchanged; analyze clean; 5855 passed, 16 skipped, 0 failed (85ce8f7)

### B5: iOS missing location "always" purpose string (ITMS-90683)
- **Found:** App Store Connect processing of the v0.3.1 upload sent ITMS-90683: the `Runner.app` Info.plist needs `NSLocationAlwaysAndWhenInUseUsageDescription`. The app only asks for when-in-use location, but `geolocator`'s iOS code references the "always" API, so Apple requires the key anyway. The same email had ITMS-90725 (built with the iOS 26.5 SDK; the iOS 27 SDK is required from April 2027).
- **Decided (Marcus, 2026-11-18):** iOS release builds are built locally (Xcode 27) from now on, which handles ITMS-90725. Fix ITMS-90683 as B5. Updating `docs/release.md` and the iOS tag workflow to match is a separate follow-up.
- **Fix:** add `NSLocationAlwaysAndWhenInUseUsageDescription` to `ios/Runner/Info.plist` right after `NSLocationWhenInUseUsageDescription`. The text has to be true for an app that never asks for background location: "NavigateMyDay uses your location while the app is open to estimate travel times to your events. It doesn't use your location in the background." No app code changes and no permission request changes. No repro test: it's a plist key that Apple checks when the upload is processed.
- **Subtasks:**
  - [x] **B5-1** Add the purpose string to `Info.plist`, plus a 0.3.2 changelog entry · agent: feature-builder (haiku: plist copy) · files: `ios/Runner/Info.plist`, `CHANGELOG.md` · depends on: —
    Done: key added after `NSLocationWhenInUseUsageDescription` (+2 lines, `plutil -lint` OK); `## [0.3.2]` changelog entry (84a2c54)
  - [x] **B5-2** `plutil -lint`, key present in the built `Runner.app`, `flutter build ios --release --no-codesign` with prod, analyze + tests · agent: tester · files: — · depends on: B5-1
    Done: built `Runner.app` (prod, Xcode 27.0) carries both location keys; no tracked files modified; analyze clean; 5855 passed, 16 skipped, 0 failed (84a2c54)
### B10: Android CI: release bundle build killed on the runner
- **Found (2026-11-18):** Android Play runs for v0.3.0 (run 44236883487, after a re-run for a Flutter SDK download error) and v0.3.1 (run 44239507822) both died in "Build release app bundle" after 8–10 minutes with "The operation was canceled". The job then hung in "Complete job" (the runner stopped reporting) until the PM cancelled it. Nothing reached Play. This is the workflow's first real build; BT1 was verified statically only.
- **Likely cause:** `android/gradle.properties` sets `org.gradle.jvmargs=-Xmx8G -XX:MaxMetaspaceSize=4G`. The repo is private, so `ubuntu-latest` is the standard private runner with 2 vCPUs and about 7 GB of RAM. Gradle's 8 GB heap plus the Kotlin daemon and R8 exceed that, the OOM killer takes down the runner agent, and you get exactly a cancelled step and a job that never completes. The same bundle builds locally (81 MB, BT2-2).
- **Fix:** CI-only memory limits in `.github/workflows/android-play.yml` before the build step: write `~/.gradle/gradle.properties` (it overrides the project file) with `org.gradle.jvmargs=-Xmx3g -XX:MaxMetaspaceSize=768m -XX:+HeapDumpOnOutOfMemoryError`, `kotlin.compiler.execution.strategy=in-process` (tightened in B10-4), `org.gradle.workers.max=2`, and `org.gradle.daemon=false`. Leave the local 8 GB in `android/gradle.properties` as it is. Optional: a `free -h` / `df -h` line in the step for diagnostics. Don't use a paid larger runner without asking Marcus.
- **Decided (Marcus, 2026-11-18):** cut CI test time on release tags. Every PR already runs the full suite through the tester before merging, and a tag can only point at `main`. So: remove the `checks` job (it downloads Flutter a second time) and remove `needs: checks`; run `flutter analyze` as a step in the `android` job after `flutter pub get`; don't run `flutter test` on tags. **Same for `.github/workflows/ios-testflight.yml`** (Marcus, 2026-11-18: "tests on both sides"): remove its `checks` job and `needs: checks`, and run `flutter analyze` in the build job. Update `docs/release.md` to match. BT3 (local iOS releases) builds on this change.
- **Flow:** release-manager (workflow) → integration-verifier release check (signing steps unchanged) → final-reviewer → PR → after merge, re-run Android Play from `main` with tag `v0.3.1` (Actions → Run workflow; no new tag needed, versionCode 814).
- **Acceptance:** the workflow changes cover only the Android memory settings and, in both workflows, the checks change (analyze in the build job, no tests on tags); after merge, the `v0.3.1` dispatch builds, verifies the signature and uploads to internal testing.
- **Subtasks:**
  - [x] **B10-1** Android CI memory step; drop the `checks` job and `needs: checks` and add `flutter analyze` to the build job in both workflows; `docs/release.md` to match · agent: release-manager · files: `.github/workflows/android-play.yml`, `.github/workflows/ios-testflight.yml`, `docs/release.md` · depends on: —
    Done: Gradle memory step before the bundle build (writes `~/.gradle/gradle.properties`, prints `free`/`df`); `checks` job removed and `flutter analyze` added to the build job in both workflows; release doc updated (27e3f6c)
  - [x] **B10-2** Static checks: actionlint (or YAML parse) on both workflows, analyze; confirm no other workflow/file changed · agent: tester · files: — · depends on: B10-1
    Done: both workflows parse; no `checks` job, `needs: preflight`, analyze right after pub get, no `flutter test`; memory step writes the exact 4 lines; diff limited to workflows + docs; `flutter analyze` clean (21f784a)
  - [x] **B10-3** Release check: signing, secrets and upload steps unchanged in both workflows · agent: integration-verifier · files: — · depends on: B10-1
    Done: release check READY: signing, secrets, upload, guards and cleanup unchanged; user-level gradle.properties overrides the project file; doc wording on where tests run fixed in 21f784a; runner fit and dispatch are post-merge checks (21f784a)
  - [x] **B10-4** Tighten the CI memory budget (Marcus, 2026-11-18, PR #58 review: 4 GB heap + 1 GB metaspace + a 1.5 GB Kotlin daemon was too close to ~7 GB): `-Xmx3g`, metaspace 768m, `kotlin.compiler.execution.strategy=in-process` (one JVM), 2 workers, no daemon; `docs/release.md` to match · agent: release-manager · files: `.github/workflows/android-play.yml`, `docs/release.md` · depends on: B10-3
    Done: YAML parses; the heredoc writes the 4 lines at column 0; signing/upload steps untouched (508f60c)

### B11: Auto-start navigation (regression) and setting
- **Found (Marcus, 2026-11-18):** in the legacy app, Google Maps started navigating immediately. Legacy `MapsHandoff.swift` (`.swift-ref/navigatemyday/NavigateMyDay/Data/Navigation/MapsHandoff.swift:7-31`) added `dir_action=navigate` to the Google Maps URL, and Apple's `/directions` URL starts guidance unless `start=0`. The Flutter migration dropped it (`lib/data/maps/url_maps_launcher.dart:15-37`: "no `dir_action=navigate` (no auto-start)"), and there is no recorded decision. Every Directions/Go button and Siri ("Next stop", "Go to <place>", which use the snapshot `url`) now open the route preview and wait for Start. On iOS below 18.4 the Apple legacy `daddr` URL also only previews.
- **Decided (Marcus, 2026-11-18):** restore auto-start, and add a setting for it on the phone: Settings → Navigation → "Auto-start navigation". Run after B8 and B10.
- **TARGET? ask Marcus (at /task start):** the default for existing and new users: on (legacy behavior, recommended) or off. Also whether Siri follows the setting (recommended: yes, it uses the same URL).
- **Scope:**
  - `AppSettings.autoStartNavigation` (bool): drift column plus a migration step (next `schemaVersion` after the current one; follow the `from >= N` guard pattern in `app_database.dart`), repository, fakes and fixtures.
  - URL builders: Google gets `dir_action=navigate` when on; Apple `/directions` gets `start=0` when off (verify on a device which form starts guidance on 18.4+); decide the pre-18.4 Apple path; the Siri/CarPlay snapshot URLs follow the setting (`siri_snapshot_builder.dart`). CarPlay's `comgooglemaps://` has no auto-start option (unchanged, same as legacy).
  - UI: a switch row on `navigation_settings_page.dart` with a one-line description; strings in `lib/l10n/app_en.arb`. A change to an existing screen, so ui-layout-engineer → a11y-designer specify the row (it reuses the existing switch row; no new component), then the builders.
- **Flow (bug flow + small design pass):** test-designer/test-writer write failing URL tests (Google has `dir_action=navigate` when on) → api-integrator (URL builders, `lib/data/maps/`) ∥ logic-builder (settings model and migration) → feature-builder (row + strings) → tester → code-reviewer ∥ qa-reviewer → final-reviewer. Coordinate with R11 (Settings polish): if R11 is running, this row must match its new Settings styling; the files only overlap in `app_en.arb`, so don't run both at once.
- **Acceptance:** with the setting on, Directions/Go and Siri start navigation immediately in Google Maps, and in Apple Maps on iOS 18.4+; with it off, they open the route preview; the setting persists across launches and migrates existing users to the agreed default; tests pass.
- **Decided (Marcus, 2026-11-18, /task start):** the default is **off** for new installs and existing users (migration adds the column with default false; today's preview behavior is kept until the user opts in). Siri and CarPlay snapshot URLs **follow the setting** (same URL as the in-app buttons).
- **Decided (PM, 2026-11-18):** URL forms follow legacy `MapsHandoff.swift`. Google `https://www.google.com/maps/dir/`: append `&dir_action=navigate` when on, nothing when off. Apple unified `/directions` (iOS 18.4+): append `&start=0` when off, nothing when on (legacy: "Apple Maps starts guidance unless told to only show the route"). Apple legacy `daddr` (below 18.4): unchanged, no auto-start parameter exists, so it always previews (documented limitation). Android `geo:` fallback unchanged. CarPlay `comgooglemaps://` unchanged. API: a named `bool autoStart = false` on `UrlMapsLauncher.directionsUri`, `MapsLauncher.openDirections` and the `DirectionsUriBuilder` typedef; callers pass `settings.autoStartNavigation`. Device check of the Apple form goes in the PR's Open items.

**Subtasks**
- [x] **B11-1** Spec the Auto-start navigation switch row (placement, copy, behavior rules S-R45..) · agent: ui-layout-engineer · files: `docs/design/settings/spec.md` · depends on: —
      Done: section 2.9 + S-R45..S-R50; row above Announce; subtitle "Start directions right away when Maps supports it" (80d06da)
- [x] **B11-2** a11y check of the new row · agent: a11y-designer · files: `docs/design/settings/a11y.md` (create if missing) · depends on: B11-1
      Done: PASS, no findings; Figma row 184:8668 added by canvas-designer (no commit) (f55d014)
- [x] **B11-3** Failing-test plan (URL builders on/off, settings default/persist/migration v10→v11, snapshot URL follows setting, launcher receives the setting, row toggles) · agent: test-designer · files: `.qa/b11-auto-start-navigation/test-plan.md` · depends on: B11-1
      Done: 8 cases B11-R1..R8 (7 unit, 1 widget); `.qa/` git-ignored (—)
- [x] **B11-4** Write the failing tests · agent: test-writer · files: tests named in the plan, `test/fixtures/settings_fixtures.dart` · depends on: B11-3
      Done: B11-R1..R8 written; all fail (compile: new names missing; schema version 10≠11) (62672b7)
      Stale expectations updated after the build: Apple URL default `start=0` (2394fd7); `auto_start_navigation` column allowed again (67b6e1a)
      Launcher doubles take `autoStart`; S-R18 no longer lists auto-start (model, column, Navigation row); B11-R6, R8 pass (8dc3dd9)
      After the first full run (4 stale): A11Y-SET-2, V-SET-17, V-SET-4 scoped to the Announce row; H-R25 Apple URL ends `&start=0` (2d6bbdc)
- [x] **B11-5** URL builders + launcher interface + fake + maps doc · agent: api-integrator · files: `lib/data/maps/url_maps_launcher.dart`, `lib/data/maps/maps_launcher.dart`, `lib/data/fakes/fake_maps_launcher.dart`, `docs/integrations/maps.md` · depends on: B11-4
      Done: `autoStart` on builders, launcher, fake (`autoStarts`); maps.md updated; B11-R1, R2 pass (f0516a9)
- [x] **B11-6** `AppSettings.autoStartNavigation`, drift column, v11 migration, repository · agent: logic-builder · files: `lib/data/settings/models/app_settings.dart`, `lib/data/db/app_settings_table.dart`, `lib/data/db/app_database.dart`, `lib/data/settings/drift_settings_repository.dart` (+ generated) · depends on: B11-4
      Done: field, column, schema v11 migration (existing rows false), repository; B11-R3, R4 pass (bebaca4)
- [x] **B11-7** Callers pass the setting; notifier setter · agent: logic-builder · files: `lib/features/announce/announced_directions.dart`, `lib/features/siri/siri_snapshot_builder.dart`, `lib/features/settings/providers/settings_notifier.dart` · depends on: B11-5, B11-6
      Done: launcher call and Siri builder pass the setting; `setAutoStartNavigation`; B11-R5 passes; test doubles need `autoStart` (B11-4d) (51672b6)
- [x] **B11-8** Switch row + strings · agent: feature-builder (haiku: copy and one existing row) · files: `lib/features/settings/pages/navigation_settings_page.dart`, `lib/l10n/app_en.arb` (+ generated) · depends on: B11-2, B11-7
      Done: row above Announce on every platform; `settingsAutoStartNavigation*` strings; analyze clean (713eae1)
- [x] **B11-9** analyze + full tests · agent: tester · depends on: B11-8
      Done: first run 4 stale failures (fixed in 2d6bbdc); rerun analyze clean, 5875 pass, 16 skip, 0 fail (cc68902)
- **Code review (2026-11-18): CHANGES REQUESTED.** CarPlay's Apple driving URLs (`carUrl` with Apple selected, `carFallbackUrl` with Google selected) ignored the setting and always carried `start=0`. Per Marcus's decision they follow it; only `comgooglemaps://` is unaffected. qa-reviewer: APPROVE (minor items; the R1 "on" check tightened in B11-11). Spec S-R49/S-R50 corrected (2919fcf).
- [x] **B11-11** Failing tests: CarPlay URLs follow auto-start (B11-R9, R10) · agent: test-writer · files: `test/data/maps/car_maps_urls_test.dart`, `test/features/siri/siri_snapshot_builder_test.dart`, `test/fixtures/siri_fixtures.dart` · depends on: —
      Done: R9 fails to compile (`build` has no `autoStart`), R10 fails (builder does not pass it) (0c80421)
      Inline test closure takes `autoStart`; siri tests 118/118, B11-R10 passes (8e35313)
- [x] **B11-12** `CarMapsUrls.build(..., {bool autoStart = false})` + typedef + maps.md CarPlay section · agent: api-integrator · files: `lib/data/maps/car_maps_urls.dart`, `docs/integrations/maps.md` · depends on: B11-11
      Done: `build` and `CarUrlsBuilder` take `autoStart`; Apple CarPlay URLs follow it; maps.md CarPlay section; B11-R9 passes (a74ac12)
- [x] **B11-13** Snapshot builder passes the setting to the car URL builder · agent: logic-builder · files: `lib/features/siri/siri_snapshot_builder.dart` · depends on: B11-11
      Done: both CarPlay calls pass `autoStart`; one inline test closure needs the new named param (a59b6bf)
- [x] **B11-10** code-reviewer ∥ qa-reviewer, CHANGELOG (docs-writer), final-reviewer · depends on: B11-13
      Progress: code-reviewer APPROVE on re-review (CarPlay fix); qa-reviewer APPROVE; CHANGELOG `### Added` entry (1166490); final run analyze clean, 5879 pass, 16 skip, 0 fail (1166490)
      final-reviewer NOT READY (docs/naming): Home/Places/AC specs synced (d6593bf); legacy inventory auto-start MIGRATED (db5aee2); tests renamed to S-R45..S-R50 (6e91093)
      Rerun analyze clean, 5879 pass, 16 skip, 0 fail (9e53a27); qa-reviewer relabel B11-R9 → S-R50 (1772997, names only, 21/21)
      Done: code-reviewer and qa-reviewer APPROVE; final-reviewer READY (9c799d9)

### B12: Siri and CarPlay next stop goes stale
- **Found (PM, 2026-11-18; Marcus asked to fix it for v0.3.2):** "Hey Siri, next stop in My Day" and CarPlay's stop list read the snapshot Dart writes to `UserDefaults` (`nmd.siri.snapshot`, `docs/integrations/siri.md`). `SiriSnapshotSync` (`lib/features/siri/siri_snapshot_sync.dart`) only runs while the app is open, not in the background refresh (`lib/data/background/`, about every 30 minutes). The snapshot's `nextStop` and `upcomingStops` carry no start/end time, so Swift can't skip a stop that has ended. Result: if the app hasn't been opened since the 12:30 class ended, Siri still navigates to it.
- **Fix:**
  - Publish the snapshot from the background refresh too, after the calendar refresh (iOS: the background engine must register the `nmd/siri` channel, as `AppDelegate.swift` does for the foreground engine; it currently registers no `nmd/eta`, see B5's review).
  - Add `startsAt`/`endsAt` (UTC ISO-8601, additive, `version` stays 1) to `nextStop` and `upcomingStops[]`. Swift (`ios/Runner/AppIntents/SiriSnapshot.swift`, `NextStopIntent.swift`, `CarPlaySceneDelegate.swift`) picks the first stop whose `endsAt` is still in the future (fall back to `nextStop` when the times are missing), and drops ended ones from the CarPlay list.
  - Keep the URLs consistent with B11's auto-start setting (B11 lands first).
- **Flow (bug flow):** test-designer/test-writer → failing tests (the background refresh publishes; the snapshot JSON has the times; the Swift selection is tested via the Dart contract test plus a Swift unit test if the Runner has a test target) → api-integrator (channel, Swift reader and contract doc `docs/integrations/siri.md`) ∥ logic-builder (background publish) → tester (including `flutter build ios`) → code-reviewer ∥ qa-reviewer → final-reviewer.
- **Acceptance:** after an event ends, Siri "next stop" and CarPlay go to the following event without opening the app (within one background refresh, or immediately by time filtering); the snapshot contract doc is updated; tests pass.
- **Contract (PM, 2026-11-18; the approved plan for this change: no new provider, account, scope or entitlement, platform channel only):**
  - **JSON v1, additive** (`version` stays 1): `startsAt`/`endsAt` (UTC ISO-8601 ending in `Z`, nullable in Swift, always written by Dart) on `nextStop` and every `upcomingStops[]` entry. New top-level `stops[]`: Siri stops, the first 3 of the chosen stop list that have a `url`, same shape as `nextStop` (`title`, `address?`, `url`, `announcement?`, `startsAt`, `endsAt`); always written, `[]` when none; `nextStop` stays `stops.first` (or `null`) for older readers.
  - **Dart models** (`lib/data/siri/models/siri_snapshot.dart`): `SiriStop` and `SiriCarStop` gain `DateTime? startsAt`, `DateTime? endsAt`; `SiriSnapshot` gains `@Default(<SiriStop>[]) List<SiriStop> stops`; new `SiriStopsUpdate` (`version` = 1, `updatedAt` UTC, `nextStop`, `stops`, `upcomingStops`) with `toContractJson()` forcing every DateTime to UTC `Z` (also in `SiriSnapshot.toContractJson()`).
  - **Publisher:** `SiriSnapshotPublisher.publishStops(SiriStopsUpdate)` → `Result<void, AppFailure>`, method `publishStops` on `nmd/siri`, argument the JSON string, same error mapping as `publish`. Fake records the updates.
  - **Swift merge (`publishStops`):** reads the stored snapshot JSON as a dictionary; if none is stored, or it is unreadable or another `version`, ignores the update (result `nil`); otherwise replaces `updatedAt`, `nextStop`, `stops`, `upcomingStops`, keeps every other key (`places`, `carPlaces`, `mapsApp`, `announce`), writes it back, refreshes shortcut parameters (iOS 18+) and posts `nmd.siri.snapshotDidChange`. `bad_args` for a missing or non-string argument or JSON that is not an object.
  - **Swift selection** (pure, unit-tested in `RunnerTests`): `SiriSnapshot.currentStop(now:)`: candidates are `stops` when non-empty, else `[nextStop]`; the first whose `endsAt` is nil or after `now`; nil → `noNextStop`. `SiriSnapshot.currentCarStops(now:)`: `upcomingStops` without the entries whose `endsAt` is at or before `now` (nil kept). `NextStopIntent` and the CarPlay "Upcoming" section use them; CarPlay also refreshes its sections at the earliest future `endsAt` of the listed stops (one timer, replaced on each refresh, cancelled on disconnect). Malformed or missing times decode leniently to nil.
  - **iOS background engine:** `AppDelegate`'s workmanager registrant callback registers `SiriSnapshotChannel` on the background registry (`registry.registrar(forPlugin: "SiriSnapshotChannel")`). `nmd/eta` stays foreground only (out of scope).
  - **Builder** (`lib/features/siri/siri_snapshot_builder.dart`): one shared `buildSiriStops({stops, settings, directionsUri, carUrls, announcements})` → `({SiriStop? nextStop, List<SiriStop> stops, List<SiriCarStop> upcomingStops})`, used by `buildSiriSnapshot`; Siri `stops` are the first 3 *with a buildable url* (`carPlayMaxStops`); times are the `HomeStop`'s `startsAt`/`endsAt` in UTC.
  - **Background publish** (`lib/features/siri/siri_background_stops.dart`, new): `Future<void> publishSiriStopsInBackground(ProviderContainer c, {required List<CalendarEvent> events, required AppSettings settings, required DateTime now, required bool Function() isCancelled})`. Skips when `settings.assistedCareEnabled` (group events are not visible headless; Swift's time filter still applies). Otherwise builds `HomeStop`s from the cached events exactly like Home: `selectNextUp` with `!isAllDay && isEventVisible(event, settings.activeChoice)`, travel mode `event.travelModeOverride ?? settings.defaultTravelMode`, no ETA; with `announceDestination` on it computes the stop sentences with `computeSiriAnnouncements` (places empty); then `publishStops` with `buildSiriStops` output. Checks `isCancelled` before publishing; never throws (logs `runtimeType`).
  - **Runner** (`lib/data/background/background_refresh_runner.dart`): `runBackgroundRefresh(container, {..., BackgroundEventsHook? onEvents})` with `typedef BackgroundEventsHook = Future<void> Function(List<CalendarEvent> events, AppSettings settings, bool Function() isCancelled)`. The events are loaded (refresh + cache) whether or not leave-by reminders are on; with reminders off the reminders are still cancelled (RM-1). After the reminder sync, when events are non-null and the run is not cancelled, it awaits `onEvents`. A failing hook does not fail the run. The dispatcher (`background_refresh.dart`) passes a hook that calls `publishSiriStopsInBackground` with the container and `clockProvider` now.
- **Rules (tests are named after them):** B12-R1 snapshot and update JSON carry `startsAt`/`endsAt` (UTC `Z`) on `nextStop`, `stops[]`, `upcomingStops[]`; `stops` is the first 3 with a url, `nextStop == stops.first`. B12-R2 `publishStops` sends the JSON string on `nmd/siri` and maps errors like `publish`. B12-R3 a background run publishes the stops of the cached events (ended ones excluded, Home's order and travel modes), also with leave-by reminders off. B12-R4 no background publish in Assisted Care mode, on a cache that never synced, or after cancellation; a failing publish does not fail the run. B12-R5 Swift `currentStop(now:)` skips ended stops and falls back to `nextStop` without times. B12-R6 Swift `currentCarStops(now:)` drops ended rows. B12-R7 Swift merge keeps places/carPlaces and ignores an update with no stored snapshot.

#### Subtasks
- [x] **B12-1** Failing-test plan for B12-R1..R7 · agent: test-designer · files: `.qa/b12-siri-background/test-plan.md` · depends on: —
      Done: 10 unit cases (7 Dart, 3 Swift); PM: `nextStop` = first stop with a url; RM-1 off-test now expects the refresh plus cancel-all; `.qa/` git-ignored (—)
- [x] **B12-2** Write the failing tests (Dart R1–R4; Swift R5–R7 in `ios/RunnerTests/`) · agent: test-writer · files: tests named in the plan · depends on: B12-1
      Done: 10 cases in 5 Dart + 1 Swift test files (Swift file added to RunnerTests in pbxproj); fail to compile on the new symbols; fake records `updates` (2c76fb5)
- [x] **B12-3** Models, `publishStops` publisher + fake, contract doc · agent: api-integrator · files: `lib/data/siri/models/siri_snapshot.dart` (+ generated), `lib/data/siri/siri_snapshot_publisher.dart`, `lib/data/fakes/fake_siri_snapshot_publisher.dart`, `docs/integrations/siri.md` · depends on: B12-2
      Done: Models (times, `stops`, `SiriStopsUpdate`), `publishStops` + fake `updates`, siri.md (33c3114); old exact-key tests updated by test-writer (993db05)
- [x] **B12-4** Swift: channel merge, background registration, reader times and selection, intent, CarPlay · agent: api-integrator · files: `ios/Runner/SiriSnapshotChannel.swift`, `ios/Runner/AppDelegate.swift`, `ios/Runner/AppIntents/SiriSnapshot.swift`, `ios/Runner/AppIntents/NextStopIntent.swift`, `ios/Runner/CarPlay/CarPlaySceneDelegate.swift` · depends on: B12-2
      Done: Lenient times, `stops`, `currentStop`/`currentCarStops`, pure `merge` + `publishStops`, intent, CarPlay refresh timer, background-engine registration; RunnerTests pass (45d42d9)
- [x] **B12-5** Builder `buildSiriStops` with times and `stops` · agent: logic-builder · files: `lib/features/siri/siri_snapshot_builder.dart` · depends on: B12-3
      Done: `buildSiriStops` shared by `buildSiriSnapshot` (5d2732e); test doubles/nullable asserts fixed by test-writer (a0b6c30)
- [x] **B12-6** Background publish + runner hook + dispatcher · agent: logic-builder · files: `lib/features/siri/siri_background_stops.dart`, `lib/data/background/background_refresh_runner.dart`, `lib/data/background/background_refresh.dart` · depends on: B12-5
      Done: `publishSiriStopsInBackground`, runner `onEvents` hook, dispatcher (4408b75); PM: reminders off cancels all before the event load (5445d11)
- [x] **B12-7** analyze, full tests, Swift unit tests, `flutter build ios --no-codesign` · agent: tester · depends on: B12-4, B12-6
      Done: analyze clean, format clean, `flutter test` 5904 passed / 16 skipped / 0 failed, RunnerTests pass, `flutter build ios --no-codesign` ok at 56df01f (test lint infos fixed f91121d; format 56df01f)
- [x] **B12-8** Reviews · agent: code-reviewer ∥ qa-reviewer · depends on: B12-7
      Done: code-reviewer APPROVE (MED-1 hook unbounded → 8 s `eventsHookTimeout`, 943dafa); qa-reviewer APPROVE (added B12-R4c f99f367, B12-R4d 846fc94, tightened 7a81ef6); LOWs → PR Open items
- [x] **B12-9** Merge gate · agent: final-reviewer · depends on: B12-8
      Done: READY at b59dabe after restoring the RunnerTests.swift pbxproj entries (b59dabe) and a CHANGELOG line (c3950b3); PR #60

### B13: Invite links don't open the app (link-association files 404)
- **Found (PM, 2026-11-19, while working B6):** after the apex fix (fenna.tech no longer 308-redirects to www), `https://fenna.tech/.well-known/apple-app-site-association` and `/.well-known/assetlinks.json` return 404 `text/html`. The app declares `applinks:fenna.tech` (`ios/Runner/Runner.entitlements`) and an auto-verified https `fenna.tech` `/join/` intent filter (`android/app/src/main/AndroidManifest.xml`), so `https://fenna.tech/join/<code>` opens the browser instead of the app. `www.fenna.tech` 308-redirects, and iOS doesn't follow redirects for the AASA, so the files must be on the apex.
- **Decided (Marcus, 2026-11-19):** log and fix it; the app keeps the apex host. Android is not on Play yet, so `assetlinks.json` lists the debug key and the upload key; the Play App Signing key is added when the app goes on Play.
- **Fix (outside this repo):** Marcus deploys both files on the fenna.tech website (bodies and serving rules in `docs/integrations/universal-links.md` §2–4). No app change. iOS: team `Q6VDNMF2TC`, bundle `tech.fenna.navigatemyday`, paths `/join/*`. Android: package `tech.fenna.navigatemyday`; debug SHA-256 `3E:89:…:CE:6F` (confirmed 2026-11-19); upload-key SHA-256 from Marcus (`keytool -list -v -keystore android/upload-keystore.jks -alias upload`).
- **Acceptance:** both URLs return 200 `application/json` on the apex with no redirect and the IDs above; the outcome is recorded in `docs/integrations/universal-links.md`.

#### Subtasks
- [x] **B13-1** Marcus deploys the two files on fenna.tech · agent: — (Marcus) · files: website repo · depends on: —
      Done: `public/.well-known/` files plus a `headers()` entry in the site's `next.config` for the AASA content type; upload-key SHA-256 `1E:1C:…:99:92` added (website repo)
- [x] **B13-2** Verify with curl (status, content type, no redirect, IDs) and Apple's CDN · agent: PM · files: — · depends on: B13-1
      Done: both 200 `application/json`, no redirect, IDs match; Apple CDN serves the AASA; Google Digital Asset Links lists both keys, no errors (—)
- [x] **B13-3** Record the outcome in `docs/integrations/universal-links.md` · agent: docs-writer · files: `docs/integrations/universal-links.md` · depends on: B13-2
      Done: §3 deployed fingerprints, §4 Next.js `headers()`, §8 checklist, new §9 status (46a76f4)

### B6: Groups "Couldn't sync groups" (Beta 1)
- **Found (Marcus, 2026-11-18, TestFlight v0.3.1 on iPhone):** Settings → Groups shows the error banner "Couldn't sync groups — Something went wrong on our end. Try again in a moment." with Retry, above "No shared groups yet". This user has no groups. "On our end" is the server-error mapping, so the groups list call to the NMD backend (`NMD_API_BASE_URL` = `https://fenna.tech/api/nmd`) returned a 5xx, or the client mapped another failure to it.
- **Flow (bug flow):** find out first which call fails and why: device-ID registration, the groups list with no tokens, or a backend 5xx. Use the prod API with a fresh device ID from a test or script, and `docs/integrations/nmd-backend.md`. If the backend is at fault, stop and report to Marcus (the backend is outside this repo). If the client is at fault (for example calling the API with no group tokens, or a wrong error mapping), write a failing repro test, then api-integrator fixes `lib/data/groups/`. A user with no groups must see no error.
- **Acceptance:** with no groups, Groups shows the empty state with no banner. A real server error still shows the banner. Repro test passes.
- **Diagnosis (PM, 2026-11-19):** the backend is fine; the host is not. `https://fenna.tech/*` answers `308 → https://www.fenna.tech/*`. On cold start with no stored token the app calls `POST /groups/restore`; the client does not follow the 308 and maps it to `server` ("on our end"). On `www.fenna.tech` the same call with a fresh device ID returns `200 {"memberships":[]}`. Also `/.well-known/apple-app-site-association` and `/.well-known/assetlinks.json` 308 to www and 404 there, so `fenna.tech/join/<code>` universal links and Android app links are likely broken too (iOS does not follow redirects for AASA).
- **Decisions (Marcus, 2026-11-19):** fix the hosting, not the app: apex `fenna.tech` serves directly again (or `/api` and `/.well-known` are exempt from the www redirect); the app keeps `https://fenna.tech/api/nmd`. A 3xx stays mapped to `server` (a redirect is a server config fault). Once hosting is fixed: verify restore/sync/AASA/assetlinks on the apex host, then one repro test that a `200 {"memberships":[]}` restore with no tokens shows the empty state with no banner.
- [x] **B6-1** Repro test: no tokens + empty restore → empty state, no banner; a 5xx still shows the banner · agent: test-writer (plan by test-designer) · files: `test/data/groups/`, `test/features/groups/` · depends on: hosting fix (done 2026-11-19)
      Done: plan in `.qa/B6-1/test-plan.md` (not committed); B6-T1 empty restore on cold start → no failure, no sync; B6-T2 308 → ServerFailure, retry ok; 5xx banner already covered (0e48c65)

### B7: Calendar session restore hangs, and Home has no status message (Beta 1)
- **Found (Marcus, 2026-11-18, TestFlight v0.3.1, updated over an earlier build):** Settings → Calendars showed Google as "Checking…" indefinitely until he re-ran onboarding. Home showed only the loading skeleton, with nothing saying what was wrong or what would help.
- **Decided (Marcus, 2026-11-18):** when a Google (or Microsoft) session can't be restored silently, stop "Checking…" after a timeout, mark the provider as needing sign-in, and show "Sign in again". No automatic sign-in sheet. Home and Events show a banner saying the calendar couldn't load and what to do (Sign in again / Retry), not just the skeleton. Reuse the existing banner pattern and the "Fix" action from the Events sync banner.
- **Flow (bug flow):** failing repro tests first: silent restore never completes → state becomes needs-sign-in within the timeout; Home shows the banner. Then logic-builder fixes `lib/data/calendars/google/` restore and the calendar status state (opus if the cause is unclear). Copy goes in `lib/l10n/app_en.arb` (feature-builder haiku). The UI changed, so a11y-designer checks the banner. Check whether the hang comes from the B1 change (`PluginGoogleAuth.signIn`) or from the google_sign_in upgrade in B3.
- **Acceptance:** no provider stays on "Checking…" for more than the timeout; needs-sign-in shows "Sign in again" on Calendars and a banner on Home/Events; signing in again restores events without re-running onboarding; tests pass.
- **Diagnosis (PM, 2026-11-19, from code):** nothing bounds a silent restore. `CalendarAccounts._restore` awaits `provider.restore()` with no timeout, and Google's `restore()` awaits `_ensureInitialized()` + `attemptLightweightAuthentication`; if either never completes the source stays `connecting` ("Checking…") for good. Also, a restore that fails offline with cached events sets `connected` with no account, which the Calendars row also labels "Checking…". Home has only offline and location banners, no calendar banner. Whether the plugin hang comes from B1 or the B3 upgrade is checked in B7-3 and reported, but the timeout fixes both.
- **Decisions (PM, within Marcus's 2026-11-18 call; listed as Open items in the PR):** restore timeout 15 s per source, in `CalendarAccounts` (covers Google and Microsoft; Apple unchanged). A restore timeout → `needsReauth` (keeps the account if known), never `connected`. A `connected` source with no account label shows "Connected", not "Checking…". Home and Events: needs-sign-in is shown by the existing permission empty state on both ("Your Google sign-in expired." + "Sign in again" → connect; H-R31, `events_calendar_access_test`), because `activeCalendarAccessProvider` maps `needsReauth` to denied once the restore times out; a Home banner duplicated it (revised 2026-11-19 after H-R31 failed; **Marcus confirmed 2026-11-19: keep the empty state, no Home sign-in banner**). **Marcus confirmed 2026-11-19: the 15 s timeout and the silent retry on the next `restoreAll()` are fine.** `EventsSyncBanner`'s needs-reauth banner applies only while the account still reads connected. A failed load (`EventsSyncStatus.failed`) shows a Retry banner, not while the empty state shows. Offline stays first. Home leaves the skeleton once restore and load have resolved (or timed out).
- [x] **B7-1** Repro test plan: restore timeout → needs-sign-in; Calendars row text; Home banner + no endless skeleton; sign in again restores events · agent: test-designer · files: `.qa/B7/test-plan.md` · depends on: —
      Done: plan in `.qa/B7/test-plan.md` (not committed): B7-T1 restore hang → needsReauth then reconnect; B7-T2 Home needs-sign-in banner, no skeleton; B7-T3 Calendars row "Connected"/"Needs sign-in". Seam: `calendarRestoreTimeoutProvider` (Duration, 15 s). Retry banner and Events banner over budget
- [x] **B7-2** Write the failing repro tests from the plan · agent: test-writer · files: `test/data/calendars/accounts/`, `test/features/home/`, `test/features/settings/` · depends on: B7-1
      Done: B7-T1 (compile-red on missing seam), B7-T2 (no banner), B7-T3 (row reads "Checking…") all fail today; offline-priority assertion dropped (5daa1e6)
- [x] **B7-3** Fix: restore timeout → needsReauth in `CalendarAccounts`; Home loading/banner state for calendar failures · agent: logic-builder (opus, Home skeleton cause unclear) · files: `lib/data/calendars/accounts/calendar_accounts.dart`, `lib/features/home/providers/` · depends on: B7-2
      Done: `calendarRestoreTimeoutProvider` (15 s); restore deadline → needsReauth keeping the account; a later restoreAll silently retries a timed-out source (PM accepted); Home needed no change (needsReauth → no access, not loading). Cause: neither B1 nor B3; google_sign_in 7.2 restore/init never completing, device check open (a77366a)
- [x] **B7-4** Copy: Home calendar banner strings, "Connected" account label · agent: feature-builder (haiku) · files: `lib/l10n/app_en.arb` (+ generated) · depends on: B7-2
      Done: 5 keys (settingsAccountConnected, homeCalendarNeedsSignIn[Title], homeCalendarFailed[Title]); actions reuse calendarSignInAgain/eventsSyncRetry (1be8d96)
- [x] **B7-5** UI: Home calendar banner; Calendars row label fallback · agent: feature-builder · files: `lib/features/home/home_page.dart`, `lib/features/settings/pages/calendars_settings_page.dart` · depends on: B7-3, B7-4
      Done: Home banner offline → calendar (needs sign-in: "Sign in again" → `context.go` Calendars; denied/failed: Retry; adminConsent: none) → location; Calendars row "Connected" fallback. B7-T2 teardown timer is a test fix (053082f)
      B7-5b: dropped the duplicate Home sign-in banner and its 2 strings; Retry only for `failed`, hidden under the permission empty state (11f95e2); B7-T2 rewritten as the Retry case (aec09ee)
- [x] **B7-6** a11y check of the Home banner · agent: a11y-designer · files: `docs/design/b7-calendar-banner/a11y.md` · depends on: B7-5
      Done: PASS (code audit); LOW only: F-1 banner doesn't name the provider (product call), F-2 Retry result not announced, F-3 re-announce on remount (device pass) → PR Open items (c44915e)
      Redone after B7-5b for the shipped UI: PASS; F-1 gone with the sign-in banner; F-2, F-3 LOW remain (c26e7b8)
- [x] **B7-8** Docs drift from the release check: restore deadline in `calendar-sync.md` and `google.md` · agent: docs-writer · files: `docs/integrations/calendar-sync.md`, `docs/integrations/google.md` · depends on: B7-3
      Done: needsReauth row, restoreAll() rules, verify-on-device line (7fa1f56)
- [x] **B7-7** QA: tester, code-reviewer ∥ qa-reviewer, integration-verifier (release check: auth restore), final-reviewer · depends on: B7-6
      Progress: full suite pass at f0fb624 (5909 pass, 0 fail, 16 skip); H-R31 duplicate "Sign in again" fixed by B7-5b; code-reviewer APPROVE (2 nits → Open items); qa-reviewer APPROVE at ad1980e (unused import, Retry guard B7-T2b); integration-verifier: code/config/secrets PASS, docs drift → B7-8, then READY at 7fa1f56; final-reviewer NOT READY at e9215c9 (no CHANGELOG → B7-9 c06979f; stale a11y doc → redone c26e7b8; Events wording in Decisions corrected)

### B8: Nav pill labels show yellow double underlines (Beta 1)
- **Found (Marcus, 2026-11-18, TestFlight v0.3.1):** the Places/Home/Events labels in the floating pill have Flutter's yellow double underline, the debug style for `Text` with no `Material`/`DefaultTextStyle` ancestor. The pill looks off.
- **Flow (bug flow):** a failing widget test that the pill labels resolve the theme's label style (not the fallback with yellow `TextDecoration.underline`). Then the builder that owns the shell pill (`lib/features/shell/`) fixes it: wrap in `Material` (type transparency) or give it a `DefaultTextStyle` from the theme. Check whether B3 (Riverpod 3 / Flutter upgrade) moved the pill out of the `Scaffold` overlay. No design pass (bug fix; a11y-designer only if the look changes beyond removing the underline).
- **Acceptance:** no underline, labels match the R3 spec, the widget test passes.
- **Cause (PM, 2026-11-18):** `AppShell` (`lib/app/app_shell.dart`) stacks the pill as a sibling of the `Scaffold`, not inside it, so `NavPill` reads `DefaultTextStyle.of(context)` above any `Material` and gets the fallback (yellow double underline). The widget tests passed because the harness puts the pill in a `Scaffold`. Not a B3 regression: the pill sat outside the `Scaffold` since R3.
- **Fix decision:** `NavPill` bases its label style on `Theme.of(context).textTheme.bodyMedium` (what `Scaffold`'s `Material` provides, so sizes and measurement match what the tests and spec saw), then merges the existing caption size and weights. No look change beyond the underline, so no a11y pass.

**Subtasks**
- [x] **B8-1** Repro case plan (1 case) · agent: test-designer · files: `.qa/b8-nav-pill-text-style/test-plan.md` · depends on: —
      Done: planned B8-R1 (labels outside a Material render without the fallback underline); `.qa/` is git-ignored, not committed (—)
- [x] **B8-2** Write the failing repro test · agent: test-writer · files: `test/ui/nav_pill_test.dart` · depends on: B8-1
      Done: B8-R1 added; failed on `TextDecoration.underline` before the fix (3324b1e)
- [x] **B8-3** Fix the label base style · agent: component-builder · files: `lib/ui/nav_pill.dart` · depends on: B8-2
      Done: label base style from `textTheme.bodyMedium` instead of `DefaultTextStyle` (d0b6443)
- [x] **B8-4** analyze + full tests · agent: tester · depends on: B8-3
      Done: analyze clean; 5864 pass, 8 skip, 0 fail; B8-R1 passes (d0b6443)
- [x] **B8-5** code-reviewer ∥ qa-reviewer, then final-reviewer · depends on: B8-4
      Done: both APPROVE; final-reviewer NOT READY (no CHANGELOG entry), then READY at daa121c
- [x] **B8-6** CHANGELOG entry · agent: docs-writer · files: `CHANGELOG.md` · depends on: B8-5
      Done: `### Fixed` entry under `## [Unreleased]`; retest PASS, 5864 pass, 8 skip (daa121c)
- **Decided (Marcus, 2026-11-18, PR #57 review):** fold the coach-mark underline into B8 and fix it at the root. `CoachMarkHost` sits in the same shell `Stack` beside the `Scaffold`, outside any `Material`, so its title and hint get the same fallback style. Wrap the shell `Stack` in `lib/app/app_shell.dart` in a `DefaultTextStyle` from `Theme.of(context).textTheme.bodyMedium`. This covers the pill, the coach mark and any future sibling; inside the `Scaffold` nothing changes, because its `Material` sets its own style. The `NavPill` change stays as a guard. The separately queued coach-mark task is dropped (its ID clashed with B11 in PR #56).
- [x] **B8-7** Failing test: coach mark title and hint in the real shell render without the fallback underline (no `TextDecoration.underline`/double/yellow) and use the theme font family · agent: test-writer · files: `test/features/onboarding/coach_mark_rules_test.dart` · depends on: —
      Done: B8-R2 in the real shell; failed on `TextDecoration.underline` before the fix (5e7512a)
- [x] **B8-8** Wrap the shell `Stack` in `DefaultTextStyle(style: Theme.of(context).textTheme.bodyMedium ?? const TextStyle(), child: Stack(...))` · agent: feature-builder (haiku: one-widget wrap) · files: `lib/app/app_shell.dart` · depends on: B8-7
      Done: shell `Stack` wrapped in the theme `bodyMedium` `DefaultTextStyle` (a016a8c); changelog line covers the coach mark (9964c46)
- [x] **B8-9** analyze + full tests, code-reviewer ∥ qa-reviewer on the B8-7..B8-8 range, final-reviewer · depends on: B8-8
      Done: analyze clean; 5857 pass, 16 skip, 0 fail; B8-R1 and B8-R2 pass; code-reviewer and qa-reviewer APPROVE (a016a8c)

### B9: iOS: no leave-by or travel time on Home (Beta 1)
- **Found (Marcus, 2026-11-18, TestFlight v0.3.1, location on, Apple calendar, Driving):** the next-stop card shows "Starts at 12:30" with no "Leave by" and no ETA, even though the event has a location (SEB 2200).
- **Flow (bug flow, logic-builder on opus: cause unclear):** check the chain on a release build: location permission → current position → geocoding the event location (a room code like "SEB 2200" may not geocode: then this is expected and the card copy may need a hint, PRODUCT DECISION for Marcus) → `nmd/eta` MapKit channel → `CachingEtaEstimator`. Check whether B3's retry-off / pausing changes or the prod profile affect it. Repro test first for a code cause.
- **Acceptance:** an event with a geocodable address shows "Leave by" and the ETA on iPhone; the cause and any non-geocodable case are documented.
- **Diagnosis (PM, 2026-11-19, code read):** the wiring is intact (MapKit `nmd/eta` registered, `etaLiveOverrides()` in `liveOverrides()`, Home reads `etaReadingFor`); "Starts at" means the estimate was null. Causes:
  1. **Transient geocode failures are cached as a 1-hour miss (code bug).** `PlatformAddressGeocoder.coordinates` maps every error and its 3 s timeout to `null` (its contract: "never throws"), and `CachingEtaEstimator` caches a `null` point for `geocodeMissTtl` (1 h). A slow first CLGeocoder lookup on launch, no network, or Apple's geocode rate limit (the estimator starts every destination's geocode at once: Home, Events, reminder sync) hides the leave-by for an hour.
  2. **Non-geocodable locations (expected).** A room code such as "SEB 2200" has no CLGeocoder result, so there is no ETA. Copy hint: PRODUCT DECISION for Marcus.
  3. **Apple structured locations send only the place title.** `EventKitChannel.displayLocation` prefers `structuredLocation.title` over the full `location` text, so a Maps-picked place reaches the geocoder by name only. Carrying the coordinates needs a model and cache-schema change: follow-up, Marcus decides.
- **Decided (Marcus, 2026-11-19):** (a) a stop with no travel time gets a hint line on the Home hero (copy below); (b) Apple Maps-picked places (coordinates per event, cache-schema change) are a follow-up task, B14, after Beta 1.1.
- **Rules:** B9-R1 a geocode miss (null point) is remembered for 2 minutes, not 1 hour, so a transient failure recovers on the next read. B9-R2 at most one geocode runs at a time in `CachingEtaEstimator`; the rest wait in FIFO order and identical ones still share one lookup. B9-R3 the Home hero shows the hint "Add a street address for a leave-by time" (`homeNoEtaHint`, in the ETA row slot, also spoken) when the stop has no ETA, is not pending, has not started, and location is not denied (the Location-off banner covers that); otherwise no hint.

#### Subtasks
- [x] **B9-1** Failing-test plan for B9-R1, B9-R2 · agent: test-designer · files: `.qa/b9-leave-by/test-plan.md` · depends on: —
      Done: 3 cases; replaces the 1-hour miss test (e0dd6dc)
- [x] **B9-2** Write the failing tests · agent: test-writer · files: `test/data/eta/caching_eta_estimator_test.dart` · depends on: B9-1
      Done: 3 failing repro tests; 1-hour miss test replaced (a59cec1)
- [x] **B9-3** Fix: 2-minute miss TTL, serial geocodes; doc comment states the causes · agent: logic-builder · files: `lib/data/eta/caching_eta_estimator.dart` · depends on: B9-2
      Done: 2-minute geocode miss, one geocode at a time (FIFO), doc comment (fba5628)
- [x] **B9-7** Test plan for B9-R3 · agent: test-designer · files: `.qa/b9-leave-by/test-plan.md` · depends on: —
      Done: 4 widget cases on HomeHero (4926fbb)
- [x] **B9-8** Write the B9-R3 tests · agent: test-writer · files: `test/features/home/home_hero_no_eta_hint_test.dart` · depends on: B9-7
      Done: 4 failing B9-R3 tests (268afff)
- [x] **B9-9** Copy: `homeNoEtaHint` · agent: feature-builder (haiku: copy) · files: `lib/l10n/app_en.arb` (+ generated) · depends on: —
      Done: `homeNoEtaHint` + regenerated l10n (e7d5929)
- [x] **B9-10** Hint row in the hero and its hookup · agent: feature-builder · files: `lib/ui/hero_next_stop.dart`, `lib/features/home/widgets/home_hero.dart`, `lib/features/home/home_page.dart` · depends on: B9-8, B9-9
      Done: `HeroNextStop.stop(hint:)`, `HomeHero(locationOff:)`, HomePage wiring (ac52b32)
- [x] **B9-4** analyze + full tests · agent: tester · depends on: B9-3, B9-10
      Done: analyze clean; 5916 pass, 16 skip, 0 fail; B9-R1..R3 pass (044ad82)
- [x] **B9-5** Reviews · agent: code-reviewer ∥ qa-reviewer · depends on: B9-4
      Done: code-reviewer APPROVE (MED: serial geocodes up to 3 s each when slow; hint also shows for a transient null ETA → Open items; LOW home_page double watch: not applicable, other method); qa-reviewer APPROVE (optional: spinner assert in R3-3, startsAt == now boundary → Open items)
- [x] **B9-6** Merge gate · agent: final-reviewer · depends on: B9-5
      Done: NOT READY (CHANGELOG, tracked .qa plan) → fixed 8ad17af, 0e0d937; READY

### B14: Apple Maps-picked places get no ETA
- **Found (PM, 2026-11-19, during B9):** `EventKitChannel.displayLocation` sends `structuredLocation.title` (the place name) when present, so a place picked from Maps reaches the geocoder by name only, and some real addresses get no ETA. Queued by Marcus after Beta 1.1.
- **Flow:** integration-style change: EventKit channel sends `structuredLocation.geoLocation` (and the full `location` text); `CalendarEvent` gets optional coordinates; drift cache column + migration; the ETA destination uses the coordinates when present (`CachingEtaEstimator` already takes a "lat, lng" text as is). Needs Marcus's OK on the schema change.
- **Acceptance:** an Apple event whose place was picked from Maps shows a leave-by on iPhone; the display still shows the place name; migration tested.
- **Decided (Marcus, 2026-11-19):** start B14 now (before BT4); schema change approved; plan `docs/integrations/apple-structured-location-plan.md` APPROVED. `CalendarEvent` gains optional `latitude`/`longitude` and an `etaDestination` getter ("lat, lng" when both set, else the trimmed location); drift `cached_events` v11 → v12. ETA for Events, Home and leave-by reminders uses `etaDestination`; displays, notification body and directions keep `location`. Siri/CarPlay and directions stay on the text (PR Open item).

#### Subtasks
- [x] **B14-1** Repro test plan: channel coordinates → `etaDestination`; cache round-trip + v11 → v12 migration; ETA call sites use coordinates; editing location drops them · agent: test-designer · files: `.qa/B14/test-plan.md` · depends on: —
      Done: plan in `.qa/B14/test-plan.md` (not committed): T1 provider mapping/`etaDestination`, T2 cache round-trip, T3 v11 → v12 migration, T4 Home ETA destination, T5 reminder destination + body, T6 editor clears coordinates; T7 Events `etaMinutes` added by PM. Edit path is `event_editor_sheet.dart` (—)
- [x] **B14-2** Write the failing repro tests from the plan · agent: test-writer · files: `test/data/calendars/apple/`, `test/data/db/`, `test/features/` · depends on: B14-1
      Done: T1–T7 written, red (compile) before the fix; current-schema assertions bumped to 12 (ee7f44e, 1522062, 2c4cdb6)
- [x] **B14-3** Channel + model: send valid `structuredLocation.geoLocation` coordinates; `EventKitEvent`/`CalendarEvent` lat/lng + `etaDestination` · agent: api-integrator · files: `ios/Runner/EventKitChannel.swift`, `lib/data/calendars/apple/models/eventkit_models.dart`, `lib/data/calendars/apple/apple_calendar_provider.dart`, `lib/data/events/models/calendar_event.dart` · depends on: B14-2
      Done: channel sends valid non-0,0 `geoLocation` as `latitude`/`longitude`; DTO + `CalendarEvent` coords and `etaDestination`; saved copy takes coords from the returned DTO; T1 green, Swift not compiled yet (297ad8f)
- [x] **B14-4** Cache: `cached_events` lat/lng columns, schema v12 migration, cache read/write · agent: api-integrator · files: `lib/data/db/calendar_cache_tables.dart`, `lib/data/db/app_database.dart`, `lib/data/calendars/calendar_cache.dart` · depends on: B14-3
      Done: `cached_events.latitude/longitude` (appended after `fetched_at`, so upgraded and fresh tables match), schema v12 step guarded by a `cached_events` existence check for hand-built test fixtures; db + cache tests green (f77b801)
- [x] **B14-5** ETA call sites use `etaDestination`; editing location clears coordinates · agent: logic-builder · files: `lib/features/events/providers/events_provider.dart`, `lib/features/home/providers/home_stops_provider.dart`, `lib/data/reminders/reminder_sync.dart`, `lib/features/events/widgets/event_editor_sheet.dart` (save path only) · depends on: B14-3
      Done: Events `etaMinutes`, Home stops and reminder `_estimate` use `etaDestination`; editor save clears coords when the trimmed location text changes; T4–T7 green (a844f7f)
- [x] **B14-6** Record coordinates in the living doc · agent: docs-writer · files: `docs/integrations/apple-calendar.md` · depends on: B14-4, B14-5
      Done: event map fields + "Structured locations (B14)" section (17c6f86)

### R11: Settings polish (Beta 1 feedback)
- **Found (Marcus, 2026-11-18):** the Settings root looks off in contrast (colored icon tiles, grey value previews on dark), and he isn't sure about the value previews ("Driving", "On, 10 min", "Apple", "No groups", "Off", "Earth"). He also wants a Disconnect for the SSO calendar connections (Google, Microsoft) on iOS in general, not only as a workaround.
- **Decided (Marcus, 2026-11-18):** let the design pass decide the previews (present options, he picks). Use color-designer (with the `color-expert` and `better-colors` skills) for contrast.
- **Flow:** change to existing screens → ui-layout-engineer → type ∥ color-designer → a11y-designer → design-reviewer → app-bridge feasibility (canvas-designer applies every FIGMA CHANGE; DECISION NEEDED on previews goes to Marcus) → builders → QA → final-reviewer. Disconnect reuses the existing `calendarDisconnect*` strings and the disconnect flow if one exists. Runs after B7, which changes the Calendars provider states.
- **Acceptance:** measured contrast passes WCAG AA for every text and icon on the Settings root; Marcus's chosen preview treatment is built; Google and Microsoft can be disconnected from Settings → Calendars on iOS with a confirmation; tests pass.
- **Decided (Marcus, 2026-11-19, from R11-1 PD-2/PD-3):** Disconnect shows for Google/Microsoft in every state except Not connected, including `connecting` (it cancels the pending sign-in). While disconnecting: busy button, no repeat taps, 15 s deadline; local tokens and cached events are always cleared, and a remote sign-out failure is ignored silently. No deadline on interactive `connect()`. Disconnecting the active source switches it to the platform default (Apple on iOS); without Apple permission the existing permission state shows and no OS prompt fires by itself. PD-1 (which previews) is the design pass's options → Marcus picks.
- **Decided (Marcus, 2026-11-19, PD-1):** option **C**, titles only: no row value previews; a value with a warning glyph appears only when a row needs attention. Calendars: "Needs sign-in" / "Not connected" (and "Checking…" while restoring). Reminders: warns ("Notifications off") when reminders are on but OS notifications are denied.
- **PM calls (2026-11-19):** row radius uses the code token `AppRadius.md` (12), not Figma's literal 14; no new radius/space Figma variables in R11 (file-wide gap, not this task). Android: disconnecting Google with no other source leaves Calendars "Not connected" (Android is not a release target yet). The disconnect sheet keeps its copy while `connecting`.
- **Decided (Marcus, 2026-11-19, from R11-9 review):** the confirmation sheet says Disconnect (title "Disconnect {provider}?", confirm "Disconnect"; reuse `calendarDisconnectConfirm*`), one verb through the flow. Fallback after disconnecting the active source: another connected account first, else Apple (replaces "always Apple"); the sheet body says which source it switches to.
- **Design folder:** `docs/design/r11-settings-polish/`. Figma: v2 Settings root `132:879` and the Calendars page frames (page `114:2`); canvas-designer works on copies in a new R11 section, never the D1 exploration mocks.
- **Note (PM, 2026-11-19):** `calendars_settings_page.dart` already lists a Disconnect button for Google/Microsoft when the account is `connected` or `needsReauth` (V-SET-9). Before B7 a stuck restore stayed `connecting`, which hid it. R11-1 confirms what is still missing on iOS after B7; the build subtask for Disconnect shrinks or drops accordingly.

- [x] **R11-1** Context: Settings root rows, value previews and their sources; Calendars Disconnect reachability per connection state on iOS after B7 · agent: app-bridge (context + answer) · files: `docs/design/r11-settings-polish/context.md` · depends on: —
      Done: context.md: Disconnect shows for connected/needsReauth on iOS; gaps G1 (hidden while connecting, no sign-in deadline), G2 (no disconnect progress/guard), G3 (root still names the disconnected source), G4 (silent cache-clear failure); badge fills fail on dark (3.1–4.1:1) (11ead18)
- [x] **R11-2** Layout: 2–3 value-preview options (DECISION NEEDED), Disconnect placement, behavior rules · agent: ui-layout-engineer · files: `docs/design/r11-settings-polish/spec.md` · depends on: R11-1
      Done: spec.md: preview options A (all, fixed) / B (Reminders, Calendars, Assisted Care; recommended) / C (titles only, Calendars when unhealthy); per-row cards as in Figma `132:879` (code drift); Disconnect states; rules R11-R1…R11-R24 (613db19)
- [x] **R11-3** Figma: R11 section, apply R11-2's FIGMA CHANGEs, preview decision storyboard · agent: canvas-designer · files: Figma `114:2`, `docs/design/r11-settings-polish/flow.md` · depends on: R11-2
      Done: section `188:8677` (18 copies), PD-1 storyboard `188:10780`; Figma has no radius/space variables, row radius literal 14 (a561774)
- [x] **R11-4** Marcus picks the preview treatment; canvas-designer finalizes · agent: PM → canvas-designer · depends on: R11-3
      Done: Marcus chose C; spec finalized (26 rules, d2090ac); Figma targets `188:8848`, `192:9731`, `188:8933`, `188:9186`, `192:9831`, strip `188:9874`; A/B marked rejected (3af65ef)
- [x] **R11-5** Type for the chosen rows · agent: type-designer · files: `docs/design/r11-settings-polish/type.md` · depends on: R11-4
      Done: type.md: new `AppTextStyles.rowValue` (15/400) and `attentionValue` (15/500); titles `rowTitle` 600; 10 FIGMA CHANGEs. PM: C1 row titles 600 (code wins; component `121:272` follows, v2 frames too); R11-R11 half-width cap is a build item for R11-10 (8e18fff)
- [x] **R11-6** Color and measured contrast (light/dark, all 4 schemes) for the Settings root · agent: color-designer (`color-expert`, `better-colors`) · files: `docs/design/r11-settings-polish/tokens.md` · depends on: R11-4
      Done: tokens.md: 7 badge fills lifted in dark mode only; attention uses `warning`; worst after: text 4.52:1, glyph 4.15:1, tile-on-card 3.70:1, all pass in 4 schemes × light/dark; 12 FIGMA CHANGEs (ba403a7)
- [x] **R11-7** Figma: apply R11-5 then R11-6 FIGMA CHANGEs · agent: canvas-designer · depends on: R11-5, R11-6
      Done: 22/22 type + color changes applied (all 8 Theme modes; row titles 600 also update v2 root frames), then two slips fixed: Calendars content frame hugs, 1.3x busy label 22 (db63719, 7c1adbd)
- [x] **R11-8** a11y audit · agent: a11y-designer · files: `docs/design/r11-settings-polish/a11y.md` · depends on: R11-7
      Done: PASS with required changes (2 HIGH: focus after disconnect, silent busy swap; 4 MEDIUM; 3 LOW); 5 strings incl. `settingsSourceDisconnectedFallback`; contrast spot-check passes; 5 FIGMA CHANGEs; REQUEST ui-layout-engineer (button order, fallback/focus in spec, stack rule) (acf326c)
- [x] **R11-9** Design review · agent: design-reviewer · files: `docs/design/r11-settings-polish/review.md` · depends on: R11-8
      Done: APPROVE, 0 HIGH / 5 MEDIUM / 6 LOW; contrast recomputed, all pass; hue overlap accepted LOW with conditions (1be17bf)
- [x] **R11-10** Feasibility (files, tokens, strings, Disconnect gap) · agent: app-bridge · files: `docs/design/r11-settings-polish/feasibility.md` · depends on: R11-9
      Done: feasibility.md: 2 NEEDS API CHANGE (N1 disconnect contract, N2 Microsoft signOut skips local clear), 2 CONFLICT; pending sign-in can't be cancelled by the SDKs → ignore late result; build split S1–S9 (8aba56e). PM: C1 row semantics follow a11y.md (separate label and value), spec R11-R12 to align; C2 `settingsSourceDisconnected` is a new key; data-layer plan `docs/integrations/calendar-disconnect-plan.md` for Marcus's approval
- [x] **R11-11** Rule test plan from spec R11-R1…R33 + a11y.md + feasibility contract · agent: test-designer · files: `.qa/R11/test-plan.md` · depends on: R11-10
      Done: 41 cases (25 rule tests, 5 row/theme, 11 data owned by R11-12); contract keys/names fixed (`source-row-<source>`, `disconnect-<source>`, `setting-row-card`, `setting-row-attention-glyph`, `calendarDisconnectControllerProvider`, `rootAttentionProvider`, `disconnectFallback`, `DisconnectOutcome`) (2f4b336)
- [x] **R11-12** S1 data layer per APPROVED `docs/integrations/calendar-disconnect-plan.md` (N1, N2) · agent: api-integrator · files: `lib/data/calendars/accounts/calendar_accounts.dart`, `lib/data/calendars/microsoft/microsoft_calendar_provider.dart`, `lib/data/calendars/google/google_auth.dart`, `test/data/calendars/accounts/calendar_accounts_test.dart` · depends on: R11-10
      Done: N1/N2: 15 s deadline provider, always-local-clear, completer-backed connect (`AppFailure.cancelled`), Microsoft `_clearSession` in `finally`; user-disconnect marker in the cache owner table so `restoreAll` skips a disconnected Google/Microsoft source until an interactive connect (no schema change; readers only in `calendar_accounts.dart`); 573 data tests pass (641b043, 92f36fa)
- [x] **R11-13** S2 tokens: dark badges, `rowValue`, `attentionValue`, large-scale line height · agent: feature-builder (haiku) · files: `lib/theme/app_palette.dart`, `lib/theme/app_theme.dart`, `test/theme/app_palette_v2_test.dart` · depends on: R11-10
      Done: 7 dark badge fills (all 4 schemes), `AppTextStyles.rowValue`/`attentionValue`; §9 large-scale height moves to R11-16 (widget-level `TextScaler`) (0991d24)
- [x] **R11-14** S3 strings: new keys, dead keys removed · agent: feature-builder (haiku) · files: `lib/l10n/app_en.arb` (+ generated), `CHANGELOG.md` · depends on: R11-10
      Done: 6 keys added; dead keys kept until R11-20/21 (`settingsRemoveAccount*`, `settingsRemindersValueOn`, `settingsGroupsCount`, `settingsValueOn/Off`, `calendarDisconnectFailed`) (9e8cbb5)
- [x] **R11-15** Figma: re-review N1 focus ring, N2 fallback sheet overflow, feasibility §9 bridge notes · agent: canvas-designer · files: Figma `188:8677`, `docs/design/r11-settings-polish/flow.md` · depends on: R11-10
      Done: focus variants get the inner `color/text/primary` ring and bound outer stroke; fallback sheet Cancel visible; 8 bridge-note frames (c0ee6ed)
- [x] **R11-16** S4 `SettingRow` card + fit test + attention, `AppRadioRow` focus ring/node · agent: component-builder · files: `lib/ui/setting_row.dart`, `lib/ui/app_radio_row.dart`, `lib/features/places/widgets/place_editor_sheet.dart` (+ row tests/goldens) · depends on: R11-13
      Done: `SettingRow(attention: bool, card: true)` with card, fit test, glyph semantics; `AppTextStyles.rowLineHeight(TextScaler)`; `AppRadioRow`/`AppChoiceRowBase` `focusNode` + double focus ring; place editor `card: false`; test/ui + test/theme pass; row/surface goldens to regenerate on Linux (faee334)
- [x] **R11-17** S5 Disconnect busy button + Disconnect sheet · agent: component-builder · files: `lib/features/settings/widgets/disconnect_account_button.dart` (new), `lib/features/settings/widgets/disconnect_calendar_account_sheet.dart` (renamed) · depends on: R11-14
      Done: `DisconnectAccountButton(source, busy, onPressed)`, `showDisconnectCalendarAccountSheet(sourceName, fallbackName)` (renamed from the remove sheet); 13 tests pass (a60f2e1)
- [x] **R11-18** S6 root attention provider, disconnect controller, fallback function · agent: logic-builder · files: `lib/features/settings/providers/root_attention_provider.dart`, `lib/features/settings/providers/calendar_disconnect_controller.dart`, `lib/features/settings/models/calendar_fallback.dart` (+ tests) · depends on: R11-12
      Done: `disconnectFallback`, `calendarDisconnectControllerProvider` (`run` → `DisconnectOutcome?`), `rootAttentionProvider` (`CalendarAttention`, reminders flag); 37 tests pass; old-contract settings tests fail as expected until R11-19 (caa9447)
- [x] **R11-19** Write the planned rule tests (fail until R11-20/21) · agent: test-writer · files: `test/features/settings/settings_r11_rules_test.dart` + updates named in the plan · depends on: R11-11, R11-16, R11-17, R11-18
      Done: existing tests updated per plan §5 (a9feba0); 25 rule-test blocks, 23 fail until the pages are rebuilt; fake accounts follow the new disconnect; gaps for qa-reviewer: R11-R11 long-title/Default cases, R11-R24 line heights, R18 via cache not eventsProvider, R21 via provider not root row (6640647)
- [x] **R11-20** S7a Settings root: previews out, attention in · agent: wiring-builder · files: `lib/features/settings/settings_page.dart` · depends on: R11-19
      Done: root rows are `SettingRow(card: true)`, Calendars/Reminders values from `rootAttentionProvider`, previews removed; dead arb keys kept until R11-R7 test stops referencing them; root rule tests fail on test helpers (semantics handle, glyph findsOne) and the fit measurement (96 vs 76), routed after R11-21 (1471242)
- [x] **R11-21** S7b Calendars page: Accounts section, order, banner, focus, announcements · agent: feature-builder · files: `lib/features/settings/pages/calendars_settings_page.dart` · depends on: R11-19
      Done: Accounts section (Manage, Disconnect Google, Microsoft), sheet with fallback, busy from controller, focus + announcements, Apple not-asked banner, no error toast; tapping `disconnect-<source>` misses because the button's root `Align` is full width → fix round (5f45a6a)
- [x] **R11-21a** Fix round: `DisconnectAccountButton` key on the tappable button; `SettingRow` fit measurement (96 vs 76) · agent: component-builder · files: `lib/features/settings/widgets/disconnect_account_button.dart`, `lib/ui/setting_row.dart` · depends on: R11-21
      Done: button's keyed root shrink-wraps the button; fit check correct, R11-R11 alignment test measured the text instead of glyph+text (TEST DISPUTE, PM sided with widget, routed to R11-21b) (6576165)
- [x] **R11-21b** Fix round: test helpers (semantics handle, glyph finder, R11-R7 old keys), old preview/toast tests per plan §5 · agent: test-writer · files: `test/features/settings/` · depends on: R11-21
      Done: helpers, scoping, old expectations, alignment, references to removed strings, unused import (d124ca5, 0f2c417, 29c9510)
      Progress: helpers, scoping, old expectations, R11-R11 alignment fixed (d124ca5, 0f2c417); ~8 disconnect-flow rule tests still fail → R11-21d
- [x] **R11-21d** Fix round: remaining Calendars disconnect-flow rule failures (R11-R11, R15/28, R22, R23/30, R24, R27, R29, R32); app fixes or TEST DISPUTE · agent: feature-builder (sonnet, high) · files: `lib/features/settings/pages/calendars_settings_page.dart` · depends on: R11-21b
      Done: no page change needed; all 8 remaining failures are TEST DISPUTEs (short settle pump, wrong route, uppercase label text, unscrolled lazy list, wrong fallback expectation, banner text vs button size); PM sided with the page → R11-21e (no commit)
- [x] **R11-21e** Fix round: rule-test disputes from R11-21d · agent: test-writer · files: `test/features/settings/settings_r11_rules_test.dart` · depends on: R11-21d
      Done: settle pumps, route, section label, scrolling, R29 fallback expectation, R32 measures the button (dc507a9)
- [x] **R11-21f** "Default for new events" disabled whenever Apple is active without full access · agent: feature-builder · files: `lib/features/settings/pages/calendars_settings_page.dart` · depends on: R11-21e
      Done: row enabled only with candidates and full Apple access (363db8d)
- [x] **R11-21g** Last rule-test fixes (R22 Allow tap, R24 scroll, R32 Apple full-access fixture) · agent: test-writer · files: `test/features/settings/settings_r11_rules_test.dart` · depends on: R11-21e
      Done: R22 tap and R24 taps fixed (482d3e8); remaining: R22 asserts the wrong call (→ R11-21i), R24 Disconnect label height at 2.0 is an app bug (→ R11-21h), R32 Apple label (→ R11-21i). PM: the Apple row shows the account label "iCloud" with full access, like Google/Microsoft show their account, instead of the spec's generic "Connected"
- [x] **R11-21h** Disconnect label line height 1.4 at scale ≥ 2.0 · agent: component-builder · files: `lib/features/settings/widgets/disconnect_account_button.dart` · depends on: R11-21g
      Done: Disconnect label uses `rowLineHeight` in idle and busy; button tests pass (82e1d08)
- [x] **R11-21i** Rule tests R22 (Allow calls `connect(apple)`), R32 ("iCloud") · agent: test-writer · files: `test/features/settings/settings_r11_rules_test.dart`, `test/support/` · depends on: R11-21g
      Done: R22 asserts `connect(apple)` with no prompt before the tap, R32 asserts "iCloud"; settings folder 356 pass, 0 fail (5f3cfec)
- [x] **R11-21c** Remove dead arb keys · agent: feature-builder (haiku) · files: `lib/l10n/app_en.arb` (+ generated) · depends on: R11-21b
      Done: 8 unused strings removed, localizations regenerated, analyze clean (131c08a)
- [x] **R11-22a** Review fixes, data: restore/connect/disconnect races (marker check vs connect, marker clear on connect, connect during signOut) + verifier: tests where the plugin keeps its session so only the marker stops the revival (Google, Microsoft), Microsoft failed signOut then `restoreAll` · agent: api-integrator (high) · files: `lib/data/calendars/accounts/calendar_accounts.dart`, `test/data/calendars/accounts/calendar_accounts_test.dart` · depends on: R11-21c
      Done: per-source disconnect guard (connect waits, overlapping disconnects share a run), restore skips during a disconnect, late sign-out after the deadline re-checks the newer session, marker replaced by `nmd:unknown-owner` when reconcile fails after a connect; marker tests where the plugin keeps its session (Google, Microsoft); 583 data tests pass (86fe9ec)
- [x] **R11-22b** Review fix: controller applies the fallback only if the active source is unchanged · agent: logic-builder · files: `lib/features/settings/providers/calendar_disconnect_controller.dart` (+ test) · depends on: R11-21c
      Done: fallback applied only if the source is still active after the await; 27 controller/attention tests pass (5ab5da1)
- [x] **R11-22c** Review fix: Calendars rows keep separate label/value semantics (drop `_RootStyleRow` merge), redundant `card: true` · agent: feature-builder (sonnet) · files: `lib/features/settings/pages/calendars_settings_page.dart`, `lib/features/settings/settings_page.dart`, `lib/l10n/app_en.arb` · depends on: R11-21c
      Done: "Choose calendars" is a plain `SettingRow`; "Default for new events" adds only a hint; `_RootStyleRow` and `settingsRowSemanticLabel` removed; 4 old merged-label tests → R11-22d (114cbf1)
- [x] **R11-22d** Review fixes, tests: Microsoft signOut clears session (plan D8), fake disconnect outcomes match the real contract, long-title case · agent: test-writer · files: `test/data/calendars/microsoft/microsoft_calendar_provider_test.dart`, `test/support/calendar_test_overrides.dart`, `test/features/settings/settings_r11_rules_test.dart` · depends on: R11-21c
      Done: Microsoft D8, fake disconnect limited to Ok/Err(storage), long-title case, groups root test, label/value asserts (56dbbbc); the disabled-row hint test found an app bug → R11-22f
- [x] **R11-22f** Disabled row hint on the row's own semantics node (`SettingRow.hint`) · agent: feature-builder (sonnet) · files: `lib/ui/setting_row.dart`, `lib/features/settings/pages/calendars_settings_page.dart` · depends on: R11-22c
      Done: `SettingRow.hint` on the row's own node; A11Y-SET-7 and V-SET-10 pass (c554c51)
- [x] **R11-22e** Docs drift: disconnect semantics, user-disconnect marker, late-result drop, best-effort sign-out, Microsoft disconnect location, GIDServerClientID · agent: docs-writer · files: `docs/integrations/calendar-sync.md`, `google.md`, `microsoft.md` · depends on: R11-22a
      Done: calendar-sync.md, google.md, microsoft.md match the disconnect semantics, marker, guard and best-effort sign-out (8d22b18)
- [x] **R11-22** QA: tester, code-reviewer ∥ qa-reviewer, integration-verifier (plan checklist), final-reviewer · depends on: R11-20, R11-21
      Progress: after the B9 merge, full suite 6013 pass / 0 fail / 16 skip, analyze clean, gen-l10n no diff, debug iOS build ok at ee63871 (earlier 6007/0/16 at 86e0fce); debug iOS build ok at ff8d121; code-reviewer APPROVE ×2 (re-review), qa-reviewer APPROVE (re-review), integration-verifier READY (device smoke UNVERIFIED); open notes: late sign-out window during connect reconcile (NIT), `PluginGoogleAuth.signOut` has no direct test, row/surface goldens need Linux regeneration. Marcus: leave the stale goldens as a PR open item (no Linux regeneration in R11)

## Log

| Date | Task | Event | PR |
|---|---|---|---|
| 2026-11-15 | M1 | Started; decisions recorded | |
| 2026-11-15 | M1 | Ready for review (code-reviewer APPROVE, integration-verifier READY; static only) | |
| 2026-11-15 | M1 | Merged (PR #4); set DONE | https://github.com/mfan88/nmd/pull/4 |
| 2026-11-15 | M2 | Started; convention decisions recorded | |
| 2026-11-15 | M2 | Ready for review (code-reviewer APPROVE on every diff; 210 tests, 0 skips); Events MIGRATED | |
| 2026-11-15 | M2 | Merged (PR #9); set DONE | https://github.com/mfan88/nmd/pull/9 |
| 2026-11-15 | M3 | Started; HTTP/Errors/Repositories/Persistence decided | |
| 2026-11-15 | M3 | Ready for review (code-reviewer APPROVE on both diffs + re-reviews, integration-verifier READY; 636 tests, 19 a11y skips); Groups MIGRATED | |
| 2026-11-15 | M3 | PR review: Day sheet removed, 48 dp targets, server contract fixed (api-structure), owner-only members; code-reviewer APPROVE; 676 tests, 6 a11y skips | https://github.com/mfan88/nmd/pull/11 |
| 2026-11-15 | M3 | Merged (PR #11); set DONE | https://github.com/mfan88/nmd/pull/11 |
| 2026-11-15 | M4 | Started; leave-by, Maps, Route all, event selection decided | |
| 2026-11-15 | M4 | Ready for review (code-reviewer APPROVE on both diffs + re-review, integration-verifier READY; 778 tests, 9 skips); Home MIGRATED | |
| 2026-11-15 | M4 | Merged (PR #12); set DONE | https://github.com/mfan88/nmd/pull/12 |
| 2026-11-15 | M5 | Started; tokens location, literals policy, l10n decided | |
| 2026-11-15 | M5 | Ready for review (code-reviewer APPROVE; 790 tests, 9 skips); theme MIGRATED | |
| 2026-11-15 | M5 | Merged (PR #13); set DONE | https://github.com/mfan88/nmd/pull/13 |
| 2026-11-15 | M6 | Started; Go, persistence (drift), groups, Google Places decided | |
| 2026-11-15 | M6 | Ready for review (code-reviewer APPROVE on data + features + re-review, integration-verifier READY; 1193 tests, 9 skips); Places MIGRATED | |
| 2026-11-15 | M6 | Merged (PR #15); set DONE | https://github.com/mfan88/nmd/pull/15 |
| 2026-11-15 | M7 | Started; onboarding default, debug gating, Maps picker, persistence, permissions decided | |
| 2026-11-15 | M7 | Ready for review (code-reviewer APPROVE on data + features + re-review, integration-verifier READY; 1419 tests, 9 skips); Settings/onboarding MIGRATED | |
| 2026-11-15 | M7 | Merged (PR #16); set DONE | https://github.com/mfan88/nmd/pull/16 |
| 2026-11-15 | M8 | Started; Later Today, Quick Places, assisted-group selector decided | |
| 2026-11-15 | M8 | Ready for review (code-reviewer APPROVE; 1543 tests, 9 skips); Assisted Care MIGRATED | |
| 2026-11-15 | M8 | Merged (PR #17); set DONE | https://github.com/mfan88/nmd/pull/17 |
| 2026-11-15 | C1 | Calendar integration merged (PR #18); set DONE | https://github.com/mfan88/nmd/pull/18 |
| 2026-11-15 | M9–M15 | Added with subtasks; tasks.md moved to docs/ | |
| 2026-11-15 | M9 | Started; iOS 18+ only decided | |
| 2026-11-15 | M9 | Ready for review (code-reviewer APPROVE x2, integration-verifier READY) | |
| 2026-11-15 | M9 | Merged (PR #20); set DONE | https://github.com/mfan88/nmd/pull/20 |
| 2026-11-15 | M10 | Started; Assisted Care, 3 stops, Google Maps hand-off decided | |
| 2026-11-16 | M10 | Ready for review (code-reviewer APPROVE, integration-verifier READY) | |
| 2026-11-16 | M10 | Merged (PR #21); set DONE | https://github.com/mfan88/nmd/pull/21 |
| 2026-11-16 | M11 | Started; dependencies, debug SHA-256 decided | |
| 2026-11-16 | M11 | Ready for review (code-reviewer APPROVE x2 + re-review, integration-verifier READY; iOS build unverified) | |
| 2026-11-16 | M12 | Started; default off, flutter_tts, CarPlay speaks + Siri full sentence | |
| 2026-11-16 | M12 | Ready for review (code-reviewer APPROVE after fixes) | |
| 2026-11-16 | M11 | Merged (PR #22); set DONE | https://github.com/mfan88/nmd/pull/22 |
| 2026-11-16 | M12 | Merged (PR #24); set DONE | https://github.com/mfan88/nmd/pull/24 |
| 2026-11-16 | M13 | Started; geolocator, proxy at /api/nmd/eta + X-Device-Id, location prompt in onboarding decided | |
| 2026-11-16 | M13 | Ready for review (code-reviewer APPROVE x2 + re-review, integration-verifier READY; 3187 tests, 10 skips); ETA engine MIGRATED; proxy not yet deployed | |
| 2026-11-16 | M13 | Merged (PR #25); set DONE | https://github.com/mfan88/nmd/pull/25 |
| 2026-11-16 | M14 | Started; lead times 5/10/15/20/30, toggle is master switch, prompt on toggle-on, 4 deps approved | |
| 2026-11-16 | M14 | Ready for review (code-reviewer APPROVE x2 after fixes, integration-verifier READY; 3451 tests, 10 skips; not tested on device) | |
| 2026-11-16 | M14 | Merged (PR #26); set DONE | https://github.com/mfan88/nmd/pull/26 |
| 2026-11-16 | M15 | Started; no open decisions | |
| 2026-11-16 | M15 | Ready for review (code-reviewer APPROVE + re-review, integration-verifier READY; 3481 tests, 9 skips) | |
| 2026-11-16 | M15 | Merged (PR #27); set DONE | https://github.com/mfan88/nmd/pull/27 |
| 2026-11-16 | D1 | Started; no-bar nav (3 options), Earth + 3 selectable themes, logo refine + new, connected Mobbin | |
| 2026-11-16 | D1 | Decisions: auto-hiding pill Places/Home/Events, gear to Settings, pinned place pills, Earth + Forest/Coast/Dusk, colour calls accepted, logo F1 | |
| 2026-11-16 | D1 | v2 confirmed by Marcus; split into R0–R10; review answers recorded (no all-day, Save disabled until titled, delete-group fallback, roles shown) | |
| 2026-11-16 | R1 | Started, stacked on `feature/redesign-storyboard` (approved by Marcus); runs in parallel with R0; added R1-6 (white-on-`primaryFill` call sites) | |
| 2026-11-16 | R1 | Ready for review (code-reviewer APPROVE; analyze clean; 3829 tests, 9 skips); PR against `feature/redesign-storyboard` | |
| 2026-11-17 | R2 | Started from main (R1 merged in #30); no open decisions; component scope and deferrals recorded in R2 | |
| 2026-11-17 | R2 | Ready for review: Phosphor fonts vendored (package doesn't compile on 3.47), 33 widgets in `lib/ui/`, R0 a11y audit applied; code-reviewer APPROVE; analyze clean; all tests pass | |
| 2026-11-16 | R0 | Started on `feature/redesign-storyboard` (stacked on unmerged D1 PR #28 at Marcus's request); runs locally because it needs Figma | |
| 2026-11-16 | R0 | R0-1 feasibility done; PD-1..PD-13 decided (go_router, accept recommendations, package_info_plus + real logos) | |
| 2026-11-16 | R0 | a11y audit BLOCK (3 vetoes, fixes accepted); PD-A1/A2 decided; privacy URL; F1 SVG + build_assets plan | |
| 2026-11-16 | R0 | Ready for review: feasibility, spec (199 rules), a11y audit (vetoes resolved), 31 Figma fixes, F1 SVGs, app-map refresh | |
| 2026-11-16 | D1 | Merged (PR #28); set DONE | https://github.com/mfan88/nmd/pull/28 |
| 2026-11-16 | R1 | Merged (PR #29 into storyboard, #30 into main); set DONE | https://github.com/mfan88/nmd/pull/30 |
| 2026-11-17 | R0 | Merged (PR #32); set DONE | https://github.com/mfan88/nmd/pull/32 |
| 2026-11-17 | R2 | Review fix: goldens compared on Linux only; merged main (R0) | |
| 2026-11-16 | R2 | Merged (PR #33); set DONE | https://github.com/mfan88/nmd/pull/33 |
| 2026-11-16 | R3 | Started; coach mark moved to R9, `alwaysShowNavigation` + temp row in R3 (schema v7), entry-route scope decided | |
| 2026-11-16 | B1 | Queued after R10 at Marcus's request (slow Google connect, build 414) | |
| 2026-11-17 | R3 | Ready for review: go_router shell, auto-hiding NavPill, alwaysShowNavigation (schema v7); verifier READY; reviews APPROVE; 4733 tests pass | |
| 2026-11-17 | R3 | Merged (PR #34); set DONE | https://github.com/mfan88/nmd/pull/34 |
| 2026-11-17 | R5 | Started from main; one pin table for private + shared pins (schema v8), strings first, R4 API (`pinnedPlacesProvider`, `PlacesActions.pin/unpin`) | |
| 2026-11-17 | R5 | Ready for review: shared pin table (schema v8), v2 list + editor + sheets; reviews APPROVE; 4875 tests pass | |
| 2026-11-17 | R4 | Started in parallel with R5 (Marcus); depends on R3 only; R4-2 pinned pills split to a follow-up after R5 | |
| 2026-11-17 | R4-2 | Queued: pinned pills + "+ Pin", depends on R4 and R5 (needs R5-1 place model) | |
| 2026-11-17 | R4 | Ready for review: Home v2 header, hero (leave-by, ETA tri-state), Later today, skeleton, banners, AppScrollReveal; reviews APPROVE; analyze clean; 4890 tests pass, 12 skips | |
| 2026-11-17 | R5 | Pin-safety fixes after PM review (positive evidence, 24 h two-miss rule); merged (PR #36); set DONE | https://github.com/mfan88/nmd/pull/36 |
| 2026-11-17 | R4 | Main (R5) merged in; R4-2 folded back into this PR at Marcus's request, with the three PM-review fixes | |
| 2026-11-17 | R4 | Ready for review again: R4-2 pinned pills + PM-review fixes on top of main (R5); reviews APPROVE; 5097 tests pass | |
| 2026-11-17 | R4 | Merged (PR #35); set DONE | https://github.com/mfan88/nmd/pull/35 |
| 2026-11-17 | R6 | Started overnight in parallel with R7; pending delete in `Events` driven by the toast close callback, sync-status model, no schema change | |
| 2026-11-17 | R6 | Ready for review: Events v2 list, detail, editor, delete with Undo (pending delete in `Events`), skeleton and sync banners; reviews APPROVE; analyze clean; 5335 tests pass, 13 skips | |
| 2026-11-17 | R7 | Started from main (overnight, parallel with R6); Marcus's R7 decisions recorded (package_info_plus, official logos, default calendar on schema v9) | |
| 2026-11-17 | R7 | Ready for review: Settings v2 root + 6 pages, routed subpages, default calendar (schema v9), package_info_plus, Microsoft logo; verifier READY; reviews APPROVE; 5232 tests pass | |
| 2026-11-17 | R7 | Merged (PR #37); set DONE | https://github.com/mfan88/nmd/pull/37 |
| 2026-11-17 | R6 | Second review fixes (6ec064e, acfb1c8); merged main after R7 | |
| 2026-11-17 | R8 | Started from main (parallel with R9); G10 delete endpoint confirmed, no API change; strings first, then hub/create/join/detail slices in parallel | |
| 2026-11-17 | R8 | Ready for review: Groups v2 hub, create/invite, join/scan, detail with leave/delete (owner deletes, never leaves), detail route; reviews APPROVE; 5972 tests pass | |
| 2026-11-17 | R9 | Started from main (parallel with R8); Marcus approved scripted icon/launch assets from the SVG masters; native launch splash; coach-mark flag on schema v10 | |
| 2026-11-17 | R9 | Ready for review: onboarding v2 (6 steps), coach mark (schema v10), F1 icons + native launch screen from `scripts/build_assets.sh`; reviews APPROVE; 5560 tests pass | |
| 2026-11-17 | R8 | Merged (PR #39); set DONE | https://github.com/mfan88/nmd/pull/39 |
| 2026-11-17 | R9 | PM review: replay calendar re-prompt and tap-guard semantics fixed (fb20850, 83a52ec); local iOS/Android builds pass; merged main after R8 | |
| 2026-11-17 | R9 | Merged (PR #40); set DONE | https://github.com/mfan88/nmd/pull/40 |
| 2026-11-17 | R10 | Started from main; entry points, A-3 cancel/screen-reader contract, Assisted Care keeps direct hand-off | |
| 2026-11-17 | R10 | Ready for review: Starting directions sheet (4 entry points, cancellable hand-off, screen-reader path), error toasts, branch-leave toast clear, a11y audit fixed; reviews APPROVE; 5847 tests pass | https://github.com/mfan88/nmd/pull/42 |
| 2026-11-17 | R10 | Merged (PR #42); set DONE | https://github.com/mfan88/nmd/pull/42 |
| 2026-11-17 | B1 | Started; cause confirmed (redundant `authorizeScopes` round trips on iOS), silent check first, no timeouts; beta 1 = minor (v0.3.0) after merge | |
| 2026-11-17 | B1 | Ready for review: silent scope check before `authorizeScopes`; reviews APPROVE, final-reviewer READY; 5842 tests pass | https://github.com/mfan88/nmd/pull/43 |
| 2026-11-17 | B1 | Merged (PR #43); set DONE | https://github.com/mfan88/nmd/pull/43 |
| 2026-11-17 | B2 | Started from main; runtime redirect from the signing SHA-1, upload hash corrected | |
| 2026-11-17 | B2 | Plan APPROVED; Entra upload + Play redirects added (Marcus) | |
| 2026-11-17 | B2 | B2-1, B2-2 done; `main` red since b7ab907 (dependency bump), B2 on a scoped gate; B3 queued (Marcus) | |
| 2026-11-17 | B2 | Verified on the scoped gate; code-reviewer and qa-reviewer APPROVE | |
| 2026-11-17 | B2 | Ready for review: Android MSAL redirect per signing key (runtime from signing SHA-1); scoped gate (main red, B3); reviews APPROVE, final-reviewer READY | https://github.com/mfan88/nmd/pull/50 |
| 2026-11-18 | B2 | Merged (PR #50); set DONE | https://github.com/mfan88/nmd/pull/50 |
| 2026-11-18 | B3 | Started from main after `b7ab907`; Marcus: keep the upgrade, migrate the code | |
| 2026-11-18 | B3 | Ready for review: riverpod 3 / freezed 4 / drift 2.35 migration, retry off, pausing neutralized; reviews APPROVE, final-reviewer READY; 5863 tests pass; builds to run locally | https://github.com/mfan88/nmd/pull/51 |
| 2026-11-17 | B3 | Merged (PR #51); set DONE | https://github.com/mfan88/nmd/pull/51 |
| 2026-11-17 | B4 | Started: v0.3.0 iOS build crashed Xcode 26.6 on a stale CSQLite pin; Marcus: fix, then tag v0.3.1 | |
| 2026-11-17 | B4 | Ready for review: csqlite pin removed, local iOS release build passes and leaves lock files unchanged, final-reviewer READY; proof on v0.3.1 CI | https://github.com/mfan88/nmd/pull/53 |
| 2026-11-18 | B4 | Merged (PR #53); tagged v0.3.1 (e1c79cb, build 814); set DONE | https://github.com/mfan88/nmd/pull/53 |
| 2026-11-18 | B5 | Started: ITMS-90683 on the v0.3.1 upload; Marcus: iOS release builds go local from now on | |
| 2026-11-18 | B5 | Ready for review: purpose string added, built app carries it, final-reviewer READY; proof on next App Store Connect processing | https://github.com/mfan88/nmd/pull/54 |
| 2026-11-18 | B6–B9, R11 | Queued from Beta 1 (v0.3.1) feedback: groups sync error, calendar restore hang + Home status, nav pill underline, no leave-by on iOS, Settings polish + disconnect | |
| 2026-11-18 | B10 | Queued: Android CI bundle build dies (runner OOM likely); blocks Beta 1 on Play | |
| 2026-11-18 | B5 | Merged (PR #54); set DONE | https://github.com/mfan88/nmd/pull/54 |
| 2026-11-18 | B11 | Queued: restore auto-start navigation (legacy `dir_action=navigate`) with a Settings → Navigation switch; after B8 and B10 | |
| 2026-11-18 | B12 | Queued: background snapshot refresh + stop times for Siri/CarPlay; after B11; in v0.3.2 | |
| 2026-11-18 | B8 | Started; cause found (pill outside the Scaffold's Material) | |
| 2026-11-18 | B8 | Fix and repro test done; tester PASS, code-reviewer and qa-reviewer APPROVE | |
| 2026-11-18 | B8 | Ready for review (final-reviewer READY; 5864 tests, 8 skips) | https://github.com/mfan88/nmd/pull/57 |
| 2026-11-18 | B8 | Marcus: fold the coach-mark underline into B8 (root fix in the shell); coach-mark task dropped | https://github.com/mfan88/nmd/pull/57 |
| 2026-11-18 | B10 | Started: CI memory limits for the Android bundle build; analyze-only checks on tags in both workflows | |
| 2026-11-18 | B10 | Ready for review: CI-only Gradle memory limits, analyze-only on tags (both workflows); final-reviewer READY; proof is the v0.3.1 dispatch after merge | https://github.com/mfan88/nmd/pull/58 |
| 2026-11-18 | B10 | Marcus: tighten CI Gradle memory before merge (3 GB heap, Kotlin in-process) | https://github.com/mfan88/nmd/pull/58 |
| 2026-11-18 | B8 | Merged (PR #57); set DONE | https://github.com/mfan88/nmd/pull/57 |
| 2026-11-18 | B10 | Merged (PR #58); set DONE | https://github.com/mfan88/nmd/pull/58 |
| 2026-11-18 | B11 | Started; Marcus: default off (also for existing users), Siri follows the setting | |
| 2026-11-18 | B11 | Ready for review: Auto-start navigation switch (default off), Maps/Siri/CarPlay follow it; final-reviewer READY; device checks in Open items | https://github.com/mfan88/nmd/pull/59 |
| 2026-11-18 | B11 | Merged (PR #59) | https://github.com/mfan88/nmd/pull/59 |
| 2026-11-18 | B12 | Started; contract: stop times + `stops[]`, `publishStops` merge from the background refresh, Swift time filter | |
| 2026-11-18 | B12 | Ready for review: Siri/CarPlay skip ended stops, background refresh republishes the stops; final-reviewer READY; device checks in Open items | https://github.com/mfan88/nmd/pull/60 |
| 2026-11-19 | B6 | Diagnosed: fenna.tech 308-redirects to www (API POSTs and AASA/assetlinks); Marcus fixes hosting; BLOCKED until then | |
| 2026-11-19 | B6 | Unblocked: Marcus fixed hosting; apex restore 200 `{memberships:[]}`, sync 200; AASA/assetlinks 404 on apex (outside B6) | |
| 2026-11-19 | B6 | Ready for review: hosting fixed (308 apex→www removed), regression pins B6-T1/B6-T2, no app change; final-reviewer READY | https://github.com/mfan88/nmd/pull/61 |
| 2026-11-19 | B6 | Merged (PR #61) | https://github.com/mfan88/nmd/pull/61 |
| 2026-11-19 | B13 | Started; both link-association files 404 on the apex; Marcus: add the bug, Android not on Play yet (debug + upload key) | |
| 2026-11-19 | B13 | Ready for review: both link-association files live on the apex (200 JSON, no redirect, IDs verified); device check in Open items | https://github.com/mfan88/nmd/pull/62 |
| 2026-11-19 | B7 | Started; diagnosed: silent restore has no timeout (stays `connecting`); subtasks B7-1…B7-7 | |
| 2026-11-19 | B7 | Ready for review: 15 s restore deadline → Needs sign-in (Home/Events permission empty state), Home Retry banner for failed loads, "Connected" label; final-reviewer READY; device checks in Open items | https://github.com/mfan88/nmd/pull/63 |
| 2026-11-19 | B7 | Merged (PR #63); set DONE | https://github.com/mfan88/nmd/pull/63 |
| 2026-11-19 | R11 | Started from main; subtasks R11-1…R11-13; existing Disconnect (V-SET-9) to be confirmed after B7 | |
| 2026-11-19 | B12, B13 | Merged (PR #60, PR #62); set DONE | |
| 2026-11-19 | B9 | Started; bug flow, cause unclear: diagnose the leave-by chain first | |
| 2026-11-19 | B9 | Ready for review: geocode miss 2 min (was 1 h), one geocode at a time, no-ETA hint on Home; B14 queued; final-reviewer READY; device check in Open items | https://github.com/mfan88/nmd/pull/66 |
| 2026-11-19 | B9 | Merged (PR #66); set DONE | https://github.com/mfan88/nmd/pull/66 |
| 2026-11-19 | R11 | Ready for review: Settings root titles only with attention values (option C), dark badge contrast AA, Google/Microsoft Disconnect (guarded, 15 s, local clear, fallback); reviews APPROVE, verifier READY, final-reviewer READY; 6013 tests pass; goldens and device check in Open items | https://github.com/mfan88/nmd/pull/67 |
| 2026-11-19 | R11 | Merged (PR #67); set DONE | |
| 2026-11-19 | B14 | Started (Marcus: before BT4); schema change and plan approved | |
| 2026-11-19 | B14 | Ready for review: Maps-picked Apple places carry coordinates; ETA for Events/Home/reminders uses them; schema v12; analyze clean, 6020/0 tests, iOS build ok; device check in Open items | https://github.com/mfan88/nmd/pull/68 |
