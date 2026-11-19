# Siri and Shortcuts (App Intents)

No account, API key, OAuth scope, backend call or App Group. Dart writes a snapshot; the iOS App Intents (`Next stop in My Day`, `Go to <place> with My Day`) and, since M10, the CarPlay scene read it and open the stored maps URLs. No scopes are requested. (The CarPlay entitlement and scene manifest are platform config, see `docs/tasks.md` M10-1.)

Code:
- Dart: `lib/data/siri/` (`models/siri_snapshot.dart`, `siri_snapshot_publisher.dart`, `siri_snapshot_publisher_provider.dart`), fake `lib/data/fakes/fake_siri_snapshot_publisher.dart`.
- Swift: `ios/Runner/SiriSnapshotChannel.swift` (channel, registered in `AppDelegate.swift`), `ios/Runner/AppIntents/` (reader `SiriSnapshot.swift`, intents, `MyDayShortcuts`).
- Task: `docs/tasks.md` M9 (M9-3 store, M9-4 publish triggers), B12 (stop times, `stops[]`, background publish).

## Platform decision
iOS 18+ only: the intents and `MyDayShortcuts` are `@available(iOS 18.0, *)`. Below that the channel still stores the snapshot but does not refresh shortcut parameters. Android and other platforms: `publish` returns `Ok` without touching the channel.

## Storage
JSON **string** in `UserDefaults.standard`, key `nmd.siri.snapshot`, Runner target only (no App Group, no entitlement).

## JSON v1
```json
{"version":1,"updatedAt":"2026-11-15T08:00:00.000Z","mapsApp":"appleMaps","announce":true,
 "nextStop":{"title":"Dentist","address":"1 Main St","url":"https://maps.apple.com/...","announcement":"Heading to Dentist, at 1 Main Street, Springfield.","startsAt":"2026-11-15T09:30:00.000Z","endsAt":"2026-11-15T10:30:00.000Z"},
 "stops":[{"title":"Dentist","address":"1 Main St","url":"https://maps.apple.com/...","announcement":"Heading to Dentist, at 1 Main Street, Springfield.","startsAt":"2026-11-15T09:30:00.000Z","endsAt":"2026-11-15T10:30:00.000Z"}],
 "places":[{"id":"p1","name":"Home","address":"2 Oak Ave","url":"https://...","announcement":"Heading to Home."}],
 "upcomingStops":[{"title":"Dentist","address":"1 Main St","timeLabel":"09:30","carUrl":"comgooglemaps://?daddr=...","carFallbackUrl":"https://maps.apple.com/...","announcement":"Heading to Dentist, at 1 Main Street, Springfield.","startsAt":"2026-11-15T09:30:00.000Z","endsAt":"2026-11-15T10:30:00.000Z"}],
 "carPlaces":[{"id":"p1","name":"Home","address":"2 Oak Ave","carUrl":"https://maps.apple.com/...","carFallbackUrl":null,"announcement":"Heading to Home."}]}
```
- `version`: integer, currently `1`. Swift ignores a snapshot whose version it does not support. Any breaking change bumps it and ships the Swift reader first. M10 added fields only, so it stays `1` (additive).
- `updatedAt`: UTC ISO-8601 ending in `Z`.
- `mapsApp`: the `MapsAppPreference` enum name (`appleMaps`, `googleMaps`).
- `nextStop`: `null` when there is none. Always `stops.first` when `stops` is not empty.
- `address`: optional (`null` or absent).
- **`url` is required on every entry** (next stop and each place). Swift fails to decode the whole snapshot if one entry lacks it, so Dart drops any entry whose URL cannot be built (blank address) and never writes one without it.
- `upcomingStops` and `carPlaces` (CarPlay, M10): always written, `[]` when none.
  - `upcomingStops[]`: `title`, `address?`, `timeLabel` (string, already formatted), `carUrl` (required), `carFallbackUrl` (nullable, always serialized, `null` when there is none). At most 3.
  - `carPlaces[]`: `id`, `name`, `address?`, `carUrl` (required), `carFallbackUrl` (nullable, always serialized).
  - Entries whose `carUrl` cannot be built (blank address) are dropped.
  - `timeLabel` is the stop's `startsAt` formatted exactly as Home shows a stop time: `EventTimeFormat.time` (`lib/features/events/event_time_format.dart`), local time, `HH:mm` with the 24-hour setting, else `h:mm a`. Home has no separate label for all-day or ongoing stops (all-day events are not stops), so there is none here either.

## Stop times and `stops[]` (B12)
Additive, `version` stays `1`. The snapshot used to carry no times, so Swift could not skip a stop that had ended while the app stayed closed.
- `startsAt`, `endsAt`: on `nextStop`, every `stops[]` entry and every `upcomingStops[]` entry. UTC ISO-8601 ending in `Z`, **always written by Dart** (the model may hold local DateTimes; `toContractJson()` converts every one, `updatedAt` included, to UTC `Z`). An explicit `null` when the time is unknown; Swift treats absent, `null` or malformed times as nil, never failing the snapshot.
- `stops[]`: Siri's stops, the first 3 of the chosen stop list (see "Source rule") that have a buildable `url`. Same shape as `nextStop`: `title`, `address?`, `url`, `announcement?`, `startsAt`, `endsAt`. Always written, `[]` when none. `nextStop` stays `stops.first` (or `null`) for older readers that only know `nextStop`.
- Dart: `SiriStop` and `SiriCarStop` have `DateTime? startsAt/endsAt`; `SiriSnapshot.stops` defaults to `[]`; `SiriStopsUpdate` (below) has the same fields.

### Swift time selection
Pure functions on the decoded snapshot (`ios/Runner/AppIntents/SiriSnapshot.swift`, unit-tested in `RunnerTests`):
- `SiriSnapshot.currentStop(now:)`: candidates are `stops` when it is not empty, else `[nextStop]`; the first whose `endsAt` is nil or after `now`. None: `noNextStop` (the intent says there is no next stop). `NextStopIntent` uses it, so an ended stop is skipped without opening the app, and a snapshot with no times behaves as before.
- `SiriSnapshot.currentCarStops(now:)`: `upcomingStops` without the entries whose `endsAt` is at or before `now` (nil is kept). The CarPlay "Upcoming" section uses it.
- CarPlay also refreshes its sections at the earliest future `endsAt` among the stops it lists: one timer, replaced on each refresh, cancelled on disconnect.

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
- Method `publishStops` (B12), argument: the JSON string of a `SiriStopsUpdate`; result `nil`:
  ```json
  {"version":1,"updatedAt":"2026-11-15T12:00:00.000Z","nextStop":{...}|null,"stops":[...],"upcomingStops":[...]}
  ```
  `stops[]` and `upcomingStops[]` entries have the shapes above, times in UTC `Z`. Swift **merges** it into the stored snapshot: it reads the stored JSON as a dictionary; if none is stored, or it is unreadable or has another `version`, the update is ignored (result `nil`, nothing written); otherwise it replaces `updatedAt`, `nextStop`, `stops` and `upcomingStops`, keeps every other key (`places`, `carPlaces`, `mapsApp`, `announce`), writes it back, refreshes shortcut parameters (iOS 18+) and posts `nmd.siri.snapshotDidChange`. `bad_args` for a missing or non-string argument or JSON that is not an object. Dart sends it only through `SiriSnapshotPublisher.publishStops` (same platform gating, off iOS `Ok` without a channel call).
- Dart mapping (`MethodChannelSiriSnapshotPublisher`, both `publish` and `publishStops`, returns `Result<void, AppFailure>`): `PlatformException` becomes `AppFailure.unknown` (code only in `debugMessage`, never the message, which could carry place names); `MissingPluginException` becomes `AppFailure.notConfigured`. Nothing throws.

## Background publish (B12)
Siri and CarPlay used to read what the app last wrote while open, so a stop that ended while the app stayed closed stayed "next". Two fixes, so the answer is right even before the next refresh:
- **Time filter** (above): Swift skips ended stops by `endsAt` at read time, with no Dart involved.
- **Background publish:** the background refresh (`lib/data/background/`, about every 30 minutes) calls `publishSiriStopsInBackground` (`lib/features/siri/siri_background_stops.dart`) after the calendar refresh and the leave-by reminder sync, with the events it loaded (also when leave-by reminders are off). It builds Home's stops from the cached events (`selectNextUp`, travel mode `event.travelModeOverride ?? defaultTravelMode`, no ETA, the stop sentences when Announce destination is on) and sends one `publishStops`. It never publishes after cancellation or when the cache never synced, and a failing publish does not fail the run.
- **Skipped in Assisted Care mode** (`assistedCareEnabled`): the group events are not visible headless, so the stored stops stay and only Swift's time filter applies.
- **Places untouched:** the update carries no places, `carPlaces`, `mapsApp` or `announce`; Swift keeps them from the stored snapshot, so the foreground `publish` stays the only writer of those. With no stored snapshot (the app was never opened) the update is ignored.
- **Background engine:** the workmanager registrant callback in `AppDelegate.swift` registers `SiriSnapshotChannel` on the background registry (`registry.registrar(forPlugin: "SiriSnapshotChannel")`), so `nmd/siri` exists there as in the foreground engine. `nmd/eta` stays foreground only.

## Provider note
`siriSnapshotPublisherProvider` is a hand-written `Provider`, not `@riverpod`: the publisher imports `flutter/services.dart`, which crashes riverpod_generator's analyzer (see `build.yaml`). The snapshot models sit under `models/` so the freezed/json generators (scoped to `lib/data/**/models/**`) pick them up.
