# Siri and Shortcuts (App Intents)

No account, API key, OAuth scope, backend call or App Group. Dart writes a snapshot; the iOS App Intents (`Next stop in My Day`, `Go to <place> with My Day`) and, since M10, the CarPlay scene read it and open the stored maps URLs. No scopes are requested. (The CarPlay entitlement and scene manifest are platform config, see `docs/tasks.md` M10-1.)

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
{"version":1,"updatedAt":"2026-11-15T08:00:00.000Z","mapsApp":"appleMaps","announce":true,
 "nextStop":{"title":"Dentist","address":"1 Main St","url":"https://maps.apple.com/...","announcement":"Heading to Dentist, at 1 Main Street, Springfield."},
 "places":[{"id":"p1","name":"Home","address":"2 Oak Ave","url":"https://...","announcement":"Heading to Home."}],
 "upcomingStops":[{"title":"Dentist","address":"1 Main St","timeLabel":"09:30","carUrl":"comgooglemaps://?daddr=...","carFallbackUrl":"https://maps.apple.com/...","announcement":"Heading to Dentist, at 1 Main Street, Springfield."}],
 "carPlaces":[{"id":"p1","name":"Home","address":"2 Oak Ave","carUrl":"https://maps.apple.com/...","carFallbackUrl":null,"announcement":"Heading to Home."}]}
```
- `version`: integer, currently `1`. Swift ignores a snapshot whose version it does not support. Any breaking change bumps it and ships the Swift reader first. M10 added fields only, so it stays `1` (additive).
- `updatedAt`: UTC ISO-8601 ending in `Z`.
- `mapsApp`: the `MapsAppPreference` enum name (`appleMaps`, `googleMaps`).
- `nextStop`: `null` when there is none.
- `address`: optional (`null` or absent).
- **`url` is required on every entry** (next stop and each place). Swift fails to decode the whole snapshot if one entry lacks it, so Dart drops any entry whose URL cannot be built (blank address) and never writes one without it.
- `upcomingStops` and `carPlaces` (CarPlay, M10): always written, `[]` when none.
  - `upcomingStops[]`: `title`, `address?`, `timeLabel` (string, already formatted), `carUrl` (required), `carFallbackUrl` (nullable, always serialized, `null` when there is none). At most 3.
  - `carPlaces[]`: `id`, `name`, `address?`, `carUrl` (required), `carFallbackUrl` (nullable, always serialized).
  - Entries whose `carUrl` cannot be built (blank address) are dropped.
  - `timeLabel` is the stop's `startsAt` formatted exactly as Home shows a stop time: `EventTimeFormat.time` (`lib/features/events/event_time_format.dart`), local time, `HH:mm` with the 24-hour setting, else `h:mm a`. Home has no separate label for all-day or ongoing stops (all-day events are not stops), so there is none here either.

## Announce destination (M12)
Settings > Announce destination (`AppSettings.announceDestination`, default off). Additive, `version` stays `1`.
- `announce`: top-level bool, **always written** (the setting). Swift treats an absent or malformed value as `false`.
- `announcement`: string on `nextStop`, each `places[]`, `upcomingStops[]` and `carPlaces[]` entry. Written only when `announce` is `true` and the sentence is non-empty; otherwise an explicit `null` (Dart `String? announcement`, serialized like `carFallbackUrl`). Swift decodes it leniently (absent, `null` or a wrong type is "no announcement") and never lets it break the rest of the snapshot.
- **Dart builds the text, Swift only speaks it.** Sentences are exactly the phone's (`buildAnnouncement`, `lib/data/announce/announcement_text.dart`, English strings): saved places and CarPlay places say the name only ("Heading to Home."); stops say the title and a short address ("Heading to Dentist, at 1 Main Street, Springfield." / "In the area of" for coordinates). Computed in `computeSiriAnnouncements` (`lib/features/siri/siri_announcements.dart`) by `SiriSnapshotSync` for the first 3 stops (Siri's next stop is the first), every Siri place and every CarPlay place, concurrently, each address lookup bounded by the 3 s geocode budget (`addressGeocoderProvider`, test seam). With the setting off nothing is computed and no geocoding happens. `buildSiriSnapshot` stays pure: it receives the sentences as `announcements`, keyed by `SiriAnnouncementKeys` (`stop:<eventId>`, `place:<id>`, `carPlace:<id>`).
- A slow geocode never publishes a stale snapshot: a source change during the lookup discards that run and the latest state is built and published instead.
- **Siri:** with `announce` on and a non-empty `announcement`, the intent's dialog is that sentence (Siri's own voice, said once; no separate speech). Otherwise the dialog stays "Heading to <name>."
- **CarPlay:** with `announce` on and a non-empty `announcement`, a row tap speaks it (`CarPlayAnnouncer`, `AVSpeechSynthesizer`; audio session `.playback`, mode `.voicePrompt`, options `duckOthers` + `interruptSpokenAudioAndMixWithOthers`, deactivated with `notifyOthersOnDeactivation`) and then opens the maps URL; it opens anyway when speech finishes, is cancelled, or after 8 s, exactly once. Taps during an announcement are ignored (single flight). With it off, or no sentence, the tap opens immediately and CarPlay is silent.

## Source rule (Siri and CarPlay agree)
Chosen in `SiriSnapshotSync` (`lib/features/siri/siri_snapshot_sync.dart`) from `settings.assistedCareEnabled`:
- **Stops.** On: `assistedCareStopsProvider` (Home's stops plus the assisted group's events; with no resolved group it is Home's stops). Off: `homeStopsProvider.stops`. `nextStop` is the first of that list and `upcomingStops` the first 3, so Siri's "next stop" now follows Assisted Care when it is on.
- **CarPlay places.** On: `assistedCarePlacesProvider.entries` (at most 4 Quick Places). Off: every `placeEntriesProvider` entry (private and shared) in Places order (pinned, mine, then each group), blank addresses dropped (`selectCarPlaces`).
- **Siri `places`** are unchanged: all private saved places (`savedPlacesProvider`), default travel mode, `url`.
- Pure assembly: `buildSiriSnapshot` (`lib/features/siri/siri_snapshot_builder.dart`).

## URLs
Built in Dart, never in Swift, with `UrlMapsLauncher.directionsUri({required String address, required TravelMode mode, MapsAppPreference? app})` (`lib/data/maps/url_maps_launcher.dart`). It returns exactly the https URL Home's Navigate button opens first for that address, mode and app (formats and iOS-version rule: `docs/integrations/maps.md`), or `null` for a blank address (drop the entry). Swift opens it with `OpenURLIntent`.

## CarPlay URLs
`carUrl` / `carFallbackUrl` come from `CarMapsUrls.build` (`lib/data/maps/car_maps_urls.dart`), always driving mode, iOS only: Google Maps selected gives `comgooglemaps://?daddr=<enc>&directionsmode=driving` plus the Apple Maps driving URL as `carFallbackUrl` (used when Google Maps is not installed); otherwise the Apple Maps driving URL and `null`. Details and sources: `docs/integrations/maps.md` ("CarPlay hand-off"). Test seam: `carMapsUrlsProvider` (hand-written `Provider<CarUrlsBuilder>`, `lib/features/siri/siri_snapshot_sync.dart`).

## Channel
- Name `nmd/siri`, method `publishSnapshot`, argument: the JSON string. Result: `nil`.
- Swift writes the string, then on iOS 18+ calls `MyDayShortcuts.updateAppShortcutParameters()` so new place names reach Siri, and posts the `nmd.siri.snapshotDidChange` notification (`NotificationCenter`) after each write. The CarPlay scene observes it and refreshes its lists; it reads the same snapshot as the App Intents.
- Errors: `FlutterError(code: "bad_args")` for a missing or non-string argument. Unknown methods are `FlutterMethodNotImplemented`.
- Dart mapping (`MethodChannelSiriSnapshotPublisher`, returns `Result<void, AppFailure>`): `PlatformException` becomes `AppFailure.unknown` (code only in `debugMessage`, never the message, which could carry place names); `MissingPluginException` becomes `AppFailure.notConfigured`. Nothing throws.

## Provider note
`siriSnapshotPublisherProvider` is a hand-written `Provider`, not `@riverpod`: the publisher imports `flutter/services.dart`, which crashes riverpod_generator's analyzer (see `build.yaml`). The snapshot models sit under `models/` so the freezed/json generators (scoped to `lib/data/**/models/**`) pick them up.
