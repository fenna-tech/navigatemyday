# Maps hand-off (Apple Maps and Google Maps)

The app opens a directions URL in the device's maps app through `url_launcher`. There's no account, API key, scope or backend call.

Code: `lib/data/maps/` (`MapsLauncher`, `UrlMapsLauncher`, `MapsAppPreference`, `mapsLauncherProvider`, `CarMapsUrls`), fake `lib/data/fakes/fake_maps_launcher.dart`. Spec: `docs/design/home/spec.md` H-R23..H-R26, H-R28; `docs/design/settings/spec.md` S-R30, S-R31, section 3.

## Behaviour
- Destination is the address text (percent-encoded with `Uri.encodeComponent`, spaces as `%20`). Origin omitted: the maps app uses the current location.
- `openDirections(..., googlePlaceId: String?)` (Places P-R61): a private place picked from address suggestions passes its Google place id. Only the Google Maps https URL uses it, as `destination_place_id` next to the address `destination`; Google Maps prefers the id, so a business opens as itself, and falls back to the text. Apple Maps, the Android `geo:` fallback and CarPlay's `comgooglemaps://` URL ignore it (Google place ids mean nothing to Apple, and the iOS URL scheme has no place-id parameter). Coordinates are never sent: the stored ones come from Google Places, whose terms don't allow using them on another map.
- `openDirections(..., autoStart: bool = false)` (Settings S-R48, S-R49) decides whether the maps app starts guidance or shows the route preview; callers pass `settings.autoStartNavigation` at the moment of the tap.
- `openDirections(..., app: MapsAppPreference?)` takes the user's Maps preference from Settings. `null` keeps the platform default.
- iOS: Apple Maps by default; with `googleMaps` the Google Maps https link (opens the Maps app if installed, else Safari, which counts as success; no `comgooglemaps://` scheme, so no `LSApplicationQueriesSchemes`). Everything else: Google Maps (https link; opens the Maps app if installed, else the browser, which counts as success).
- Android (and any non-iOS platform) always opens Google Maps: there is no Apple Maps app, so an `appleMaps` preference there (for example a restored database) is treated as the platform default. `MapsAppPreference.availableOn(platform)` tells the UI which options to offer: both on iOS, Google Maps only elsewhere.
- Fresh-install default: `MapsAppPreference.platformDefault` (iOS Apple Maps, Android Google Maps).
- Launch uses `launchUrl(..., mode: LaunchMode.externalApplication)`. Failures (false or exception) are returned as `false`; the UI shows a SnackBar (H-R26).

## URL formats
| Mode | Google Maps `travelmode` | Apple Maps `mode` |
|---|---|---|
| driving | `driving` | `driving` |
| walking | `walking` | `walking` |
| transit | `transit` | `transit` |
| cycling | `bicycling` | `cycling` |

- Google: `https://www.google.com/maps/dir/?api=1&destination=<enc>[&destination_place_id=<id>]&travelmode=<mode>` (`destination_place_id` only with a Google place id, P-R61; Maps URLs docs: "destination_place_id" needs `destination` too)
  Source: https://developers.google.com/maps/documentation/urls/get-started (Directions action: `destination`, `travelmode` = driving, walking, bicycling, two-wheeler, transit; `dir_action=navigate` starts guidance; added only when auto-start is on).
- Apple, iOS 18.4 and later: `https://maps.apple.com/directions?destination=<enc>&mode=<mode>&start=0` (auto-start off) or the same without `start=0` (auto-start on).
  Source: https://developer.apple.com/documentation/mapkit/unified-map-urls ("Request directions": `destination`, `mode` = driving, walking, transit, cycling). Omitting `source` uses the current location. `start=0` keeps the route preview. Whether omitting `start` starts guidance is to be verified on a device.
- Android fallback if the https launch fails: `geo:0,0?q=<enc>` (address search, no travel mode). Android `geo:` intent: https://developer.android.com/guide/components/intents-common#ViewMap

## Auto-start navigation
| Auto-start | Google Maps https URL | Apple Maps unified URL (iOS 18.4+) |
|---|---|---|
| on | `...&dir_action=navigate` appended | no `start` parameter (Maps starts guidance; to be verified on a device) |
| off (default) | no `dir_action` (route preview) | `&start=0` appended (route preview) |

Unchanged by the setting: the Apple legacy `?daddr=` URL (iOS below 18.4; it has no auto-start option, so it only previews), the Android `geo:` fallback, and CarPlay's `comgooglemaps://` URL (no auto-start option). The Apple CarPlay URLs (Apple `carUrl` and Apple `carFallbackUrl`) follow the setting like the other Apple URLs (S-R49, S-R50). The Siri snapshot URLs (`directionsUri`) follow the setting through the caller (S-R50). `FakeMapsLauncher.autoStarts` records the flag per call.

## Apple URL by iOS version
The iOS deployment target is 16.0, but Apple documents the unified `/directions` form only for iOS 18.4+ / macOS 15.4+. `UrlMapsLauncher` parses `Platform.operatingSystemVersion` (injectable as `osVersion`; no extra dependency): 18.4 or later uses the unified URL, anything lower or unparseable uses the legacy URL.

- Apple, below iOS 18.4 (legacy): `https://maps.apple.com/?daddr=<enc>&dirflg=d|w|r` (driving `d`, walking `w`, transit `r`). The legacy form has no cycling flag, so cycling omits `dirflg` and Maps picks its default mode. The legacy parameters were not available on Apple's current docs site when checked (the old MapLinks page redirects to unified URLs), so they rest on the long-standing legacy MapLinks documentation and need a device check on iOS below 18.4.

## CarPlay hand-off
CarPlay opens its destinations with URLs Dart builds into the Siri snapshot (`docs/integrations/siri.md`): `CarMapsUrls` in `lib/data/maps/car_maps_urls.dart`. iOS only, always driving mode, regardless of the user's default travel mode. `CarMapsUrls.build(address, app, {autoStart = false})` passes `autoStart` to the Apple URL: the Apple CarPlay URLs (the Apple `carUrl` when Apple Maps is selected, the Apple `carFallbackUrl` when Google Maps is selected) follow the auto-start setting (iOS 18.4+: `&start=0` iff auto-start is off; the legacy form is unchanged). Only `comgooglemaps://` is unchanged by the setting.
- Apple Maps selected: `carUrl` = the Apple Maps driving URL (the unified or legacy form by iOS version, exactly as in "Apple URL by iOS version", from `UrlMapsLauncher(platform: iOS).directionsUri(..., mode: driving, app: appleMaps)`); `carFallbackUrl` = `null`.
- Google Maps selected: `carUrl` = `comgooglemaps://?daddr=<enc>&directionsmode=driving`; `carFallbackUrl` = the Apple Maps driving URL. Swift opens `carFallbackUrl` when Google Maps is not installed (`canOpenURL` on `comgooglemaps`, which needs `LSApplicationQueriesSchemes` `comgooglemaps`).
- `<enc>` is `Uri.encodeComponent(address)`, like the https URLs. No `center`/`saddr`: the origin is the current location.
- A blank address gives no URLs and the entry is dropped.
- Source for the Google scheme: https://developers.google.com/maps/documentation/urls/ios-urlscheme (`daddr` = destination, `directionsmode` = driving, walking, transit, bicycling).

## Platform config
- Android `android/app/src/main/AndroidManifest.xml` `<queries>`: VIEW intents for scheme `https` and scheme `geo` (package visibility on Android 11+, needed by `url_launcher` on the geo fallback and for any `canLaunchUrl`).
- iOS `Info.plist`: no change. `LSApplicationQueriesSchemes` is needed only for `canLaunchUrl` on custom schemes; the in-app hand-off uses https and never calls `canLaunchUrl`. CarPlay (Swift) needs `comgooglemaps` listed there for its Google Maps check.
- No signing, bundle ID, or entitlement changes.

## Provider note
`mapsLauncherProvider` is a hand-written `Provider`, not `@riverpod`: `url_launcher` imports `flutter/services.dart`, which crashes riverpod_generator's analyzer (see `build.yaml`).
