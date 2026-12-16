# Releasing to TestFlight and Play

Pushing a version tag builds the apps on GitHub Actions and uploads them: iOS to TestFlight, Android to Google Play internal testing. Nothing is uploaded from a laptop, and nothing is committed to `main` during a release. The two platforms run as independent workflows from the same tag. A failure on one never blocks the other.

- iOS workflow: `.github/workflows/ios-testflight.yml`
- Android workflow: `.github/workflows/android-play.yml`
- Tag script: `scripts/release_tag.sh` (tests: `scripts/test_release_tag.sh`)
- Export settings: `ios/ExportOptions.plist`

## How a release works

1. You run `scripts/release_tag.sh minor` (see below). It creates an annotated tag `vX.Y.Z` on `origin/main` and pushes only that tag.
2. The tag push starts two workflows. They run side by side and do not wait for each other.
   - **iOS TestFlight** (`ios-testflight.yml`):
     - `ios` (`xcode-27` runner image, Xcode 27.2): checks the tagged commit is on `main`, derives the version, runs `flutter pub get` and `flutter analyze` (Flutter 3.47.9), writes `env/prod.json` and the API key from secrets, runs `flutter build ios --release --no-codesign`, then `xcodebuild archive` and `xcodebuild -exportArchive`. Signing is cloud-managed by Xcode through the App Store Connect API key (`-allowProvisioningUpdates`); the export uses `destination = upload`, which uploads straight to App Store Connect.
   - **Android Play** (`android-play.yml`):
     - `preflight`: checks the tag is `vMAJOR.MINOR.PATCH`.
     - `android` (Ubuntu runner, environment `playconsole`): checks the tagged commit is on `main`, derives the version, runs `flutter pub get` and `flutter analyze`, writes `env/prod.json` and the upload keystore (`android/key.properties`) from secrets, writes CI-only Gradle memory limits to `~/.gradle/gradle.properties` (see below), runs `flutter build appbundle --release`, checks the bundle is signed with the upload key, keeps the bundle as a workflow artifact, then uploads it to the internal testing track with `r0adkll/upload-google-play`.
   Release tags run `flutter analyze` only. The CI workflow (`.github/workflows/ci.yml`) runs the full test suite on every pull request, so merge only when it is green.
3. The iOS build appears in App Store Connect under TestFlight after processing (usually 5 to 20 minutes). Add the tester notes in the "What to Test" field by hand.
4. The Android build appears in Play Console under Testing, **Internal testing**, after processing (a few minutes).

### Version and build number

| Field | Platform | Value |
|---|---|---|
| `CFBundleShortVersionString` (version) | iOS | the tag without `v`: `v0.2.0` becomes `0.2.0` |
| `CFBundleVersion` (build number) | iOS | `git rev-list --count <tagged commit>` |
| `versionName` | Android | the tag without `v`: `v0.2.0` becomes `0.2.0` |
| `versionCode` | Android | `git rev-list --count <tagged commit>` (same number as the iOS build number) |

- `pubspec.yaml` `version:` is not used for releases and is not changed. The workflows pass `--build-name` and `--build-number`.
- The build number grows with every commit on `main`, so a later tag always has a higher number. App Store Connect needs a build number that is unique for a version and higher than earlier uploads of that version.
- Play needs a `versionCode` higher than every earlier upload. The first Play upload (0.2.0, versionCode 735) was made by hand to enroll Play App Signing. Every CI tag on a later `main` commit is higher than that.
- Re-running the same tag produces the same build number. That is fine after a failed upload, and rejected after a successful one.
- The first release tag is `v0.1.0` whatever magnitude you pass. After that: `major` gives `X+1.0.0`, `minor` gives `X.Y+1.0`, `patch` gives `X.Y.Z+1`.

## Releasing

Before tagging: the work you want in the build is merged to `main`, and for a beta, the changelog and tester notes are ready.

```bash
scripts/release_tag.sh minor --dry-run   # show the plan, create nothing
scripts/release_tag.sh minor             # asks "Create and push vX.Y.Z? [y/N]"
scripts/release_tag.sh patch --yes       # no prompt
```

The script fetches `origin main` and tags the resolved `origin/main` commit regardless of your checked-out branch or uncommitted changes (it never touches your working tree). Existing tags are read from origin (`git ls-remote`), not from local tags. The tag targets the main SHA fetched at that moment; a push to `main` afterwards is not included. It prints the current tag, the new tag, the target commit and the build number CI will use. It refuses when `origin/main` already carries a release tag, when the new tag already exists locally or on origin, or on bad arguments. If the push fails, it deletes the local tag again.

Watch both runs in the repository's Actions tab (**iOS TestFlight** and **Android Play**). The job summary of each shows tag, version, build number or version code, and commit.

## Re-running a tag

If a workflow failed (for example a missing secret) and you have fixed the cause, re-run it without moving the tag. The rule is the same for both platforms: run it from `main` only (the job refuses other branches), and enter the existing tag (`v0.2.0`). The workflow checks out that tag, so the code is the same as before.

- iOS: Actions, **iOS TestFlight**, **Run workflow**, enter the tag. Set `upload` to false for a dry run (see below).
- Android: Actions, **Android Play**, **Run workflow**, enter the tag. See the Android section below.

"Run workflow" only appears once the workflow file is on the default branch, and the workflow file used is the one on `main`, so a fix to a workflow itself must be merged first.

### iOS dry run

To build, archive and sign without uploading anything: Actions, **iOS TestFlight**, **Run workflow**, branch `main`, enter an existing `tag`, set `upload` to false. The default is true, and tag pushes always upload.

The dry run still runs `xcodebuild archive` and `xcodebuild -exportArchive` with cloud-managed signing, so signing is validated. The export uses a temporary copy of `ios/ExportOptions.plist` with `destination` set to `export` and `uploadSymbols` set to `false` (the committed file is not changed), so the build stays on the runner and no symbols are uploaded. The job summary says "Dry run: built and signed, not uploaded" instead of "Uploaded to App Store Connect".

Do not delete and re-push a tag that has already uploaded a build; create a new release instead.

## One-time setup

### 1. App Store Connect API key

1. App Store Connect, **Users and Access**, **Integrations**, **App Store Connect API**.
2. Create a key with the **Admin** role. Admin is needed so Xcode can create and manage the cloud-managed distribution certificate and profiles.
3. Download the `.p8` file. Apple lets you download it once; keep it in your password manager.
4. Note the **Key ID** and the **Issuer ID** (shown at the top of the keys page).

### 2. GitHub environment, secrets and tag protection

1. Settings, Environments, **New environment**: `testflight`.
2. In that environment, under **Deployment branches and tags**, choose "Selected branches and tags" and add two rules: a tag rule `v*`, and a branch rule `main`. The branch rule is needed for manual runs, which GitHub checks against `main`. Optionally add a required reviewer so each upload needs approval.
3. Add the four secrets to the **environment** (Environment secrets, not repository secrets):

| Secret | Value |
|---|---|
| `ASC_KEY_ID` | the Key ID |
| `ASC_ISSUER_ID` | the Issuer ID |
| `ASC_KEY_P8_B64` | `base64 -i AuthKey_XXXX.p8 \| pbcopy` |
| `ENV_PROD_JSON_B64` | `base64 -i env/prod.json \| pbcopy` (your real, filled-in prod env file; `APP_FLAVOR` must be `prod`) |

Android: create a second environment, `playconsole`, the same way. Use the same deployment rules: tag `v*` and branch `main`. Add these four secrets to the **playconsole** environment:

| Secret | Value |
|---|---|
| `PLAY_SERVICE_ACCOUNT_JSON_B64` | base64 of the Play service account key JSON |
| `ENV_PROD_JSON_B64` | base64 of `env/prod.json` (`APP_FLAVOR` must be `prod`) |
| `ANDROID_UPLOAD_KEYSTORE_B64` | base64 of `android/upload-keystore.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | the keystore password. It is also the key password, and the key alias is `upload`. It is written to a Java `.properties` file; the workflow escapes backslashes, but do not add leading or trailing spaces. |

4. Settings, Rules, Rulesets, **New tag ruleset**: target tags matching `v*`, restrict creations, deletions and updates so only maintainers can create or delete release tags. Anyone who can push a `v*` tag can start an upload.

No certificates or provisioning profiles go into secrets. Update `ENV_PROD_JSON_B64` whenever `env/prod.json` changes (in the `testflight` environment for iOS, and in `playconsole` for Android).

### 3. Prerequisites in the Apple Developer account

- The **CarPlay Driving Task** entitlement (`com.apple.developer.carplay-driving-task`, in `ios/Runner/Runner.entitlements`) is approved and enabled on the App ID `tech.fenna.navigatemyday`. Without it, archive or export fails with a provisioning profile error.
- An app record for `tech.fenna.navigatemyday` exists in App Store Connect.
- `ios/Podfile` and `ios/Podfile.lock` are committed on `main` (the CocoaPods integration). The workflow stops with a clear message if the Podfile is missing.

### 4. Runner image

The `ios` job runs on the GitHub-hosted `xcode-27` image (macOS 27, arm64; image list: `images/macos/xcode-27-arm64-Readme.md` in actions/runner-images) and selects Xcode 27.2 explicitly (`XCODE_VERSION` in the workflow).

- **Why Xcode 27:** App Store Connect's ITMS-90725 notice on the v0.3.1 upload (2026-11-18) said uploads must be built with the iOS 27 SDK from April 2027; that date comes from that notice. Xcode 27.2 ships the iOS 27 SDK.
- **What the "Select Xcode" step checks:** `/Applications/Xcode_27.2.app` exists, `xcodebuild -version` reports exactly `Xcode 27.2`, and the iphoneos SDK has major version 27. It also exports `DEVELOPER_DIR` so later steps use that Xcode. Any mismatch fails the job before the build.
- **Preview image:** GitHub labels the `xcode-27` image "preview". Jobs can queue longer than usual and the image contents can change. If the runner is unavailable on release day, wait and re-run the tag later with **Run workflow** (see "Re-running a tag"). Nothing needs to be re-tagged.
- **Changing the version:** when GitHub updates the image (for example to Xcode 27.3), check its readme for the installed versions, then change `XCODE_VERSION` in the workflow (and the expected version in this section). If GitHub removes 27.2, the step fails and lists the installed Xcode versions. When the image leaves preview or is renamed, update `runs-on` too.
- Nothing is uploaded from a laptop, whatever Xcode is installed there.

## Android (Play internal testing)

### Environment and secrets

The `android` job uses the GitHub environment `playconsole`. Its secrets are in that environment (Environment secrets, not repository secrets). The names are:

| Secret | Holds |
|---|---|
| `PLAY_SERVICE_ACCOUNT_JSON_B64` | the Play service account key JSON, base64-encoded |
| `ENV_PROD_JSON_B64` | `env/prod.json`, base64-encoded (`APP_FLAVOR` must be `prod`) |
| `ANDROID_UPLOAD_KEYSTORE_B64` | the upload keystore file, base64-encoded |
| `ANDROID_KEYSTORE_PASSWORD` | the keystore password. The key password is the same, and the key alias is `upload` |

The workflow writes the keystore and `android/key.properties` only for the run and removes them at the end, including after a failed run.

### Signing check

Gradle reads `android/key.properties`. If that file is missing, Gradle signs the release with the debug key and does not fail. So the job reads the SHA-1 of the signing certificate in the built bundle and stops unless it matches the upload key's SHA-1 set in the workflow. A debug-signed bundle fails the job before anything is uploaded. The same upload-key SHA-1 is registered for the Android OAuth client (see `docs/integrations/google.md`).

### Gradle memory on CI

The `ubuntu-latest` runner has limited RAM, but `android/gradle.properties` asks for an 8 GB Gradle heap (kept for local builds). The step "Limit Gradle memory for the CI runner" writes `~/.gradle/gradle.properties` (`-Xmx3g`, metaspace 768m, Kotlin compiled in-process so there is no separate Kotlin daemon, 2 workers, no Gradle daemon), which overrides the project file on CI only. It also prints `free -h` and `df -h`.

### Gradle cache

The step "Restore the Gradle cache" (`gradle/actions/setup-gradle`, basic provider) restores `~/.gradle/caches` and `~/.gradle/wrapper`, so the build doesn't fetch every dependency from Maven Central again. Maven Central once answered 429 Too Many Requests and failed a release (MAR-158).

A tag run can only read caches saved on `main`, never one saved by an earlier tag. So the release job only reads the cache, and the **Android Gradle cache** workflow (`.github/workflows/android-gradle-cache.yml`) saves it: it builds a debug-signed release bundle on `main` with no secrets, when the Android build files or `pubspec.*` change, every Monday so GitHub doesn't evict the entry after 7 days unused, and on **Run workflow**. The cache key is a hash of the Gradle files, so a change to them starts a new entry.

If a release log says the Gradle cache was not found, run **Android Gradle cache** from `main` before tagging. A miss isn't an error; the build just downloads everything.

### Artifact

The signed bundle `app-release.aab` is kept as the workflow artifact `android-aab-<tag>` for 7 days. This is also true for a dry run.

### Dry run

To build and check the signature without uploading anything:

1. Actions, **Android Play**, **Run workflow**.
2. Branch: `main`. Enter an existing `tag` (for example `v0.2.0`).
3. Set `upload` to false.

The job builds and verifies the bundle. Nothing is sent to Google Play. The default for `upload` is true, so set it to false for a dry run.

### Re-running a tag

- After a failed upload, re-run the same tag with the same versionCode. Play did not accept the bundle, so this is fine.
- After a successful upload, Play rejects the same versionCode again. Create a new release instead (a new commit on `main` gives a higher versionCode, so cut a `patch` tag).

### Troubleshooting

- **Play error: "Only releases with status draft may be created on draft app".** The app is still in draft in Play Console. In `.github/workflows/android-play.yml`, change `status: completed` to `status: draft` in the upload step until the app leaves draft. Then promote the release by hand in Play Console.
- **"The bundle is not signed with the expected upload key".** The keystore secret is wrong, or the build fell back to debug signing. Check `ANDROID_UPLOAD_KEYSTORE_B64` and `ANDROID_KEYSTORE_PASSWORD` in the `playconsole` environment.
- **"Build release app bundle" is canceled after several minutes, or the job hangs in "Complete job".** The runner ran out of memory. Check the settings written by the "Limit Gradle memory for the CI runner" step (and its `free -h` output).
- **Gradle fails with 429 Too Many Requests from Maven Central.** Re-run the job. To make it less likely, check the "Restore the Gradle cache" step found an entry (see Gradle cache above).
- **"Secret ... is missing" or "does not decode to valid JSON"**: see the table below.

## Export compliance

Declared in `Info.plist` (`ITSAppUsesNonExemptEncryption = NO`) because the app only uses exempt standard encryption (HTTPS/TLS via the Apple, Google and Microsoft SDKs). If custom encryption is ever added, this must be revisited.

## Troubleshooting

| Symptom | Cause and fix |
|---|---|
| "Secret ... is missing" | Add the named secret to the environment of that workflow (`testflight` for iOS, `playconsole` for Android; see above) and re-run the tag. |
| "ENV_PROD_JSON_B64 does not decode to valid JSON" or "must set APP_FLAVOR" | Re-create the secret from a valid `env/prod.json` with `"APP_FLAVOR": "prod"`. Use `base64 -i`, not a pasted copy of the JSON. |
| "not an ancestor of origin/main" | The tag is on a commit that is not on `main`. Delete the bad tag locally and on origin and tag `main` with `scripts/release_tag.sh`. |
| "ios/Podfile is not committed" | Merge the CocoaPods integration into `main` first. |
| Archive or export fails with "Provisioning profile ... doesn't include the ... entitlement" or "No profiles for tech.fenna.navigatemyday" | The CarPlay Driving Task entitlement is not approved or not enabled on the App ID, or the API key is not Admin. Fix in the developer account, then re-run the tag. |
| "Cloud signing permission error" or "No Accounts" | The API key lacks the Admin role, or the Key ID or Issuer ID secret is wrong. |
| Upload rejected: build number already used, or "The bundle version must be higher than the previously uploaded version" | A build with this version and build number already exists in App Store Connect. A new commit on `main` gives a higher number: merge something and cut a new tag (`patch`). Also check that no higher version train than this tag was uploaded earlier (for example a manual `1.0.0`); App Store Connect does not accept a lower version than a released one. |
| "Select Xcode": `Xcode_27.2.app not found` (lists other versions), or `xcodebuild reports ..., expected Xcode 27.2`, or the SDK major is not 27 | The image no longer matches the pinned version. Check the `xcode-27` image readme and change `XCODE_VERSION` in the workflow to an installed version, then re-run the tag. |
| iOS job waits a long time to start, or the `xcode-27` label is not found | The image is a GitHub preview and can queue or be unavailable. Wait, then re-run the tag with **Run workflow**. |
| Upload rejected with ITMS-90725 | The build used an older SDK. Check the "Select Xcode" step output and `XCODE_VERSION`. |
| iOS: any failure after the build starts | Download the `ios-build-diagnostics-<tag>` artifact from the run (logs and dSYMs, kept 7 days). |
| Android: Play rejects the versionCode | The versionCode is already used by an earlier upload. Cut a new release from a newer commit on `main`. |

The API key file is written to the runner's temp directory with mode 600, never printed, and deleted at the end of every run, including failed ones.
