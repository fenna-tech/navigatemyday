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
| Provider (demo -> fake, no key -> `NoAddressSearch`) | `lib/data/places/places_providers.dart` (`addressSearchProvider`) |
| Fake (demo and tests) | `lib/data/fakes/fake_address_search.dart` |
| Key | `GOOGLE_PLACES_API_KEY` in `env/<name>.json` (read by `AppEnv.googlePlacesApiKey`). Example files carry an empty value; real files are untracked |

`GOOGLE_MAPS_API_KEY` is a different, still unused key.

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
- iOS: `X-Ios-Bundle-Identifier: tech.fenna.NavigateMyDay`. **Sent.**
- Android: `X-Android-Package: tech.fenna.navigatemyday` **and** `X-Android-Cert: <SHA-1 of the signing certificate, 40 hex characters, no colons>`. **Only the package is sent today.** Reading the signing certificate at runtime needs platform code or a plugin (for example `package_info_plus` `buildSignature`, unverified), which is a new dependency and needs Marcus's approval. Until then an Android-restricted key rejects Android calls with 403 and suggestions silently fall back to manual entry (P-R33).
- Debug and release builds are signed differently (`android/key.properties` for release), and Play App Signing re-signs again. Each SHA-1 that ships must be on the key.

The constants in `google_app_identity.dart` must match `ios/Runner.xcodeproj` and `android/app/build.gradle.kts`.

## Key setup (Marcus, Google Cloud Console)
**A key supports only one application-restriction type** (iOS apps *or* Android apps, not both). Google: "You can apply only one application restriction type at a time." So one `GOOGLE_PLACES_API_KEY` cannot carry both restrictions. Pick one:
1. **Two keys** (recommended): an iOS key restricted to the bundle ID and an Android key restricted to package + SHA-1s. The app has one key setting today, so iOS and Android builds need different env files (for example `env/prod-ios.json`, `env/prod-android.json`), or the app gets two settings (`GOOGLE_PLACES_API_KEY_IOS` / `_ANDROID`; `api-integrator` can add that).
2. **One key, no application restriction**, API restriction and quota cap only. Weakest: anyone who extracts the key can use it within the cap.

Steps for each key:
1. Cloud Console -> APIs & Services -> Library -> enable **Places API (New)** (not the legacy "Places API"). Billing must be enabled on the project.
2. APIs & Services -> Credentials -> Create credentials -> API key. Name it for the platform and environment.
3. **Application restriction**:
   - iOS: *iOS apps* -> add bundle ID `tech.fenna.NavigateMyDay`.
   - Android: *Android apps* -> add package `tech.fenna.navigatemyday` with each SHA-1: debug, release/upload (`./gradlew signingReport`), and Play App Signing (Play Console -> App integrity). The console shows colons; the app sends hex without colons.
4. **API restriction**: *Restrict key* -> select only **Places API (New)**.
5. **Quota cap**: APIs & Services -> Places API (New) -> Quotas & System Limits -> set a daily cap on Autocomplete and Place Details requests, and add a billing budget alert.
6. Put the value in the untracked `env/<name>.json` as `GOOGLE_PLACES_API_KEY`. Never commit it, never paste it in a chat or an issue.
7. Rotate the key if it leaks: create a new one, update the env files, delete the old one.

Before relying on app restrictions, test that a request with a wrong bundle ID or package is rejected (Google's own advice for mobile web-service calls: https://developers.google.com/maps/api-security-best-practices). If it is not rejected, proxy the calls through our backend instead.

## Billing
Billed per SKU. A session is Autocomplete requests that end in one Place Details request with the same token; an abandoned session (no Details call) or a reused token is billed per request. Debounce (300 ms), min 2 characters and the field masks above keep this small. Check the current prices and any free tier on Google's pricing page; do not rely on this file for numbers.

## Privacy (Q23, accepted)
Typed address text is sent to Google while the user types (from 2 characters, debounced), together with the language code and the session token. The device's IP address is visible to Google as for any request. No account, device id, group data, or saved places are sent. Marcus updates the privacy policy and the App Store / Play data-safety labels before release. There is no in-app consent screen and no per-user switch: with a key configured, typing in the address field always sends the text, so the policy text must say so plainly. Without a key (`NoAddressSearch`) nothing is sent.

## Google terms to check before release (flagged to the PM)
- **Caching**: Google's policies allow storing the place ID indefinitely but latitude/longitude for at most 30 consecutive calendar days (https://developers.google.com/maps/documentation/places/web-service/policies, "Exceptions from caching restrictions"). The spec stores `lat`, `lng` and `googlePlaceId` for each saved place without an expiry (P-R34, section 4). The "Autocomplete for end user addresses" exception covers the selected street address for that user's own transaction; coordinates are not obviously covered. Marcus to decide: keep as spec'd, drop `lat`/`lng` from storage (keep the place id), or refresh coordinates within 30 days.
- **Attribution**: Places content shown without a Google map must carry the Google logo / attribution. The suggestion list in the editor needs it (UI work, `feature-builder`; `a11y-designer` to confirm the placement).

## Sources
- Autocomplete (New): https://developers.google.com/maps/documentation/places/web-service/place-autocomplete
- Place Details (New): https://developers.google.com/maps/documentation/places/web-service/place-details
- Session tokens: https://developers.google.com/maps/documentation/places/web-service/session-tokens
- API key restrictions: https://cloud.google.com/docs/authentication/api-keys
- Policies and attributions: https://developers.google.com/maps/documentation/places/web-service/policies
