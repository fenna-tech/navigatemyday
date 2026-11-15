# Maps hand-off (Apple Maps / Google Maps)

No account, API key, OAuth scope, or backend call: the app opens a directions URL in the device's maps app through `url_launcher`. No scopes are requested.

Code: `lib/data/maps/` (`MapsLauncher`, `UrlMapsLauncher`, `mapsLauncherProvider`), fake `lib/data/fakes/fake_maps_launcher.dart`. Spec: `docs/design/home/spec.md` H-R23..H-R26, H-R28.

## Behavior
- Destination is the address text only (percent-encoded with `Uri.encodeComponent`, spaces as `%20`). Origin omitted: the maps app uses the current location. No auto-start navigation.
- iOS: Apple Maps. Everything else: Google Maps (https link; opens the Maps app if installed, else the browser, which counts as success).
- Launch uses `launchUrl(..., mode: LaunchMode.externalApplication)`. Failures (false or exception) are returned as `false`; the UI shows a SnackBar (H-R26).

## URL formats
| Mode | Google Maps `travelmode` | Apple Maps `mode` |
|---|---|---|
| driving | `driving` | `driving` |
| walking | `walking` | `walking` |
| transit | `transit` | `transit` |
| cycling | `bicycling` | `cycling` |

- Google: `https://www.google.com/maps/dir/?api=1&destination=<enc>&travelmode=<mode>`
  Source: https://developers.google.com/maps/documentation/urls/get-started (Directions action: `destination`, `travelmode` = driving, walking, bicycling, two-wheeler, transit; `dir_action=navigate` deliberately not used).
- Apple: `https://maps.apple.com/directions?destination=<enc>&mode=<mode>`
  Source: https://developer.apple.com/documentation/mapkit/unified-map-urls ("Request directions": `destination`, `mode` = driving, walking, transit, cycling). Omitting `source` uses the current location.
- Android fallback if the https launch fails: `geo:0,0?q=<enc>` (address search, no travel mode). Android `geo:` intent: https://developer.android.com/guide/components/intents-common#ViewMap

## Deviation from the spec / open risk
H-R25 and the PM brief proposed Apple's legacy form `?daddr=<addr>&dirflg=d|w|r`. Apple's current documentation (the old MapLinks page now redirects to "unified map URLs") documents only `/directions` with `destination` and `mode`, and that form has a `cycling` mode where the legacy one has no cycling flag. The unified URLs are documented for iOS 18.4+ / macOS 15.4+. The project's iOS deployment target is 15.0. On older iOS the https link may open Maps without the route; this could not be tested here. If that matters, switch `appleDirectionsUri` to the legacy form for older OS versions (needs a device test).

## Platform config
- Android `android/app/src/main/AndroidManifest.xml` `<queries>`: VIEW intents for scheme `https` and scheme `geo` (package visibility on Android 11+, needed by `url_launcher` on the geo fallback and for any `canLaunchUrl`).
- iOS `Info.plist`: no change. `LSApplicationQueriesSchemes` is needed only for `canLaunchUrl` on custom schemes; we use https and never call `canLaunchUrl`.
- No signing, bundle ID, or entitlement changes.

## Provider note
`mapsLauncherProvider` is a hand-written `Provider`, not `@riverpod`: `url_launcher` imports `flutter/services.dart`, which crashes riverpod_generator's analyzer (see `build.yaml`).
