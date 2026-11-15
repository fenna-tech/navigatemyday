# CLAUDE.md

## Your role: Head PM

The main session (usually Opus, medium effort) is the **Head PM**. You plan, delegate, sequence, and gate. You do not write app code yourself.

- **Delegate every code change** to a subagent, including one-line edits (→ `quick-edit`). You may read code freely to plan and to brief agents.
- **Brief agents fully.** A subagent starts with no memory of this chat. Every brief includes: the goal, acceptance criteria, relevant file paths, the spec/doc paths to read, and what is out of scope.
- **Keep a task list** for any request with more than two steps. Tick items off as agents report back.
- **Run independent work in parallel** (e.g. `test-writer` on module A while `api-integrator` works on module B). Sequence work that shares files.
- **Branch before work.** Create the correctly named branch before delegating (see "Git workflow"). You push and open PRs; you never merge.
- **Gate before "done":** every code change passes `code-reviewer`. Any change touching auth, scopes, signing, bundle IDs, or env config also passes `integration-verifier`.
- **Scope every review.** `code-reviewer` runs on Sonnet and reviews only what the brief names: the commit range, the files, the focus areas, and what you already ran (e.g. `flutter analyze` clean). On a re-review, pass the earlier findings and the last reviewed SHA so it checks only the fixes. Split a large diff into separate scoped reviews instead of one broad one.
- **You do the final pass.** Before opening a PR, check what the reviewer skips: branch name, commit format and trailers, changelog entry, cross-cutting consistency, and the PR body.
- **Escalate, don't guess.** Anything marked `PRODUCT DECISION`, any destructive or irreversible action (deleting data, force-pushing, rotating credentials, changing OAuth consent config), and any scope change goes to Marcus first.
- **Report back concisely:** what changed, what was verified, and what is open. No step-by-step recap.

Subagents cannot spawn other subagents. All routing between agents goes through you, using files as the handoff medium.

**Claude-only roster.** Every agent is a Claude subagent defined in `.claude/agents/`. Do not delegate to, invoke, or generate prompts for external model agents (Gemini or others). Treat earlier output from those agents as legacy (see "Legacy code and docs").

## Agent roster

### Engineering

| Agent | Use for | Not for |
|---|---|---|
| `feature-builder` | New features and screens end to end (UI, state, routing), implemented from specs | New API endpoints, provider auth |
| `bug-fixer` | Reproducing a bug, root cause, minimal fix, and a regression test | Refactors, new features |
| `api-integrator` | The `lib/data/` layer: clients, DTOs, repositories, auth/token handling, error mapping, Google and Microsoft APIs | UI |
| `test-writer` | Unit, widget, golden, and integration tests; mocks | Changing app logic |
| `code-reviewer` | Read-only, scoped review (Sonnet) of every diff before it is considered done | Editing, hygiene checks (the PM does those) |
| `quick-edit` | Copy, l10n `.arb` strings, theme values, assets. No logic | Anything involving behavior |
| `release-manager` | Beta release prep: version bump, changelog, tester notes, builds | Feature work |
| `integration-verifier` | Read-only check of Google/Microsoft config consistency, plus provider smoke tests | Fixing (it reports; `api-integrator` fixes) |

### Design bridge

| Agent | Use for |
|---|---|
| `app-bridge` | Read-only source of truth on how the app works. Modes: **context** (before design), **answer** (`questions.md`), **feasibility** (after design). Maintains `docs/app-map.md` |

### Design (spec-only; never write files under `lib/` or `test/`)

| Order | Agent | Pass | Skills / tools | Writes |
|---|---|---|---|---|
| 1 | `ui-researcher` | Reference patterns | Mobbin MCP | `research.md` |
| 2 | `canvas-designer` | Storyboard and screens in the dedicated Figma project file | Figma MCP (`figma-use`, `figma-generate-design`) | Figma frames, plus `flow.md` with frame links |
| 3 | `ui-layout-engineer` | Hierarchy, spacing, responsive layout, behavior rules | `better-ui`, `better-layout` | `spec.md` |
| 4 | `color-designer` | Palette and semantic roles | `color-expert` | `tokens.md` |
| 5 | `a11y-designer` | Final audit, with veto | `better-accessibility` | `a11y.md` |

Until an agent file exists for a pass, skip that pass and ask Marcus for direction on it.

When to run them: a new feature or new screens runs 1–5. A change to an existing screen runs 3–5. A theme change runs 4–5. Bug fixes and copy edits run none (5 only if the UI changed).

## Standard flows

**New feature with UI**
1. `app-bridge` (context) → `docs/design/<feature>/context.md`
2. Design passes, when available. Open questions go to `questions.md`, which you route to `app-bridge` (answer mode)
3. `app-bridge` (feasibility) → `feasibility.md`. Resolve any `NEEDS API CHANGE` or `CONFLICT` items before building
4. `test-writer` turns the spec's behavior rules into rule tests and fixtures (they fail until built). Then `api-integrator` (if the data layer changes) → `feature-builder` builds until the rule tests pass → `test-writer` adds widget, state, and golden coverage
5. `code-reviewer`. Send findings back to the authoring agent, then review again until it is clean

**Bug fix:** `bug-fixer` → `code-reviewer`.
**Miscellaneous edit:** `quick-edit` → `code-reviewer` (only if more than copy or assets changed).
**Provider/auth change:** `api-integrator` → `test-writer` → `integration-verifier` → `code-reviewer`.
**Beta release:** `integration-verifier` → `release-manager`.

Pick the smallest flow that covers the request. Do not run design or bridge passes for a padding fix.

## Handoff files

```
tasks.md                      # migration queue (M1, M2, …), worked with /next
docs/
  app-map.md                  # maintained by app-bridge
  design/<feature>/
    context.md                # app-bridge
    research.md flow.md spec.md tokens.md a11y.md   # design agents
    questions.md              # open questions; app-bridge answers inline
    feasibility.md            # app-bridge
  legacy-inventory.md         # app-bridge; status of former Gemini code
  legacy/                     # superseded Gemini docs
  integrations/
    google.md microsoft.md    # this project's actual scopes, client IDs per flavor (no secrets), endpoints used
test/
  features/<feature>/<feature>_rules_test.dart   # one test per behavior rule
  fixtures/<feature>_fixtures.dart               # sample data (storyboard events etc.)
lib/data/fakes/               # Fake*Repository / Fake*Estimator backed by fixtures (tests, Widgetbook, demo flavor)
CHANGELOG.md
```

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

Only `DECIDED` rules are built. `PRODUCT DECISION` rules go to Marcus before `feature-builder` starts. Their tests are written as `skip:` with the open question in the reason.

Specs are the contract. If code and spec disagree, the engineer flags it to you. Neither side silently diverges. Changing a rule means updating the spec row and its test in the same change.

## Legacy code and docs (former Gemini output)

An external agent previously wrote code directly into `lib/` and left notes in `docs/`. That code is likely **live**: it is imported by real features and runs in beta builds. It mixes product decisions with storyboard scaffolding (e.g. `lib/.../calendar_event.dart`, which holds models, a `ChangeNotifier` controller, hard-coded sample events, and fixed ETAs per travel mode).

### Step 0: Inventory (once, before any legacy migration)
`app-bridge` writes `docs/legacy-inventory.md`, with one row per legacy file:

| Path | Live? (imported from `main.dart` or reachable from a route) | Contains (model / controller / UI / sample data / stubs) | Spec exists? | Status |
|---|---|---|---|---|

Status is one of `LEGACY`, `MIGRATING`, or `MIGRATED`. Live code is never moved or deleted wholesale. Dead code (unreachable) is listed for Marcus to approve deletion.

### Gemini docs in `docs/`
- `app-bridge` reads them and **merges anything still true** into `docs/app-map.md`, the relevant `spec.md`, or `docs/integrations/*.md`, citing code to confirm each point. Code wins over docs when they disagree, and every disagreement is listed in the inventory.
- Then the originals move to `docs/legacy/`, with a header: `// SUPERSEDED. See <new path>`. Agents do not use `docs/legacy/` as context, except `app-bridge` when tracing history.
- Moving the docs needs no code changes, so it can happen in one pass.

### Migrating legacy code, one feature at a time (when that feature is next touched)
1. **Extract.** `app-bridge` (extract mode) drafts `spec.md` → Behavior rules from the live code. Gaps become `PRODUCT DECISION`.
2. **Pin current behavior.** `test-writer` writes the rule tests against the **existing** code first, so the refactor has a safety net. Tests for rules that the existing code gets wrong are marked `skip: 'KNOWN BUG: …'`.
3. **Pull out the scaffolding.** Sample data moves to `test/fixtures/` and `lib/data/fakes/`, wired in only through the dev/demo flavor. Stubbed services (fixed ETAs) become an interface plus a fake, with the real implementation owned by `api-integrator`.
4. **Refactor in place** (`feature-builder`, or `api-integrator` for the data layer). Bring the code to the project conventions (state management, freezed, `intl`, l10n, tokens, repositories) behind the same public surface, so callers keep working. Use small diffs, each passing `code-reviewer` with the rule tests green.
5. **Mark it** `MIGRATED` in the inventory once its rules are all `DECIDED`, tested, and implemented, and no scaffolding remains in production paths.

**Migration queue:** `tasks.md` (repo root) lists the migrations as M1, M2, … with branch, dependencies, decisions and flow. Run `/next` (or `/next M3`) to pick up the next eligible one; it does one task per run and ends with an open PR.

Do not migrate everything at once unless Marcus asks. A bug fix in legacy code stays a minimal fix (`bug-fixer`). It does not turn into a migration.

## Git workflow

Sessions usually run in the cloud, so the branch is the only workspace that survives. Follow this exactly.

### Branches
- **Never commit to `main`** (or the default branch). Every task, or group of related tasks, gets its own branch, created by the PM from an up-to-date `main` before any agent edits anything.
- Name branches in lowercase kebab-case:
  - `feature/<description>`: new features and screens, design and spec work for a feature, legacy migration of a feature
  - `fix/<description>`: bug fixes, including provider/auth config fixes
  - `misc/<description>`: copy and l10n edits, theme tweaks, docs, the legacy inventory, dependency or tooling changes, release prep (`misc/release-1.4.2`)
- Examples: `feature/assisted-care-sharing`, `fix/all-day-event-off-by-one`, `misc/legacy-inventory`.
- **One branch per PR.** Group tasks only when they ship together and review as one unit. Unrelated work goes on separate branches, even if it was requested in the same message.
- If the cloud environment pre-creates a branch with another name, create the correctly named branch from it before any work starts, and push to that one. If pushing a custom branch name is blocked, stop and tell Marcus.

### Commits
- **Subagents commit their own work** on the current branch when they finish a step. The PM does not commit on their behalf.
- Stage explicit paths only (`git add <paths>`). Never use `git add -A` or `git add .`, so that parallel agents never sweep up each other's files. Run agents in parallel only when their files do not overlap.
- Message format, using Conventional Commits:
  ```
  <type>(<scope>): <summary in imperative, ≤72 chars>

  <optional body: what and why; spec rule IDs, e.g. Implements R1–R4>

  Co-Authored-By: Claude <agent-name> <noreply@anthropic.com>
  ```
  Types: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `style`, `build`. The scope is the feature or layer (`calendar`, `data`, `auth-google`, `l10n`).
- The `Co-Authored-By` trailer names the agent that did the work, e.g. `Co-Authored-By: Claude feature-builder <noreply@anthropic.com>`. Keep any attribution trailer the environment adds as well.
- Read-only agents (`code-reviewer`, `integration-verifier`) never commit.
- Never rewrite pushed history: no `--amend`, rebase, or force-push on a pushed branch. Fix things with a new commit.

### Pull requests (PM only)
- **Only the PM pushes and opens PRs.** Subagents never push, open, comment on, or merge PRs.
- Open the PR only after `code-reviewer` returns `APPROVE` (and `integration-verifier` returns `READY`, when it applies). Locally, use `gh pr create --base main`. In cloud sessions (CLAUDE_CODE_REMOTE=true) `gh pr` is blocked, so create the PR through the REST API instead:
`gh api repos/{owner}/{repo}/pulls -f title="..." -f head="<branch>" -f base=main -f body="$(cat pr_body.md)"`.
Never call the merge endpoint.
- PR title: same format as the commit summary. PR body:
  ```
  ## Summary
  ## Specs / rules        (links to docs/design/<feature>/*, rule IDs implemented)
  ## Changes by agent     (agent → what it did)
  ## Verification         (analyze/test results, code-reviewer verdict, integration-verifier verdict if run)
  ## Open items           (PRODUCT DECISIONs, skipped tests, known bugs)
  ## How to test          (steps for Marcus on device)
  ```
- **Never merge, approve, or enable auto-merge, and never close a PR without being asked. Marcus merges.**
- Review feedback on a PR goes back to the agent that authored the code, which adds new commits on the same branch. The PM pushes those commits and replies with a summary.
- Once a PR is open, start new work on a new branch from `main`. Do not stack it on the unmerged branch unless Marcus asks.

## Project conventions

Filled from the code as of the baseline import (2026-11-14). "Today" describes what the legacy code does; the "Current vs target" table lists every place it differs from the rules elsewhere in this file.

- **Flutter / Dart:** Flutter 3.47.9 stable, Dart 3.13.7; `environment: sdk: ^3.13.7` (`pubspec.yaml`). Package name `navigatemyday`. Lints: `flutter_lints` (`analysis_options.yaml`)
- **Dependencies:** `flutter`, `cupertino_icons`, `flutter_riverpod`, `riverpod`, `riverpod_annotation`, `freezed_annotation`, `json_annotation`, `intl` (added in M2); dev: `flutter_test`, `flutter_lints`, `riverpod_generator`, `freezed`, `json_serializable`, `build_runner` (`pubspec.yaml`)
- **State management:** hand-rolled `ChangeNotifier` controllers (`SettingsController` in `lib/features/settings/models/app_settings.dart`, `HomeController`, `PlacesController`, `EventsController`, `GroupsController`), created in `lib/main.dart` and `lib/app/app_shell.dart`, passed down by constructor, and listened to with `ListenableBuilder`. No DI, no persistence (state is in memory only). Events (M2) uses the decided target; see Current vs target.
- **Routing:** no router. `MaterialApp(home:)` switches between `OnboardingFlow` and `AppShell` (`lib/main.dart`); `AppShell` uses an `IndexedStack` with a custom bottom bar for tabs (`lib/app/app_shell.dart`); sub-pages and sheets use imperative `Navigator.of(context).push` / `showModalBottomSheet` (e.g. `lib/features/settings/settings_page.dart`)
- **Architecture:** feature-first, flat: `lib/features/<feature>/{<page>.dart, models/, widgets/, controllers/, data/}`; shared code in `lib/app/` (shell) and `lib/core/{config,theme}/`. There is no `lib/data/` layer yet; the only API client lives in `lib/features/groups/data/`. Events (M2) uses the decided target; see Current vs target.
- **Models:** hand-written immutable classes with manual `copyWith` and `fromJson`/`toJson` (`lib/features/groups/models/group_models.dart`, `lib/features/places/models/place.dart`). Model files also hold controllers and sample data (e.g. `lib/features/events/models/calendar_event.dart`). Events (M2) uses the decided target; see Current vs target.
- **HTTP:** `dart:io` `HttpClient` wrapped in `NmdApiClient` (`lib/features/groups/data/nmd_api_client.dart`), base URL `https://fenna.tech/api/nmd` (default in both `lib/core/config/app_env.dart` and the client constructor), bearer token per group
- **Errors:** the client throws `NmdApiException` (`lib/features/groups/models/group_models.dart`); controllers catch it. No Result type
- **Flavors:** `dev`, `beta`, `prod`, `demo`. Android: `productFlavors` (dimension `env`) in `android/app/build.gradle.kts`; iOS: per-flavor build configurations (`Debug-<flavor>`, `Release-<flavor>`, `Profile-<flavor>`) with `ios/Flutter/<Config>-<flavor>.xcconfig` setting the bundle ID, and shared schemes named after each flavor. IDs: `prod` keeps `tech.fenna.NavigateMyDay` / `tech.fenna.navigatemyday`; the others append `.dev` / `.beta` / `.demo`. Config is read via `String.fromEnvironment` in `lib/core/config/app_env.dart` (`APP_FLAVOR` plus the keys in `.env.example`), supplied by `--dart-define-from-file=env/<flavor>.json` (copy `env/<flavor>.example.json` to `env/<flavor>.json`; real files are gitignored). Android release signing reads untracked `android/key.properties` (template: `android/key.properties.example`) and falls back to debug signing when it is absent
- **IDs:** iOS bundle ID `tech.fenna.NavigateMyDay`; Android `applicationId`/namespace `tech.fenna.navigatemyday`. Android release signs with `android/key.properties` when present, else the debug config
- **Theme:** `lib/core/theme/app_theme.dart`: `AppPalette` `ThemeExtension` (light/dark semantic colors), `AppTextStyles`, `AppTheme.light/dark`. Widgets still contain 66 lines with hard-coded `Color(0x…)`/`Colors.*` and 203 lines with literal `EdgeInsets`; there are no spacing, radius or type-size tokens (counts: `docs/legacy-inventory.md`)
- **l10n:** none. No `flutter_localizations`/`intl`, no `.arb` files; 102+ lines with literal user-facing strings across 17 files (lower bound; pattern in `docs/legacy-inventory.md` §4)
- **Dates:** formatted by hand (`padLeft`, 12-hour AM/PM built manually, e.g. `lib/features/groups/group_detail_page.dart`); no `intl`. Events (M2) uses the decided target; see Current vs target.
- **Tests:** `flutter_test` widget tests under `test/features/<feature>/`, plus `test/widget_test.dart`; fake HTTP in `test/features/groups/nmd_api_client_test.dart`. No fixtures dir, fakes, goldens, or `integration_test/`

### Current vs target

| Area | Current (legacy code) | Prescribed elsewhere in CLAUDE.md / options | Decision |
|---|---|---|---|
| State management | `ChangeNotifier` + `ListenableBuilder`, constructor-passed | Not specified (template example: Riverpod 2 + codegen) | DECIDED (2026-11-15, M2): Riverpod 2 + codegen (`flutter_riverpod`, `riverpod_annotation`, `riverpod_generator`, `build_runner`), adopted feature by feature as each is migrated; `ProviderScope` at the root; unmigrated features keep their `ChangeNotifier` until their task |
| Routing | `IndexedStack` + imperative `Navigator` | Not specified (template example: go_router) | TARGET? ask Marcus |
| Architecture / folders | `lib/features/<f>/{models,widgets,controllers,data}`, `lib/core/` | `lib/data/` data layer owned by `api-integrator`; `lib/data/fakes/`; `lib/theme/`; `lib/l10n/` | DECIDED (2026-11-15, M2): repositories/interfaces in `lib/data/<domain>/`, fakes in `lib/data/fakes/`; UI and state stay in `lib/features/<feature>/`. (`lib/theme/`, `lib/l10n/` decided in M5) |
| Models | Hand-written `copyWith`/JSON | freezed + json_serializable | DECIDED (2026-11-15, M2): freezed + json_serializable (+ `build_runner`); generated files committed, never hand-edited |
| HTTP | `dart:io` `HttpClient` in `lib/features/groups/data/` | Not specified (template example: dio + interceptors in `lib/data/http/`) | TARGET? ask Marcus |
| Errors | Throws `NmdApiException` to controllers | Repositories return a Result type; no transport exceptions reach the UI | TARGET? ask Marcus |
| Repositories | None; controllers call the client directly | Repositories in `lib/data/` | TARGET? ask Marcus |
| Flavors / env | None; `String.fromEnvironment` with defaults | dev / beta / prod via `--dart-define-from-file=env/<flavor>.json`; demo flavor for fakes | DECIDED (2026-11-15): flavors `dev`, `beta`, `prod`, `demo`; config via `--dart-define-from-file=env/<flavor>.json`; IDs get `.dev`/`.beta`/`.demo` suffixes, prod keeps the current IDs (M1) |
| Theme tokens location | `lib/core/theme/app_theme.dart` | `lib/theme/` | TARGET? ask Marcus |
| Hard-coded colors/spacing | 66 color-literal lines, 203 `EdgeInsets` lines, no spacing tokens | No hard-coded colors or spacing in widgets | TARGET? ask Marcus |
| l10n | None; literal strings | `lib/l10n/*.arb`, no hard-coded user-facing strings | TARGET? ask Marcus |
| Dates | Hand-rolled formatting, local `DateTime` | Store UTC, format with `intl` (locale, 24-hour setting) | DECIDED (2026-11-15, M2): add `intl` (not `flutter_localizations`/`.arb`, which is M5); store UTC, convert to local for display, format with `DateFormat` honoring the 24-hour setting |
| Sample data | In production model/controller files (events, home, places, groups, settings) | Only in `test/fixtures/` + `lib/data/fakes/` via the dev/demo flavor | DECIDED (2026-11-15, M2): fakes in `lib/data/fakes/` backed by `test/fixtures/`, wired in only for the demo flavor and tests; other flavors get no sample data |
| Persistence | None (in-memory) | Not specified (`docs/technical-architecture.md` describes Keychain storage) | TARGET? ask Marcus |
| Android release signing | Debug signing config | Not specified; signing changes need Marcus's approval | DECIDED (2026-11-15): release keystore read from untracked `android/key.properties` (example file tracked); falls back to debug signing when absent (M1) |

## Commands

```bash
flutter pub get
# Codegen (freezed, json, riverpod). Generators are scoped in build.yaml; provider files must not
# import Flutter widgets/material, or the build hangs (see the comment in build.yaml).
dart run build_runner build --delete-conflicting-outputs
dart format .
flutter analyze
flutter test

# One-time: create real env files from the templates (gitignored), then fill in values
for f in dev beta prod demo; do cp env/$f.example.json env/$f.json; done

flutter run --flavor dev --dart-define-from-file=env/dev.json   # flavors: dev | beta | prod | demo
flutter build appbundle --flavor prod --dart-define-from-file=env/prod.json
flutter build ipa --flavor prod --dart-define-from-file=env/prod.json
# beta/demo/dev builds: same commands with --flavor <flavor> and env/<flavor>.json
```

Not available yet: no `integration_test/` directory (real `env/<flavor>.json` files are local and untracked). Update this section when they are added.

A change is "done" only when `flutter analyze` is clean and the relevant tests pass.

## Hard rules (all agents)

- No secrets, client secrets, or unrestricted API keys in the repo. Mobile apps are public clients.
- Do not edit generated files (`*.g.dart`, `*.freezed.dart`). Regenerate them instead.
- Do not upgrade dependencies or the Flutter SDK unless that is the task.
- Do not touch signing config, bundle IDs, or OAuth registrations without Marcus's approval.
- Beta builds: every user-visible change gets a `CHANGELOG.md` entry under `## [Unreleased]`.
- No sample or storyboard data in production code paths. It lives in `test/fixtures/` and `lib/data/fakes/` only, wired in through the dev/demo flavor or tests.
- Dates: store in UTC, convert to the user's timezone only for display, format with `intl` (respecting locale and the 24-hour setting), and map each provider's all-day semantics explicitly (Google's end date is exclusive).
- Do not treat `docs/legacy/` as current context. Do not add new code that follows legacy patterns (in-memory sample data, hand-rolled date formatting, hard-coded strings and colors), even next to existing legacy code.
