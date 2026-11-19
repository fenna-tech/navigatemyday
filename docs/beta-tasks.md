# Beta tasks

The beta release queue, worked like `docs/tasks.md` (same status values, subtask format, Log and rules; see that file's header). `/next` reads `docs/tasks.md` first, then this file; `/task <ID>` finds an ID in either. Series `BT` (beta). Bugs found in a beta go to `docs/tasks.md` as `B<n>` tasks and ship in the next beta.

Each beta ships one `vX.Y.Z` tag: `scripts/release_tag.sh` tags `origin/main`, and CI uploads iOS to TestFlight and Android to Play internal testing. Version = tag without `v`; build number / version code = `git rev-list --count <tagged commit>` (`docs/release.md`). Nothing is tagged without Marcus's `APPROVED TO RELEASE`.

## Queue

| ID | Task | Branch | Depends on | Status |
|---|---|---|---|---|
| BT1 | Android CI: Play internal testing upload on the release tag | `misc/android-play-release` | — | DONE |
| BT2 | Beta 1 (v0.3.0): release prep, tag, TestFlight + Play internal | `misc/release-0.3.0` | BT1, B1, B2, B3 | DONE |
| BT3 | iOS CI on Xcode 27 (`xcode-27` runner): TestFlight upload from CI on the release tag | `misc/ios-ci-xcode27` | — | DONE |
| BT4 | Beta 1.1 (v0.3.2 patch): Beta 1 fixes, release prep, tag, CI iOS (external TestFlight) + CI Android | `misc/release-0.3.2` | BT3, B5, B6, B7, B8, B9, B10, B11, B12, R11 | TODO |

## Decisions for Beta 1 (Marcus, 2026-11-17)
- Version: `minor` → **v0.3.0** (last tag v0.2.0).
- Platforms: iOS (TestFlight) and Android (Play internal testing), both from CI on the same tag. Android CI is wired up first (BT1); approved as an approach, Marcus reviews the workflow in BT1's PR.
- Testers: **internal only** on iOS (App Store Connect team, no Beta App Review); Play internal testing list on Android.
- No separate device-QA task before tagging: the beta is the QA pass. Device checks left open by R10 (a11y section 8) and B1 (connect speed on iPhone, Android consent) go into the tester notes; findings become `B<n>` tasks for Beta 2.
- Android signing and console setup are done (Marcus, 2026-11-17): upload key (`android/upload-keystore.jks`, alias `upload`, untracked), Play App Signing enrolled with a manual upload (0.2.0 / version code 735), three Android OAuth clients and the Places key restriction (`docs/integrations/google.md`). GitHub environment `playconsole` holds `PLAY_SERVICE_ACCOUNT_JSON_B64`, `ENV_PROD_JSON_B64`, `ANDROID_UPLOAD_KEYSTORE_B64`, `ANDROID_KEYSTORE_PASSWORD` (the key password equals the store password; alias `upload`).

### BT1: Android CI (Play internal testing)
- **Goal:** pushing a `vX.Y.Z` tag also builds a signed AAB and uploads it to Play **internal** testing, mirroring `.github/workflows/ios-testflight.yml`.
- **Decided (PM, 2026-11-17):**
  - New workflow `.github/workflows/android-play.yml`, separate from the iOS one (a failure on one platform never blocks the other). Same triggers: tag push `v[0-9]+.[0-9]+.[0-9]+`, and `workflow_dispatch` with `tag` (existing tag) plus `upload` (boolean, default `true`; `false` = build only, a dry run that uploads nothing). Same concurrency pattern and `permissions: contents: read`.
  - Jobs: `checks` (pub get, analyze, test; same as iOS) → `android` on `ubuntu-latest`, `environment: playconsole`. It checks the tagged commit is an ancestor of `origin/main` (same message as iOS), derives version name (tag without `v`) and version code (`git rev-list --count HEAD`), writes `env/prod.json` from `ENV_PROD_JSON_B64` (same validation as iOS: valid JSON, `APP_FLAVOR` = `prod`, no values printed), decodes `ANDROID_UPLOAD_KEYSTORE_B64` to `android/upload-keystore.jks` and writes `android/key.properties` (`storeFile=upload-keystore.jks`, `keyAlias=upload`, both passwords from `ANDROID_KEYSTORE_PASSWORD`), runs `flutter build appbundle --release --dart-define-from-file=env/prod.json --build-name <v> --build-number <n>`, checks the AAB is signed with the upload key SHA-1 `28:73:64:1D:B0:A1:2A:B4:56:00:99:32:5D:5B:5D:FC:A3:63:43:61` (`keytool -printcert -jarfile`), then uploads.
  - Java 17 (`actions/setup-java`, temurin) and the same pinned `subosito/flutter-action` and Flutter version as iOS. Upload with `r0adkll/upload-google-play` pinned to its current release by SHA (`gh api repos/r0adkll/upload-google-play/releases/latest`), `packageName: tech.fenna.navigatemyday`, `track: internal`, `status: completed`, service account JSON decoded from `PLAY_SERVICE_ACCOUNT_JSON_B64` into the runner temp dir. Keystore, key.properties and JSON are deleted in an `always()` step.
  - Job summary like iOS (tag, version, version code, commit). The AAB is kept as a workflow artifact for 7 days.
  - No change to `scripts/release_tag.sh`, `pubspec.yaml`, `android/app/build.gradle.kts` (it already reads `key.properties`) or the iOS workflow.
  - Docs: `.claude/release.md` targets become `ios-asc, android-play` with the `playconsole` environment and secret names; `docs/release.md` gets an Android section (what the workflow does, secrets by name, the dry-run input, version code rule, the 735 manual upload, "Only releases with status draft may be created on draft app" → switch `status` to `draft` until the app leaves draft, re-running a tag). The title becomes "Releasing to TestFlight and Play".
- **Subtasks:**
  - [x] **BT1-1** `android-play.yml` · agent: release-manager (setup mode) · files: `.github/workflows/android-play.yml` · depends on: —
    Done: workflow with preflight/checks/android jobs, SHA-1 signing check, r0adkll v1.1.5 pinned by SHA (a24a9f5)
  - [x] **BT1-2** Runbook and release config · agent: docs-writer · files: `docs/release.md`, `.claude/release.md` · depends on: BT1-1
    Done: runbook retitled, Android section (secrets by name, signing check, dry run, draft-app fix), targets ios-asc + android-play (3ec0d51)
  - [x] **BT1-3** Validate (`actionlint` or YAML parse, `bash -n` on run steps) → integration-verifier (release config: secrets by name, no secret printed or committed, signing matches `docs/integrations/google.md`) → code-reviewer → final-reviewer → PR · agent: PM · files: — · depends on: BT1-1, BT1-2
    Done: YAML + bash -n pass; integration-verifier READY and code-reviewer APPROVE at 1649c0a; final-reviewer READY at 0993684; PR #49
  - After merge (Marcus): Actions → **Android Play** → Run workflow with tag `v0.2.0` and `upload: false` to prove the build and signing on CI.

### BT2: Beta 1 (v0.3.0)
- **Goal:** v0.3.0 on TestFlight (internal testers) and Play internal testing, with tester notes.
- **Flow:** integration-verifier (release check, Google and Microsoft) → release-manager (release mode) on `misc/release-0.3.0` → final-reviewer → PR → Marcus merges → Marcus says `APPROVED TO RELEASE` → PM runs `scripts/release_tag.sh minor --dry-run`, then `scripts/release_tag.sh minor` → both workflows run → Marcus pastes the notes into TestFlight "What to Test" and checks the Play internal release.
- **Subtasks:**
  - [x] **BT2-1** Release check, Google and Microsoft (first run NOT READY, see above; rerun after B2) (config consistency, scopes, client ids in `env/prod.json`, Android SHA-1s, no debug flags) · agent: integration-verifier · files: — · depends on: —
    Done: rerun READY at e95bde3 (B2 redirect fix verified; portal items for Marcus below) (e95bde3)
  - [x] **BT2-2** Release prep: `CHANGELOG.md` `## [Unreleased]` → `## [0.3.0] - <date>` with a fresh `## [Unreleased]`; `release/notes-0.3.0.md` (TestFlight "What to Test" under 4000 characters, Play "What's new" under 500 characters; what's new = the v2 redesign and B1; what to test = concrete steps incl. the R10 a11y device checks and B1's connect speed / Android consent; known issues); prove `flutter build ipa` and `flutter build appbundle` with `env/prod.json`. No `pubspec.yaml` bump · agent: release-manager (release mode) · files: `CHANGELOG.md`, `release/notes-0.3.0.md` · depends on: BT2-1
    Done: CHANGELOG split into 0.3.0 (34) and 0.2.0 (60); notes 3153/209 chars; `flutter build appbundle` and `flutter build ipa` pass with prod at 8d6d508; signed archive carries `keychain-access-groups` `Q6VDNMF2TC.com.microsoft.adalcache` (c16ce73)
  - [ ] **BT2-3** final-reviewer → PR → (Marcus merges, `APPROVED TO RELEASE`) → tag `v0.3.0` → watch both workflows · agent: PM · files: — · depends on: BT2-2
- **Release check (BT2-1, 2026-11-17): NOT READY.** Android MSAL redirect exists only for the debug key (`AndroidManifest.xml` BrowserTabActivity, `msal_client.dart`); CI signs with the upload key and Play re-signs with the Play App Signing key, so Microsoft sign-in fails on Play builds. Expected signature hashes (computed from `docs/integrations/google.md` SHA-1s, to confirm): upload `KHNkHbChKrRWAJkyXVtd/KNjQ2E=` (corrected in the rerun; the value first written here was a typo), Play `BPrkAjDLqU+WO2zZgHKNZi+6qKE=`. Everything else passed.
- **Decided (Marcus, 2026-11-17):** fix before Beta 1 as `B2` (`docs/tasks.md`); BT2 waits for B2 to merge, then reruns BT2-1. Stale `GOOGLE_MAPS_API_KEY` and `GOOGLE_ANDROID_CLIENT_ID` in `env/prod.json` stay for now (unused; later cleanup, Marcus re-uploads `ENV_PROD_JSON_B64`).
- **Decided (Marcus, 2026-11-17):** the Riverpod 3 / freezed 4 / drift 2.35 bump on `main` (`b7ab907`) left stale generated code, so `main` fails analyze/tests and CI would fail on any tag. Beta 1 waits for B3 (the migration) to merge; no revert.
- **Release check rerun (BT2-1, 2026-11-17): READY.** Unverifiable from the repo, for Marcus to confirm before the tag: (1) Entra Android redirects `msauth://tech.fenna.navigatemyday/GrnXjN3CEbJYHbfz92yh9UJEtOc%3D`, `…/KHNkHbChKrRWAJkyXVtd%2FKNjQ2E%3D`, `…/BPrkAjDLqU%2BWO2zZgHKNZi%2B6qKE%3D` and iOS `msauth.tech.fenna.navigatemyday://auth`; (2) Entra supported account types = any org directory + personal accounts; (3) Play App Signing SHA-1 `04:FA:E4:…:A8:A1` and Google Android OAuth clients for Play, upload and debug SHA-1s; (4) Keychain Sharing on the App ID. Device checks (Microsoft personal/work on a Play build, Google sign-in/refresh) go in the tester notes. **Confirmed (Marcus, 2026-11-17):** items 1–4 all in place.
- **Marcus, before the tag:** (done, Marcus 2026-11-17) internal testers added in App Store Connect (TestFlight → Internal Testing) and a Play internal testers email list on the internal track.

### BT3: iOS CI on Xcode 27
- **Superseded (Marcus, 2026-11-18, reversed 2026-11-19):** iOS builds were to go local on Xcode 27 because `macos-26` only has Xcode 26.6 / iOS 26.5 SDK (ITMS-90725: iOS 27 SDK required from April 2027). That plan never ran.
- **Decided (Marcus, 2026-11-19):** iOS release builds stay on GitHub Actions; TestFlight uploads come from CI on the tag. BT3 is rewritten in place (no new BT ID).
  - Runner: GitHub-hosted `xcode-27` image (still labelled preview: possible queueing or instability; arm64, macOS 27, Xcode 27.0 / 27.1 default / 27.2, all release builds, iOS 27.x SDKs; `actions/runner-images` `images/macos/xcode-27-arm64-Readme.md`, image 20261104). `macos-26` stops being used for iOS.
  - Xcode pinned to **27.2** exactly (`/Applications/Xcode_27.2.app`, build 27B52, iOS 27.2 SDK); the job fails fast, listing installed versions, when that path is missing or `xcodebuild -version` is not 27.2.
  - `workflow_dispatch` gains `upload` (boolean, default `true`); `false` builds, archives and signs but uploads nothing (mirrors `android-play.yml`).
  - Validation: after merge the PM runs **iOS TestFlight** on `main` with tag `v0.3.1` and `upload: false`, and reports the result (Marcus approved the run, 2026-11-19).
  - Android workflow (B10 memory limits, analyze-only on tags) is untouched.
- **Subtasks:**
  - [x] **BT3-1** Workflow on `xcode-27`, Xcode 27.2 pin with fail-fast, `upload` input; runbook and release config updated · agent: release-manager (setup mode) · files: `.github/workflows/ios-testflight.yml`, `docs/release.md`, `.claude/release.md` · depends on: —
    Done: `xcode-27` runner, Xcode 27.2 + iOS 27 SDK fail-fast, `DEVELOPER_DIR`, `upload` input (dry run exports a plist copy with destination=export, uploadSymbols=false); runbook updated; `.claude/release.md` needed no change (2dc6d41, 3814e78, 9e2e922)
  - [x] **BT3-2** Static validation (YAML parse / actionlint, `bash -n` on run steps) → integration-verifier (release check: signing, secrets by name, nothing printed or committed) → code-reviewer → final-reviewer → PR · agent: PM · files: — · depends on: BT3-1
    Done: YAML + bash -n pass; integration-verifier READY and code-reviewer APPROVE at 9e2e922; final-reviewer READY at b7f1976; PR #64
  - After merge (PM, approved): dry run `v0.3.1`, `upload: false`.
    Done: run 44601912474 on `xcode-27`: Xcode 27.2, iphoneos SDK 27.2, version 0.3.1 build 814, ARCHIVE + EXPORT SUCCEEDED with cloud signing, nothing uploaded (first attempt refused: `testflight` lacked the `main` branch rule; Marcus added it)
- **Acceptance:** a pushed `vX.Y.Z` tag builds on `xcode-27` with Xcode 27.2 and uploads to TestFlight; a missing Xcode 27.2 fails the job before building; `upload: false` uploads nothing; docs match the workflow; Android workflow unchanged.

### BT4: Beta 1.1 (v0.3.2 patch)
- **Decided (Marcus, 2026-11-18):** fix the Beta 1 findings and release them as a patch, v0.3.2: B5 (ITMS-90683), B6–B9 (groups error, calendar restore and Home status, nav pill, leave-by), B10 (Android CI), B11 (auto-start navigation + setting), B12 (Siri/CarPlay next stop refreshed in the background) and R11 (Settings polish + disconnect).
- **Decided (Marcus, 2026-11-18):** v0.3.2 goes to **external** TestFlight testers on iOS (not only internal). External builds need Beta App Review, so release prep also covers: Beta App Information in App Store Connect (beta app description, feedback email, marketing and privacy policy URLs), Beta App Review contact details and notes (how to get past sign-in: the app works without an account; Google/Microsoft calendars are optional), the export-compliance answer, an external testers group, and "What to Test" written for people outside the team. release-manager drafts the texts in `release/notes-0.3.2.md`; Marcus enters them and submits for review. Allow about a day for the first review.
- **Flow:** after every dependency merges: integration-verifier release check (Google and Microsoft: B7 changes session restore) → release-manager release mode on `misc/release-0.3.2` (merge the CHANGELOG `[0.3.2]` entry B5 added with the fixes, `release/notes-0.3.2.md` with what's fixed and what to retest) → final-reviewer → PR → Marcus merges → `APPROVED TO RELEASE` → `scripts/release_tag.sh patch` (iOS TestFlight and Android Play both from CI on the tag; decided by Marcus 2026-11-19, replacing the local iOS command).
- **Acceptance:** v0.3.2 on TestFlight with no ITMS-90683/90725 and on Play internal testing; the tester notes list the fixes to retest.

## Log

| Date | Task | Event | PR |
|---|---|---|---|
| 2026-11-17 | BT1, BT2 | Queued: Beta 1 = v0.3.0 on iOS + Android, Android CI first, internal testers, no pre-tag device QA | |
| 2026-11-17 | BT1 | Started on `misc/android-play-release` | |
| 2026-11-17 | BT1 | Ready for review (integration-verifier READY, code-reviewer APPROVE, final-reviewer READY; static only, dry run after merge) | https://github.com/mfan88/nmd/pull/49 |
| 2026-11-17 | BT1 | Merged (PR #49) | https://github.com/mfan88/nmd/pull/49 |
| 2026-11-17 | BT2 | Started on `misc/release-0.3.0`; tester lists confirmed set up | |
| 2026-11-17 | BT2 | Blocked on B2: release check found no MSAL redirect for Android upload/Play keys | |
| 2026-11-17 | BT2 | B2 open as PR #50; also waits for B3 (Riverpod 3 migration), Marcus's call | https://github.com/mfan88/nmd/pull/50 |
| 2026-11-17 | BT2 | Unblocked: B2 (PR #50) and B3 (PR #51) merged; resumed, BT2-1 rerun | |
| 2026-11-17 | BT2 | BT2-1 READY, Marcus confirmed portal items; BT2-2 release prep done (c16ce73) | |
| 2026-11-17 | BT2 | Ready for review: release check READY, changelog + tester notes, prod builds pass, final-reviewer READY; tag after merge and APPROVED TO RELEASE | https://github.com/mfan88/nmd/pull/52 |
| 2026-11-17 | BT2 | PR #52 merged; tagged v0.3.0 (dbfaca8, build 809). Android failed on a Flutter SDK download (re-run); iOS failed in Xcode 26.6 SPM resolution → B4, then v0.3.1 | https://github.com/mfan88/nmd/pull/52 |
| 2026-11-18 | BT2 | v0.3.1 tagged (e1c79cb, build 814): iOS TestFlight upload succeeded (B4 confirmed); ITMS-90683 → B5, ITMS-90725 → iOS builds go local. Android v0.3.0 and v0.3.1 builds died on the runner → B10, then re-run v0.3.1 | |
| 2026-11-18 | BT2 | Done: Beta 1 = v0.3.1 on TestFlight; Android follows in BT4 after B10 | |
| 2026-11-18 | BT3, BT4 | Queued: local iOS releases; Beta 1.1 = v0.3.2 patch with B5–B10 and R11 | |
| 2026-11-18 | BT4 | B11 added to the v0.3.2 patch | |
| 2026-11-18 | BT4 | B12 added; v0.3.2 is an external TestFlight release (Beta App Review) | |
| 2026-11-19 | BT3 | Rewritten (Marcus): iOS back on CI on the `xcode-27` runner, Xcode 27.2 pinned, upload on the tag; BT4 ships iOS from CI. Started on `misc/ios-ci-xcode27` | |
| 2026-11-19 | BT3 | Ready for review (integration-verifier READY, code-reviewer APPROVE, final-reviewer READY; static only, dry run v0.3.1 upload=false after merge) | https://github.com/mfan88/nmd/pull/64 |
| 2026-11-19 | BT3 | Merged (PR #64); `testflight` environment gained the `main` branch rule (Marcus); dry run v0.3.1 upload=false passed on `xcode-27` / Xcode 27.2 (run 44601912474) | https://github.com/mfan88/nmd/pull/64 |
