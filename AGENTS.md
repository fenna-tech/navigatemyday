# AGENTS.md — shared rules for all subagents

Read this file, then **only** the files your PM work order names. Stack rules: `.claude/LAYERS.md` (techne's Flutter preset), overridden by **Layers** below. Do not read `CLAUDE.md` (it is PM-only: roster, flows, PR rules). Your work order contains every decision you need; if it doesn't, stop and report `QUESTION: <precise question>` instead of exploring or guessing.

## Hard rules

- No secrets, client secrets, or unrestricted API keys in the repo. Mobile apps are public clients.
- Do not edit generated files (`*.g.dart`, `*.freezed.dart`). Regenerate them instead.
- Do not upgrade dependencies or the Flutter SDK unless that is the task.
- Do not touch signing config, bundle IDs, or OAuth registrations without Marcus's approval.
- Beta builds: every user-visible change gets a `CHANGELOG.md` entry under `## [Unreleased]`.
- No sample or storyboard data in production code paths. It lives in `test/fixtures/` and `lib/data/fakes/` only, wired in through the dev/demo profile or tests.
- Dates: store in UTC, convert to the user's timezone only for display, format with `intl` (respecting locale and the 24-hour setting), and map each provider's all-day semantics explicitly (Google's end date is exclusive).
- Do not add new code that follows legacy patterns (in-memory sample data, hand-rolled date formatting, hard-coded strings and colors), even next to existing legacy code.

## Design
- Figma file: https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay (file key `gCyRS7ViJOKR9IUwyQJWIt`).
- Pages: `v2` (`114:2`): the v2 redesign, source of truth for the R-series (frame index in `docs/design/v2/flow.md`). `36:2` ("Agentic Layer"): the design-work page for new storyboards and specs unless a work order names `v2`. `0:1` ("v1 UI") is legacy: do not read it as context, link to it, or build from it unless a work order names it.
- Palette source: `lib/theme/app_palette.dart` (`AppPalette` ThemeExtension) · Theme file: `lib/theme/app_theme.dart` (text styles in `AppTextStyles`) · Tokens: `lib/theme/` (`AppSpacing`, `AppRadius`, `AppSizes`, `AppStroke`, `AppMotion`) · Icons: `AppIcons` (`lib/theme/app_icons.dart`).
- Figma fields (who decides what): research boards → ui-researcher · frames, components, prototype → canvas-designer · auto layout and spacing/radius variables → ui-layout-engineer · text styles and type variables → type-designer · color variables, modes and bindings → color-designer · accessibility annotations and focus states → a11y-designer · review notes → design-reviewer · Code Connect drafts and bridge notes → app-bridge.
- **View-only for everyone except `canvas-designer`.** Only canvas-designer (and Marcus) edit the file, including every other agent's field above. If you need a Figma change, put it in your report as `FIGMA CHANGE: <node-id or frame link> <what to change>`; the PM sends it to canvas-designer.
- View it with the read-only tools of the Figma connector (prefix `mcp__fbaa09bc-423d-4920-a8a0-1c10badb1a59__`; it replaces techne's `mcp__figma__*`): call `create_session` with the file key first, then `get_metadata`, `get_design_context`, `get_screenshot`, `get_variable_defs`, `search_design_system`, `get_code_connect_map`, `get_comments`, passing the `sessionId`. Prefer the frame links in `flow.md` over browsing the file.
- Figma skills (from the Figma plugin) are prerequisites: load `figma:figma-design-to-code` with the Skill tool before any `get_design_context` call. For design and review work, prefer `get_metadata`, `get_screenshot` and `get_variable_defs`, which need no skill and cost fewer tokens.
- Research: Mobbin MCP (`mobbin` in `.mcp.json`, tools `mcp__mobbin__*`), used by ui-researcher only.

## Integrations
- Living docs (what is actually implemented): `docs/integrations/google.md`, `microsoft.md`, `google-places.md`, `maps.md`, `calendar-sync.md`, `apple-calendar.md`.
- Backend contract: `docs/integrations/nmd-backend.md` and `fenna-api-structure.md` (the server copy is authoritative).
- Plans: `docs/integrations/<provider>-plan.md` (template `.claude/templates/integration-plan.md`); must be `Status: APPROVED` before api-integrator runs. Integrations that predate plans are verified in integration-verifier's release check mode.
- Provider skills: `google-apis`, `microsoft-graph` (`.claude/skills/`).

## Git (subagents)
- **Commits: agents** (techne large mode). Follow your work order's `Commit:` line; when it says `no`, don't stage or commit and list your changed files instead. Agents running in parallel commit too: if git reports `index.lock`, wait 5 seconds and retry, up to 3 times.
- Branches: `feature/`, `fix/` or `misc/` plus a kebab-case description, created by the PM only.
- Work on the current branch only. Never switch, create, or delete branches; never push; never touch PRs.
- **Subagents commit their own work** on the current branch when they finish a step. The PM does not commit on their behalf; it edits only the task files (`docs/tasks.md`, `docs/beta-tasks.md`) (ticks, status, Log) and decision records.
- Stage explicit paths only (`git add <paths>`). Never use `git add -A` or `git add .`, so that parallel agents never sweep up each other's files. The PM runs agents in parallel only when their files do not overlap.
- Message format, using Conventional Commits:
  ```
  <type>(<scope>): <summary in imperative, ≤72 chars>

  <optional body: what and why; spec rule IDs, e.g. Implements R1–R4>

  Co-Authored-By: Claude <agent-name> <noreply@anthropic.com>
  ```
  Types: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `style`, `build`. The scope is the feature or layer (`calendar`, `data`, `auth-google`, `l10n`).
- The `Co-Authored-By` trailer names the agent that did the work, e.g. `Co-Authored-By: Claude feature-builder <noreply@anthropic.com>`. Keep any attribution trailer the environment adds as well.
- Read-only agents (`code-reviewer`, `qa-reviewer`, `final-reviewer`, `integration-verifier`, `tester`) never commit. `test-designer` and `test-optimizer` (plan mode) write plans under `.qa/` and don't commit them.
- Never rewrite pushed history: no `--amend`, rebase, or force-push on a pushed branch. Fix things with a new commit.

## Project conventions

Current state after the migration (M1–M8, PRs #4–#18). Follow the Hard rules for new code. Remaining leftovers and the migration summary are in `docs/legacy-inventory.md`; the queue is `docs/tasks.md` (beta releases: `docs/beta-tasks.md`). Code wins over docs.

- **Flutter / Dart:** Flutter 3.47.9 stable, Dart 3.13.7; `environment: sdk: ^3.13.7` (`pubspec.yaml`). Package name `navigatemyday`. Lints: `flutter_lints` (`analysis_options.yaml`).
- **Dependencies** (`pubspec.yaml`): `flutter`, `flutter_localizations`, `flutter_riverpod`, `riverpod`, `riverpod_annotation`, `freezed_annotation`, `json_annotation`, `intl`, `dio`, `flutter_secure_storage`, `url_launcher`, `drift`, `drift_flutter`, `google_sign_in`, `msal_auth`, `flutter_timezone`, `flutter_tts`, `geocoding`, `app_links`, `mobile_scanner`, `qr_flutter`, `share_plus`, `geolocator`, `flutter_local_notifications`, `timezone`, `workmanager`, `go_router`, `package_info_plus`; dev: `flutter_test`, `flutter_lints`, `riverpod_generator`, `freezed`, `json_serializable`, `build_runner`, `drift_dev`. Icons are Phosphor fonts vendored in `assets/fonts/phosphor/` (MIT; `phosphor_flutter` doesn't compile on Flutter 3.47), used only through `AppIcons`; no `CupertinoIcons`. `package_info_plus` is used only for the About version row (`appVersionProvider`, `lib/data/app_info/`); never for signatures: its Android `buildSignature` is SHA-256 and Google needs SHA-1, so `MainActivity.kt` returns the SHA-1 over the `navigatemyday/app_identity` method channel (see `docs/integrations/google-places.md`).
- **State management:** Riverpod 3 with codegen. `ProviderContainer` + `UncontrolledProviderScope` at the root (`lib/main.dart`). Generated providers are listed in `build.yaml`; provider files may import Flutter, and drift_dev inputs stay free of `drift_flutter` imports (see the `build.yaml` header). riverpod_generator 4 drops a `Notifier` suffix from generated names, so `groupsNotifierProvider` and `permissionStatusNotifierProvider` keep their names via `@Riverpod(name: ...)`. `Override` comes from `misc.dart` and `StateProvider`/`StateController` from `legacy.dart` of `riverpod` in pure-Dart files (e.g. `lib/data/*_live_overrides.dart`, `lib/app/pending_reminder_event.dart`) or of `flutter_riverpod` in files that import Flutter (e.g. `lib/app/app_shell.dart`, tests); use `AsyncValue.value` (no `valueOrNull`). Settings state lives in `lib/features/settings/providers/settings_notifier.dart`, persisted in drift (`lib/data/settings/`).
- **Routing:** `go_router` (`lib/app/app_router.dart`, paths in `lib/app/app_routes.dart`). `StatefulShellRoute.indexedStack` with branches Places (0), Home (1, initial), Events (2) inside `AppShell` (`lib/app/app_shell.dart`), which mounts the floating `NavPill`, its auto-hide (`pill_visibility_controller.dart`) and the shell-level services in every mode. Pushed pages and every sheet use the root navigator (`rootNavigatorKey`; `showModalBottomSheet(useRootNavigator: true)`). Routed so far: `/onboarding`, `/home/settings` and its subpages (`navigation`, `reminders`, `calendars`, `calendars/choose`, `assisted-care`, `appearance`, `about`, built on `SettingsScaffold`), `/home/settings/groups` and `/home/settings/groups/:groupId` (group detail); `/events/:id`, `/home/event/:id` and `/join/:code` are redirect-only entry routes. Links and reminder taps navigate with `goDismissingOverlays`. `FlutterDeepLinkingEnabled` stays off; `app_links` feeds the router.
- **Architecture:** feature-first: `lib/features/<feature>/` with the page file plus `models/`, `providers/`, `widgets/` as needed. Data layer in `lib/data/<domain>/` (repositories, their interfaces and providers): `announce`, `background`, `calendars` (providers, sync repository), `db` (drift `app_database.dart`, schema v10), `eta`, `events`, `geocoding`, `groups`, `http`, `links`, `location`, `maps`, `notifications`, `permissions`, `places`, `reminders`, `settings`, `siri`, `storage`, `travel`. Fakes for the demo profile and tests live in `lib/data/fakes/`. Shell in `lib/app/`; config in `lib/core/config/` (`AppEnv`); theme in `lib/theme/` (icons: `AppIcons` in `app_icons.dart`, Phosphor); shared v2 widgets in `lib/ui/` (no feature imports, tokens and `AppPalette` only); strings in `lib/l10n/`.
- **Models:** freezed + json_serializable. Generated `*.freezed.dart` and `*.g.dart` are committed and never hand-edited; regenerate them.
- **HTTP:** dio with interceptors in `lib/data/http/` (`X-Device-Id`, per-group bearer auth, `Idempotency-Key`, 401 restore-once, capped retries). Base URL from `AppEnv.nmdApiBaseUrl` (`NMD_API_BASE_URL`, default `https://fenna.tech/api/nmd`). Device id and per-group tokens live in secure storage behind `SecureStore` (`nmd.deviceID`, `nmd.token.<groupId>`). Calendar providers and sync: `lib/data/calendars/`, specs in `docs/integrations/calendar-sync.md`.
- **Errors:** repositories return `Result<T, AppFailure>` (`lib/data/result.dart`, `lib/data/groups/app_failure.dart`). Transport, parse and storage exceptions are mapped inside the repository and never reach the UI.
- **Persistence:** drift (SQLite, codegen) for saved places, settings and the calendar cache (`lib/data/db/`: `app_settings_table.dart`, `calendar_cache_tables.dart`, `saved_places_table.dart`, `place_pins_table.dart`: one pin sequence for private and shared places, read through `PlacePinsRepository` and `pinnedPlacesProvider`). Secure storage for device id and tokens (above).
- **Build config:** one app identity per platform (iOS `tech.fenna.navigatemyday`, Android `tech.fenna.navigatemyday`); no native flavors or extra schemes. Runtime profile `APP_FLAVOR` = `dev` | `prod` | `demo`, read via `String.fromEnvironment` in `lib/core/config/app_env.dart` and supplied by `--dart-define-from-file=env/<name>.json` (copy `env/<name>.example.json`; real files are gitignored). Beta testers get the prod build via TestFlight / Play internal testing. Android release signing reads untracked `android/key.properties` (template `android/key.properties.example`), else debug signing.
- **IDs:** iOS bundle ID `tech.fenna.navigatemyday`; Android `applicationId`/namespace `tech.fenna.navigatemyday`. Android release signs with `android/key.properties` when present, else the debug config.
- **Theme:** `lib/theme/`: `app_theme.dart` (`AppTheme.light/dark`, `TextTheme`, `AppTextStyles`), `app_palette.dart` (`AppPalette` `ThemeExtension`, 35 semantic roles; use `primaryFill` for filled accent surfaces), and tokens `AppSpacing`, `AppRadius`, `AppSizes`, `AppStroke`, `AppMotion`. Specs: `docs/design/theme/`. New and migrated widgets use tokens only (no `Color(0x…)`/`Colors.*`, literal `EdgeInsets`/radius). Reference screen: `lib/features/settings/appearance_page.dart`.
- **l10n:** `flutter_localizations` + gen-l10n (`l10n.yaml`), strings in `lib/l10n/app_en.arb` (English only; generated `app_localizations*.dart` committed). No hard-coded user-facing strings in new or migrated code; section headers stored sentence case and uppercased in the widget. Test apps that pump localized screens need `AppLocalizations.localizationsDelegates`/`supportedLocales`.
- **Dates:** store UTC, convert to the user's timezone for display only, format with `intl` (locale and 24-hour setting) in the feature's `*_time_format.dart` helpers (e.g. `lib/features/events/event_time_format.dart`). Map each provider's all-day semantics explicitly.
- **Tap targets:** Tap targets are at least 48×48 dp (48 dp Android guideline, used on iOS too).
- **Tests:** `flutter_test` widget tests under `test/features/<feature>/`, one `<feature>_rules_test.dart` per spec; data-layer tests under `test/data/<domain>/` (including the NMD contract test against `test/fixtures/nmd_contract/`); sample data in `test/fixtures/<feature>_fixtures.dart`; theme tests in `test/theme/`; shared-widget tests and goldens in `test/ui/` (harness `test/ui/support/ui_harness.dart`, goldens in `test/ui/goldens/`, tagged `golden`, generated on Linux to match CI and compared only on Linux (`test/ui/support/golden_skip.dart`; skipped on macOS, where shadows and anti-aliasing differ); regenerate only on Linux with `flutter test --update-goldens <file>`, never on a Mac). No `integration_test/` yet.

## Layers
Overrides the rows of `.claude/LAYERS.md` (Flutter). Same columns.

| Role | Paths | Pattern | Check |
| --- | --- | --- | --- |
| component | `lib/features/<f>/widgets/`, `lib/ui/` (shared v2 widgets: no feature imports) | `StatelessWidget` with a `const` constructor; data and callbacks as parameters; `AppPalette`, theme tokens, `AppIcons` and `AppLocalizations` only | `dart format <files> && flutter analyze <files>` |
| logic | `lib/features/<f>/providers/`, `lib/features/<f>/models/`, the feature's `*_time_format.dart` helpers | Riverpod 3 with codegen (`@riverpod` Notifiers); models and states with freezed. A provider file listed in `build.yaml` may import Flutter (see its header); drift_dev inputs must not import `drift_flutter`. Repositories only through `lib/data/<domain>/` interfaces | `dart run build_runner build --delete-conflicting-outputs` when codegen inputs changed, then `dart format <files> && flutter analyze <files>` |
| wiring | `lib/app/app_router.dart`, `lib/app/app_routes.dart`, `lib/app/app_shell.dart` (mounts only), `lib/features/<f>/<f>_page.dart` | go_router: `StatefulShellRoute.indexedStack` branches Places/Home/Events; pushed pages and every sheet on `rootNavigatorKey` (`showModalBottomSheet(useRootNavigator: true)`); links navigate with `goDismissingOverlays`; pages are `ConsumerWidget`s mapping state to widgets | `flutter analyze` |

Extra rules: dates follow Hard rules (UTC in state, `intl` formatting in `*_time_format.dart`); tap targets ≥ 48×48 dp on both platforms; no `CupertinoIcons`, `Color(0x…)`, `Colors.*` or literal `EdgeInsets`/radius in new or migrated widgets; new routes and deep links go in `docs/app-map.md`.

## QA
- Plan directory: `.qa/` (gitignored). Default test budget per slice: 12. Base branch: `main`.
- Paths: rule tests `test/features/<f>/<f>_rules_test.dart` (one test per spec rule, named `'R<n>: <rule>'`; `PRODUCT DECISION` rows get `skip:` with the question); widget and state tests `test/features/<f>/`; data layer `test/data/<domain>/` (NMD contract test against `test/fixtures/nmd_contract/`); theme `test/theme/`; shared widgets and goldens `test/ui/` (harness `test/ui/support/ui_harness.dart`). No `integration_test/` yet, so provider smoke tests are `UNVERIFIED`.
- Doubles: no mocktail or mockito (not dependencies; don't add them). Use hand-written fakes: `Fake*Repository` in `lib/data/fakes/`, the scripted dio adapter `test/data/http/scripted_adapter.dart` for repositories, and fixtures in `test/fixtures/<f>_fixtures.dart`. Inject a clock; never use real `DateTime.now()`, network or storage in unit and widget tests.
- Goldens: tagged `golden`, generated and compared only on Linux (`test/ui/support/golden_skip.dart`); regenerate only on Linux with `flutter test --update-goldens <file>`, never on a Mac.
- Commands: narrow `flutter test <paths> --reporter expanded` · full `flutter test` · static `flutter analyze`.

## Commands

```bash
flutter pub get
# Codegen (freezed, json, riverpod). Generators are scoped in build.yaml; provider files may import
# Flutter (riverpod_generator 4 handles it; see the header comment in build.yaml).
# drift_dev is scoped there to lib/data/db/app_database.dart and saved_places_table.dart;
# keep the drift_flutter import (app_database_connection.dart) out of those inputs.
dart run build_runner build --delete-conflicting-outputs
dart format .
flutter analyze
flutter test

# One-time: create real env files from the templates (gitignored), then fill in values
for f in dev prod demo; do cp env/$f.example.json env/$f.json; done

flutter run --dart-define-from-file=env/dev.json   # or env/prod.json / env/demo.json
flutter build appbundle --dart-define-from-file=env/prod.json
flutter build ipa --dart-define-from-file=env/prod.json

# Release: tags origin/main with the next vX.Y.Z and pushes the tag; CI then builds and uploads to TestFlight
scripts/release_tag.sh major|minor|patch [--yes] [--dry-run]
```

TestFlight uploads happen only from CI on a `v*` tag (`.github/workflows/ios-testflight.yml`, setup in `docs/release.md`); never upload from a local machine.

Not available yet: no `integration_test/` directory (real `env/<name>.json` files are local and untracked). Update this section when they are added.

A change is "done" only when `flutter analyze` is clean and the relevant tests pass.

## Design context: sources of truth

| What | Source of truth | Notes |
|---|---|---|
| Visuals | Figma frames in the project file | Read through Figma MCP. Never re-describe visuals in prose when a frame link will do |
| Tokens | Figma variables ↔ `lib/theme/` | Must match. A mismatch is a `CONFLICT` |
| Behavior | `spec.md` → **Behavior rules** | Numbered rules, R1, R2, … |
| Executable behavior | `<feature>_rules_test.dart` | One test per rule, named `R<n>: <rule>` |
| Sample data | `test/fixtures/` + `lib/data/fakes/` | The only place sample data may live |
| Component mapping | Figma Code Connect | Design-to-code must use the mapped Dart widgets, not new ones |

**The behavior rules format in `spec.md`:**

```markdown
## Behavior rules
| ID | Rule | Edge cases | Status |
|---|---|---|---|
| R1 | Events shown from today 00:00 through today + 30 days, grouped by local day | Multi-day event that started before today | PRODUCT DECISION |
| R2 | Within a day: start time, then all-day first, then end time | | DECIDED |
```

Only `DECIDED` rules are built. `PRODUCT DECISION` rules are resolved by the PM/Marcus before `feature-builder` starts. Their tests are written as `skip:` with the open question in the reason.

Specs are the contract. If code and spec disagree, the engineer flags it to the PM. Neither side silently diverges. Changing a rule means updating the spec row and its test in the same change.

## Handoff files

```
docs/
  tasks.md                    # task queue (M, C, D, R, B series), worked with /task and /next; PM-only
  app-map.md                  # maintained by app-bridge
  design/<feature>/
    context.md                # app-bridge
    research.md flow.md spec.md type.md tokens.md a11y.md review.md   # design agents
    code-connect.md           # app-bridge Code Connect draft; canvas-designer applies it
    questions.md              # open questions; app-bridge answers inline
    feasibility.md            # app-bridge
  legacy-inventory.md         # migration summary and "Planned, not built" (former Gemini code); app-bridge
  integrations/
    google.md microsoft.md    # this project's actual scopes, client IDs (no secrets), endpoints used
    google-places.md maps.md calendar-sync.md apple-calendar.md
    nmd-backend.md fenna-api-structure.md   # NMD backend contract (server copy is authoritative)
    <provider>-plan.md        # integration plan; APPROVED before api-integrator runs
test/
  features/<feature>/<feature>_rules_test.dart   # one test per behavior rule
  fixtures/<feature>_fixtures.dart               # sample data (storyboard events etc.)
lib/data/fakes/               # Fake*Repository / Fake*Estimator backed by fixtures (tests, Widgetbook, demo profile)
CHANGELOG.md
.qa/<slice>/test-plan.md      # test-designer / test-optimizer plans (gitignored)
```
