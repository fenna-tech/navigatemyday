# NavigateMyDay

NavigateMyDay is a Flutter app for iOS and Android that shows your day at a glance: upcoming events with their addresses, a "Next Up" view with leave-by times, saved places, shared groups (family or care teams), and an Assisted Care view.

## Run it

Flutter 3.47.9 / Dart 3.13.7 (see `pubspec.yaml`).

```bash
flutter pub get
for f in dev prod demo; do cp env/$f.example.json env/$f.json; done   # then fill in the values
flutter run --dart-define-from-file=env/dev.json
```

Runtime profiles are chosen with `APP_FLAVOR` in the env file:

- `dev`: development builds, debug-only controls enabled.
- `prod`: release builds, the ones TestFlight and Play internal testing use.
- `demo`: sample data from `lib/data/fakes/`, no real data.

Real `env/<name>.json` files and `android/key.properties` are untracked. Never commit them or put secrets in the repo.

Other commands: `flutter analyze`, `flutter test`, and `dart run build_runner build --delete-conflicting-outputs` after changing freezed, JSON or Riverpod code.

## Where to look

- `AGENTS.md`: project conventions, hard rules and commands.
- `docs/design/<feature>/spec.md`: behavior rules for each feature (the contract).
- `docs/tasks.md`: migration queue.
- `docs/integrations/`: Google, Microsoft, Maps, Places and the group backend contract.
- `docs/legacy-inventory.md`: summary of the migration from the earlier code.
- `CHANGELOG.md`: user-visible changes under `[Unreleased]`.
