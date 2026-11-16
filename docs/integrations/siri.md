# Siri and Shortcuts (App Intents)

No account, API key, OAuth scope, backend call, App Group or entitlement. Dart writes a snapshot; the iOS App Intents (`Next stop in My Day`, `Go to <place> with My Day`) read it and open the stored maps URL. No scopes are requested.

Code:
- Dart: `lib/data/siri/` (`models/siri_snapshot.dart`, `siri_snapshot_publisher.dart`, `siri_snapshot_publisher_provider.dart`), fake `lib/data/fakes/fake_siri_snapshot_publisher.dart`.
- Swift: `ios/Runner/SiriSnapshotChannel.swift` (channel, registered in `AppDelegate.swift`), `ios/Runner/AppIntents/` (reader `SiriSnapshot.swift`, intents, `MyDayShortcuts`).
- Task: `docs/tasks.md` M9 (M9-3 store, M9-4 publish triggers).

## Platform decision
iOS 18+ only: the intents and `MyDayShortcuts` are `@available(iOS 18.0, *)`. Below that the channel still stores the snapshot but does not refresh shortcut parameters. Android and other platforms: `publish` returns `Ok` without touching the channel.

## Storage
JSON **string** in `UserDefaults.standard`, key `nmd.siri.snapshot`, Runner target only (no App Group, no entitlement).

## JSON v1
```json
{"version":1,"updatedAt":"2026-11-15T08:00:00.000Z","mapsApp":"appleMaps",
 "nextStop":{"title":"Dentist","address":"1 Main St","url":"https://maps.apple.com/..."},
 "places":[{"id":"p1","name":"Home","address":"2 Oak Ave","url":"https://..."}]}
```
- `version`: integer, currently `1`. Swift ignores a snapshot whose version it does not support. Any breaking change bumps it and ships the Swift reader first.
- `updatedAt`: UTC ISO-8601 ending in `Z`.
- `mapsApp`: the `MapsAppPreference` enum name (`appleMaps`, `googleMaps`).
- `nextStop`: `null` when there is none.
- `address`: optional (`null` or absent).
- **`url` is required on every entry** (next stop and each place). Swift fails to decode the whole snapshot if one entry lacks it, so Dart drops any entry whose URL cannot be built (blank address) and never writes one without it.

## URLs
Built in Dart, never in Swift, with `UrlMapsLauncher.directionsUri({required String address, required TravelMode mode, MapsAppPreference? app})` (`lib/data/maps/url_maps_launcher.dart`). It returns exactly the https URL Home's Navigate button opens first for that address, mode and app (formats and iOS-version rule: `docs/integrations/maps.md`), or `null` for a blank address (drop the entry). Swift opens it with `OpenURLIntent`.

## Channel
- Name `nmd/siri`, method `publishSnapshot`, argument: the JSON string. Result: `nil`.
- Swift writes the string, then on iOS 18+ calls `MyDayShortcuts.updateAppShortcutParameters()` so new place names reach Siri.
- Errors: `FlutterError(code: "bad_args")` for a missing or non-string argument. Unknown methods are `FlutterMethodNotImplemented`.
- Dart mapping (`MethodChannelSiriSnapshotPublisher`, returns `Result<void, AppFailure>`): `PlatformException` becomes `AppFailure.unknown` (code only in `debugMessage`, never the message, which could carry place names); `MissingPluginException` becomes `AppFailure.notConfigured`. Nothing throws.

## Provider note
`siriSnapshotPublisherProvider` is a hand-written `Provider`, not `@riverpod`: the publisher imports `flutter/services.dart`, which crashes riverpod_generator's analyzer (see `build.yaml`). The snapshot models sit under `models/` so the freezed/json generators (scoped to `lib/data/**/models/**`) pick them up.
