# Travel times on Android (ETA proxy)

Android has no on-device traffic or routing source (iOS uses MapKit). The Android app asks the fenna.tech server for a travel time, and the server calls OpenRouteService (ORS) Directions with its own key. The ORS key lives only on the server, never in the app. The server code is in the fenna repo.

App code: `lib/data/eta/ors_route_time_source.dart`, over the existing NMD dio client (`lib/data/http/nmd_dio.dart`).

## Request
`GET {NMD_API_BASE_URL}/eta?from=<lat>,<lng>&to=<lat>,<lng>&mode=<driving|walking|cycling>`

- `X-Device-Id` is the only header, added by the NMD client's interceptor. The call isn't tied to a group, so there's no bearer token and no restore-once on 401.
- Coordinates are geocoded on the device. The server rounds them to 4 decimals (about 11 m).
- `transit` isn't supported. Straight-line distances over 500 km aren't looked up.

## Responses
| Status | Body or meaning | App result |
|---|---|---|
| 200 | `{"minutes", "distance_m", "traffic": false, "source": "ors"}` | Estimate |
| 400, 404 `no_route`, 422 `unsupported_mode` / `too_far` | No estimate possible | Unknown (not an error) |
| 401 | Device ID missing or invalid | `unauthorized`, not retried |
| 429, 503 | Rate limit (60 per device per 10 minutes) or ORS quota, with `Retry-After` | Throttled |
| 500, 502 | Server or ORS failure | `server` |

Retries only on 429, 502, 503 and 504, with the existing capped backoff.

## Notes
- **Caching:** the app caches a result for 10 minutes per destination, mode and origin cell of about 500 m, or 2 minutes within 30 minutes of an event start. The server's `max-age=120` is only a hint.
- **No traffic:** `traffic` is always false, so Android ETAs shouldn't be presented as traffic-aware.
- **Privacy:** coordinates go to fenna.tech and then to ORS. Neither side logs them. The privacy policy and store data-safety answers must cover travel-time lookups.
