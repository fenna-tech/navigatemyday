# NavigateMyDay

NavigateMyDay is a Flutter app for iPhone and Android that shows your day at a glance: your next stop and when to leave, the rest of today's events, saved places, shared groups for families and care teams, and a simpler Assisted Care view. It reads your Google, Microsoft or Apple calendar and hands directions off to Apple Maps or Google Maps. On iPhone it also works with Siri, Shortcuts and CarPlay.

## Run it

You need Flutter 3.47.9 (Dart 3.13.7). The CI workflows pin the same version.

```bash
flutter pub get
for f in dev prod demo; do cp env/$f.example.json env/$f.json; done
flutter run --dart-define-from-file=env/dev.json
```

Fill in the values in `env/<name>.json` first. `APP_FLAVOR` in that file picks the runtime profile:

- `dev`: development builds, with debug controls.
- `prod`: release builds (TestFlight and Google Play internal testing).
- `demo`: sample data only, no accounts or network data.

The real `env/<name>.json` files and `android/key.properties` are ignored by git. Don't commit them or any other secret.

## Commands

```bash
flutter analyze
flutter test
dart run build_runner build --delete-conflicting-outputs
```

Run `build_runner` after changing freezed, JSON, drift or Riverpod code. Generated files are committed.

## Docs

- `docs/integrations/`: how each outside service works (Google and Microsoft calendars, Apple Calendar, calendar sync, Places, Maps, Siri and CarPlay, the groups backend, invite links, travel times on Android, background refresh).
- `docs/design/<feature>/spec.md`: behaviour rules for each feature. Tests cite their rule IDs, such as `P-R12` or `V-HOME-3`. The designs themselves are in Figma.
- `docs/release.md`: how tagged releases build and upload to TestFlight and Google Play.
- `CHANGELOG.md`: what changed for users, with unreleased changes at the top.
