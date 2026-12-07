<img src="ios/Runner/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png" alt="NavigateMyDay app icon" width="96" height="96">

# NavigateMyDay

Your day at a glance: the next stop and when to leave, the rest of today's events, and saved places one tap from directions. Families and care teams can share groups of places.

NavigateMyDay is made by [fenna](https://fenna.tech) for people who spend the day going from place to place, such as home-care staff, clinicians who do visits, and families who help someone get around. It's in beta on iPhone and Android.

## What it does

- Home shows your next stop, when to leave to get there on time, and the rest of today.
- Connect Google, Microsoft (Outlook) or Apple Calendar. Events with an address become stops, and you can add or edit events in the app.
- Save the places you go to often, and pin the ones you want at the top.
- Share places and events with family or a care team in a group. People join with an invite link, as an owner, editor or viewer.
- One tap opens Apple Maps or Google Maps, either on the route preview or straight into turn-by-turn directions.
- Leave-by reminders tell you when it's time to head out.
- Assisted Care is a simpler view with large text, the next stop and a few places, for someone who needs less on the screen.
- On iPhone, it also works with Siri, Shortcuts and CarPlay.

## Get the app

NavigateMyDay is in beta. Find out how to join at [fenna.tech/apps/navigate](https://fenna.tech/apps/navigate). It needs iOS 16 or later, or Android 7 or later.

## Privacy

- The app reads your calendars to show your day, and only changes an event when you edit it in the app.
- Calendar data stays on your phone. It's cached only for the days the app shows and cleared when you disconnect the account.
- Calendar data is never logged, sold, or sent to third parties or AI services. The app's use of data from Google APIs follows the [Google API Services User Data Policy](https://developers.google.com/terms/api-services-user-data-policy), including the Limited Use requirements.
- Places and events you share in a group are stored on the fenna.tech server so other members can see them.
- On Android, travel times come from the fenna.tech server. The server gets only the start and end points of the trip.
- There are no ads or third-party analytics, and the app doesn't track you across other apps.

The full policy is at [fenna.tech/apps/navigate/privacy](https://fenna.tech/apps/navigate/privacy).

## For developers

NavigateMyDay is a Flutter app (Riverpod, go_router, drift). You need Flutter 3.47.9 with Dart 3.13.7, the same version CI uses.

```bash
flutter pub get
for f in dev prod demo; do cp env/$f.example.json env/$f.json; done
flutter run --dart-define-from-file=env/demo.json
```

The `demo` profile runs on sample data with no accounts, so it works without any keys. `dev` and `prod` need your own values in `env/<name>.json`. Those files are ignored by git.

Before you send a change:

```bash
flutter analyze
flutter test
dart run build_runner build --delete-conflicting-outputs  # after changing generated code
```

More in [`docs/`](docs/): [`docs/integrations/`](docs/integrations/) covers each outside service, [`docs/design/`](docs/design/) has the behaviour spec for each feature, and [`docs/release.md`](docs/release.md) explains how releases are built. User-facing changes are listed in [`CHANGELOG.md`](CHANGELOG.md).

## Licence

© 2026 fenna.tech, a registered trade name of M2 Investments Corporation. All rights reserved. The source is public so you can see how the app works, but it isn't open source. The Phosphor icon font in `assets/fonts/phosphor/` keeps its own licence.

Questions or beta access: support@fenna.tech
