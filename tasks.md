# Migration tasks

The queue of legacy migrations, worked one at a time with `/next` (see `.claude/commands/next.md`). Each task follows CLAUDE.md → "Migrating legacy code, one feature at a time". Evidence and line references live in `docs/legacy-inventory.md`, so they are not repeated here.

**Status values:** `TODO` → `IN PROGRESS` → `PR OPEN` → `DONE` (merged into `main`), or `BLOCKED` (with the reason).
**Eligible for `/next`:** `TODO`, every dependency `DONE`, and every listed decision answered. Never stack on an unmerged branch.
**Who updates this file:** the PM, on the task's own branch, so each status change ships with the task's PR.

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
| M8 | Assisted Care migration | `feature/assisted-care-migration` | M4, M6, M3 | PR OPEN |

M2 and M3 touch different files and can run in parallel sessions once M1 is merged. The same holds for M5 alongside M1–M3.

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
- **PRODUCT DECISIONs:** where the leave-by computation comes from, and the Maps handoff (planned in `docs/technical-architecture.md`). Answered 2026-11-15 (Marcus): hide leave-by until a real ETA engine exists; "Start directions"/"Go" open Apple Maps (iOS) / Google Maps (Android) via `url_launcher` with the event address and travel mode (new dep `url_launcher` approved; needs iOS `LSApplicationQueriesSchemes` and Android `<queries>`, so `integration-verifier` runs); remove "Route all"; Home shows today's remaining timed events with an address from the primary + extra calendars (all-day and multi-day excluded).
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
