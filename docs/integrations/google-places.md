# Google Places API (New): address autocomplete

Used by the Places editor (and later Events' location search) to suggest addresses while the user types. Spec: `docs/design/places/spec.md` P-R27..P-R34, section 5. Verified against Google's docs on 2026-11-15 (links at the end).

No OAuth, no user data, no scope. Authentication is an **API key** sent in a header. Mobile apps are public clients: the key ships in the app binary and can be extracted, so restrictions (below) are the only protection.

## Code
| What | Where |
|---|---|
| Interface (`suggest`, `details`, session token) | `lib/data/places/address_search.dart` (`AddressSearch`, `NoAddressSearch`) |
| Google client (own dio instance) | `lib/data/places/google_address_search.dart` (`GooglePlacesAddressSearch`) |
| Wire DTOs (freezed + json_serializable) | `lib/data/places/models/google_places_dto.dart` |
| Error mapping to `AppFailure` | `lib/data/places/places_error_mapper.dart` |
| App-restriction headers | `lib/data/places/google_app_identity.dart` |
| Providers (demo -> fake, no key for the platform -> `NoAddressSearch`; `placesPlatformProvider`, `placesApiKeysProvider`, `androidCertLookupProvider` are injectable for tests) | `lib/data/places/places_providers.dart` (`addressSearchProvider`) |
| Fake (demo and tests) | `lib/data/fakes/fake_address_search.dart` |
| Keys | `GOOGLE_PLACES_API_KEY_IOS` and `GOOGLE_PLACES_API_KEY_ANDROID` in `env/<name>.json` (read by `AppEnv.googlePlacesApiKeyIos` / `...Android`). The app uses the one for the platform it runs on; an empty key means `NoAddressSearch`. Example files carry empty values; real files are untracked |
| 30-day coordinate refresh | `lib/data/places/place_coordinate_refresher.dart` (`PlaceCoordinateRefresher`, `placeCoordinateRefresherProvider`) |

`GOOGLE_MAPS_API_KEY` was a different key that nothing read; it was removed in M15.

## Endpoints
Base URL `https://places.googleapis.com`. Both calls use the same session token (a UUID v4, `AddressSearch.newSessionToken()`): many Autocomplete calls, then one Details call that ends the session. A new token starts after a choice or when the editor closes.

| Call | Request | Response read |
|---|---|---|
| Autocomplete | `POST /v1/places:autocomplete`, JSON body `{"input": <trimmed text>, "sessionToken": <uuid>, "languageCode": <app locale, optional>}`. No `locationBias`, `locationRestriction`, `regionCode` (the app has no location access). Sent only for 2 or more characters (after trimming) | `suggestions[].placePrediction`: `placeId`, `text.text` (-> `fullText`), `structuredFormat.mainText.text` (-> `primaryText`), `structuredFormat.secondaryText.text`. `queryPrediction` entries are skipped. At most 5 predictions come back; the UI shows 4 |
| Place Details | `GET /v1/places/{placeId}?sessionToken=<uuid>&languageCode=<optional>` | `id`, `formattedAddress`, `location.latitude`, `location.longitude` |

Headers on both: `X-Goog-Api-Key: <key>`, `Content-Type: application/json`, `X-Goog-FieldMask`, plus the app-restriction headers below.

### Field masks (required; they also set the billing SKU)
- Autocomplete: `suggestions.placePrediction.placeId,suggestions.placePrediction.text.text,suggestions.placePrediction.structuredFormat.mainText.text,suggestions.placePrediction.structuredFormat.secondaryText.text` (no spaces allowed).
- Details: `id,formattedAddress,location`. `id` is Place Details Essentials IDs Only; `formattedAddress` and `location` are Place Details Essentials. Nothing from Pro or above (so never `displayName`, `googleMapsUri`, ...). Adding a field is a billing change: update this file.

### Timeouts and retries
10 s connect, send and receive. **No retries**: a keystroke supersedes the previous Autocomplete call (cancelled with a dio `CancelToken`), and a failed Details call is retried by the user choosing the suggestion again. This deliberately differs from the general "retry 429/5xx" rule (spec section 5), because retried per-keystroke calls would be billed and arrive stale.

### Error mapping (`AppFailure`; Google's text goes to `debugMessage` only, never shown)
| Result | Failure |
|---|---|
| 400 | `badRequest` |
| 401, 403 (key restricted, wrong, or Places API (New) not enabled) | `forbidden` (shown as the generic suggestions failure, P-R33) |
| 404 | `notFound` |
| 429 (quota), 5xx, other | `server` (with `statusCode`) |
| connect/send/receive timeout | `timeout` |
| no connection | `offline` |
| cancelled | `unknown` with `debugMessage: 'cancelled'` (ignore quietly) |
| body not JSON, wrong shape, Details without address or valid location | `invalidResponse` |
| no key configured | `NoAddressSearch`: `suggest` returns `Ok([])`, no error |

The key is never in a URL, a body, a log or a failure message.

## App restriction headers (Q21)
Google checks an application-restricted key against these request headers:
- iOS: `X-Ios-Bundle-Identifier: tech.fenna.navigatemyday`. **Sent.**
- Android: `X-Android-Package: tech.fenna.navigatemyday` **and** `X-Android-Cert: <SHA-1 of the signing certificate, 40 hex characters, no colons>` (Google's docs: "convert the resulting 20-byte digest to a Base16 (hexadecimal) encoded string without any delimiters or prefixes"; the Cloud Console UI shows colons, the header does not). `google_app_identity.dart` accepts a SHA-1 in either form and sends it uppercase without colons; **any other value (for example a SHA-256) is dropped, never sent.** The lookup is injectable (`androidCertLookupProvider`, `AndroidCertLookup`).
- **The Android certificate is read over a method channel** (chosen 2026-11-15). `package_info_plus` `buildSignature` was rejected: since 8.0.0 it is the SHA-256 of the signing certificate, which Google does not accept. Instead `android/app/src/main/kotlin/tech/fenna/navigatemyday/MainActivity.kt` answers `navigatemyday/app_identity` / `signingCertSha1` with the SHA-1 of the certificate the APK is signed with (`GET_SIGNING_CERTIFICATES` -> `signingInfo.apkContentsSigners` on API 28+, `GET_SIGNATURES` below), as 40 uppercase hex characters, or null on any failure. Dart side: `MethodChannelAndroidCertLookup` (`lib/data/places/method_channel_android_cert_lookup.dart`), wired to `androidCertLookupProvider`; it returns null off Android and on `PlatformException` / `MissingPluginException`, and drops anything that is not a SHA-1. A null means the package header only (an Android-restricted key then answers 403 and the app falls back to manual entry). Checked: `flutter build apk --debug` compiles the Kotlin; the value itself has not been compared on a device.
- Debug and release builds are signed differently (`android/key.properties` for release), and Play App Signing re-signs again. Each SHA-1 that ships must be on the Android key.

The constants in `google_app_identity.dart` must match `ios/Runner.xcodeproj` and `android/app/build.gradle.kts`.

## Key setup (Marcus, Google Cloud Console)
**A key supports only one application-restriction type** (iOS apps *or* Android apps), so there are two keys, one per platform (decided 2026-11-15). Each build gets only its own key; build iOS and Android from env files that fill the matching variable (the other may stay empty).

Common steps, for each key:
1. Cloud Console -> APIs & Services -> Library -> enable **Places API (New)** (not the legacy "Places API"). Billing must be enabled on the project.
2. APIs & Services -> Credentials -> Create credentials -> API key. Name it for the platform and environment (for example `nmd-places-ios-prod`).
3. **API restriction**: *Restrict key* -> select only **Places API (New)**.
4. **Quota cap**: APIs & Services -> Places API (New) -> Quotas & System Limits -> set a daily cap on Autocomplete and Place Details requests, and add a billing budget alert.

iOS key:
- **Application restriction**: *iOS apps* -> add bundle ID `tech.fenna.navigatemyday`.
- Put the value in `env/<name>.json` as `GOOGLE_PLACES_API_KEY_IOS`.

Android key:
- **Application restriction**: *Android apps* -> add package `tech.fenna.navigatemyday` with each SHA-1: debug, release/upload (`./gradlew signingReport`), and Play App Signing (Play Console -> App integrity). The console takes colons.
- Put the value in `env/<name>.json` as `GOOGLE_PLACES_API_KEY_ANDROID`.
- Get the SHA-1 of each signing key you ship (the app sends whichever key signed the installed build, so every one must be on the key):
  - Debug: `cd android && ./gradlew signingReport`, variant `debug`, line `SHA1:`; or `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`.
  - Release / upload: the same `signingReport` with `android/key.properties` present (variant `release`), or `keytool -list -v -keystore <upload keystore> -alias <alias>`.
  - Play App Signing: Play Console -> Release -> Setup -> App signing (App integrity) -> *App signing key certificate* SHA-1. Builds installed from Play are re-signed with this key, not the upload key.
  Without `android/key.properties` the release build is signed with the debug key (`docs/integrations/google.md`), so its SHA-1 is the debug one.

Never commit a key or paste it in a chat or an issue. Rotate a leaked key: create a new one, update the env files, delete the old one.

Before relying on an application restriction, test that a request with a wrong bundle ID or package is rejected (Google's advice for mobile web-service calls: https://developers.google.com/maps/api-security-best-practices). If it is not rejected, proxy the calls through our backend instead.

## Coordinate refresh (30-day policy)
Google's policies allow storing a place ID indefinitely but latitude/longitude for at most 30 consecutive calendar days (https://developers.google.com/maps/documentation/places/web-service/policies, "Exceptions from caching restrictions"). Decided 2026-11-15: keep coordinates, refresh them.
- `SavedPlace.coordinatesFetchedAt` (UTC, nullable, drift column `coordinates_fetched_at`) is set to now when `create` or `update` receives coordinates together with a `googlePlaceId` (they came from Place Details), and when the coordinates or place id change. It is null for typed text and for coordinates with no place id (not Google's: no expiry).
- `PlaceCoordinateRefresher.refreshExpired()` (the UI calls it when Places loads) finds places whose `coordinatesFetchedAt` is 30 days or more in the past and calls Place Details for the `googlePlaceId` with the Details mask above. On success it stores the new `lat`/`lng` and stamps now (`PlacesRepository.updateCoordinates`, which leaves `updatedAt` alone). On **any** failure (not found, no key, offline, quota, bad response) it clears `lat`, `lng` and `coordinatesFetchedAt` and keeps the address and place id: expired coordinates must not stay on the device.
- A place is tried at most once per 24 hours (in memory, reset on restart); overlapping calls share one run; the method never throws.
- Because a failure clears coordinates, a phone that is offline for more than 30 days loses the coordinates until the next successful refresh. They are not used by "Go" (it uses the address text) in M6.
- The refresh happens only when the app runs. Coordinates are not deleted while the app is closed, so the guarantee is "not kept past 30 days once the app is opened", which Marcus accepted.

## Billing
Billed per SKU. A session is Autocomplete requests that end in one Place Details request with the same token; an abandoned session (no Details call) or a reused token is billed per request. Debounce (300 ms), min 2 characters and the field masks above keep this small. Check the current prices and any free tier on Google's pricing page; do not rely on this file for numbers.

## Privacy (Q23, accepted)
Typed address text is sent to Google while the user types (from 2 characters, debounced), together with the language code and the session token. The device's IP address is visible to Google as for any request. No account, device id, group data, or saved places are sent. Marcus updates the privacy policy and the App Store / Play data-safety labels before release. There is no in-app consent screen and no per-user switch: with a key configured, typing in the address field always sends the text, so the policy text must say so plainly. Without a key (`NoAddressSearch`) nothing is sent.

## Google terms
- **Caching**: handled by the 30-day refresh above.
- **Attribution**: Places content shown without a Google map must carry the Google logo / attribution. The suggestion list in the editor needs it (UI work, `feature-builder`; `a11y-designer` to confirm the placement).

## Sources
- Autocomplete (New): https://developers.google.com/maps/documentation/places/web-service/place-autocomplete
- Place Details (New): https://developers.google.com/maps/documentation/places/web-service/place-details
- Session tokens: https://developers.google.com/maps/documentation/places/web-service/session-tokens
- API key restrictions: https://cloud.google.com/docs/authentication/api-keys
- Policies and attributions: https://developers.google.com/maps/documentation/places/web-service/policies
