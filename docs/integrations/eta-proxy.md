# ETA proxy (`GET /api/nmd/eta`), fenna.tech

Status: DRAFT 2026-11-16 (M13-3). The handler below is pasted by Marcus into the separate fenna.tech repo (Vercel). The Android estimator (M13-4) is built against section 2. Nothing in this file is deployed yet.

No OAuth scope, client ID or platform config is involved. The OpenRouteService key lives only in Vercel env, never in the app.

## 1. Purpose and decisions

The Android app has no on-device traffic or routing source (iOS uses MapKit). It asks fenna.tech for a travel time, and fenna.tech calls OpenRouteService (ORS) Directions v2 with a server-side key.

| Topic | Decision (Marcus, 2026-11-15/16) |
|---|---|
| Endpoint | `GET {NMD_API_BASE_URL}/eta`, i.e. `https://fenna.tech/api/nmd/eta`, next to the existing NMD API |
| Auth | `X-Device-Id` (the header the app already sends on every request); missing or invalid is `401` with the NMD error body |
| Upstream | ORS `POST https://api.openrouteservice.org/v2/directions/{profile}`, key `ORS_API_KEY` (Vercel env, already created), sent server-side only, never returned or logged |
| Profiles | `driving` to `driving-car`, `walking` to `foot-walking`, `cycling` to `cycling-regular`; `transit` unsupported |
| Geocoding | on the device; the proxy only takes coordinates |
| Traffic | none (accepted Android drawback); `traffic` is always `false` |
| Caching | server sends `Cache-Control`; the app caches on its own (section 6) |

Code-vs-contract notes for the backend owner:

- `fenna-api-structure.md` (`as:89-96`) lists the error body as `{error, code}` with codes up to `server`; it lists no `422`, `429`, `502` or `503`. The new errors below use `{"error": "<machine_code>", "code": "<machine_code>"}` (both fields identical) so the app can read either field and the shape stays `{error, code}`. For `401` the body is exactly the existing shape (`as:89-96`).
- `as:66` says `X-Device-Id` is a trimmed string of 8-128 chars. The app sends a UUID v4, but the handler validates 8-128 to match the existing handlers, not UUID v4. Tighten only if the existing handlers do.
- The doc does not show the router internals (`src/app/api/[[...route]]/route.ts`, language, framework, rate-limit store). The handler is written as TypeScript with plain Web `Request`/`Response`, so it ports to either a Next.js route handler or the catch-all router; see the porting note in section 3. No rate-limit store is named in `fenna-api-structure.md`, so Upstash Redis is used.

## 2. Contract

### Request

`GET /api/nmd/eta?from=<lat>,<lng>&to=<lat>,<lng>&mode=<driving|walking|cycling>`

| Item | Rule |
|---|---|
| `X-Device-Id` header | required, trimmed, 8-128 chars (app sends a UUID v4) |
| `from` | required, `lat,lng` decimal degrees, lat in [-90, 90], lng in [-180, 180] |
| `to` | same as `from` |
| `mode` | required, `driving`, `walking` or `cycling` (case-insensitive); `transit` is `422 unsupported_mode`; any other value is `400 bad_request` |
| Precision | inputs are rounded to 4 decimals (about 11 m) before the upstream call and before use as a cache key; more than 6 decimals is accepted and ignored |
| Distance | straight-line (haversine) `from` to `to` over 500 km is `422 too_far`, no upstream call |
| Same point | after rounding `from == to` returns `200` with `minutes: 0`, `distance_m: 0`, no upstream call |

The app sends only `X-Device-Id` (no `Idempotency-Key` on GET). No `Authorization` header is needed.

### Responses

| Status | Body | Headers | When |
|---|---|---|---|
| 200 | `{"minutes": 23, "distance_m": 14250, "traffic": false, "source": "ors"}` | `Cache-Control: private, max-age=120` | success. `minutes` = `ceil(duration_s / 60)` (int), `distance_m` = rounded route distance in metres (int), `traffic` always `false`, `source` always `"ors"` |
| 400 | `{"error":"bad_request","code":"bad_request"}` | `no-store` | missing/malformed `from`, `to` or `mode`, out-of-range coordinates, unknown `mode` |
| 401 | `{"error":"Device id is missing or invalid.","code":"unauthorized"}` | `no-store` | `X-Device-Id` missing or not 8-128 chars |
| 404 | `{"error":"no_route","code":"no_route"}` | `no-store` | ORS found no route or no routable point near an end |
| 422 | `{"error":"unsupported_mode","code":"unsupported_mode"}` | `no-store` | `mode=transit` (app treats as unknown) |
| 422 | `{"error":"too_far","code":"too_far"}` | `no-store` | straight-line distance over 500 km |
| 429 | `{"error":"rate_limited","code":"rate_limited"}` | `Retry-After: <seconds>`, `no-store` | per-device 60 per 10 min, or per-IP 120 per 10 min |
| 502 | `{"error":"upstream","code":"upstream"}` | `no-store` | ORS error (5xx, unexpected 4xx, malformed body) or no answer in 8 s |
| 503 | `{"error":"upstream_busy","code":"upstream_busy"}` | `Retry-After: <seconds>`, `no-store` | ORS answered `429` (its own quota) |
| 500 | `{"error":"Internal error.","code":"server"}` | `no-store` | any unhandled error; never contains upstream text |

Client mapping (M13-4): `200` to an estimate; `401` to `unauthorized`; `404`, `422` and `400` to "no estimate" (unknown); `429`/`503` to throttled, honor `Retry-After`; `502`/`500` to `server`; connection failures to `offline`/`timeout`. Retry only on `429`, `502`, `503`, `504` with the existing capped backoff (`lib/data/http/nmd_dio.dart`).

## 3. Handler

Path in the fenna.tech repo: `src/app/api/nmd/eta/route.ts` (Next.js App Router, Node runtime). A specific `eta/route.ts` wins over the catch-all `src/app/api/[[...route]]/route.ts`. If the catch-all router is the only place `/api/nmd/*` is wired (the doc says the root alias `/nmd/*` also serves legacy `api.fenna.tech` calls), either mount `GET /nmd/eta` there by calling `handleEta(request)` from this file, or keep the specific route and add a root alias file at `src/app/nmd/eta/route.ts` that re-exports `GET`. Marcus decides; the handler logic is the same.

Install: `npm i @upstash/ratelimit @upstash/redis` (skip if already in the repo).

```ts
// src/app/api/nmd/eta/route.ts
import { Ratelimit } from "@upstash/ratelimit";
import { Redis } from "@upstash/redis";

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

const ORS_BASE = "https://api.openrouteservice.org/v2/directions";
const UPSTREAM_TIMEOUT_MS = 8_000;
const MAX_STRAIGHT_LINE_M = 500_000;

const PROFILES: Record<string, string> = {
  driving: "driving-car",
  walking: "foot-walking",
  cycling: "cycling-regular",
};

// --- rate limiting (Upstash Redis; env UPSTASH_REDIS_REST_URL / _TOKEN) ---
let limiters: { device: Ratelimit; ip: Ratelimit } | null = null;
function getLimiters() {
  if (limiters) return limiters;
  const redis = Redis.fromEnv();
  limiters = {
    device: new Ratelimit({
      redis,
      limiter: Ratelimit.slidingWindow(60, "10 m"),
      prefix: "nmd:eta:device",
    }),
    ip: new Ratelimit({
      redis,
      limiter: Ratelimit.slidingWindow(120, "10 m"),
      prefix: "nmd:eta:ip",
    }),
  };
  return limiters;
}

// --- responses ---
function json(
  status: number,
  body: unknown,
  headers: Record<string, string> = {},
): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "Content-Type": "application/json",
      "Cache-Control": status === 200 ? "private, max-age=120" : "no-store",
      ...headers,
    },
  });
}

function fail(
  status: number,
  code: string,
  headers: Record<string, string> = {},
): Response {
  return json(status, { error: code, code }, headers);
}

function retryAfterSeconds(resetMs: number): string {
  return String(Math.max(1, Math.ceil((resetMs - Date.now()) / 1000)));
}

// --- parsing ---
function parseDeviceId(request: Request): string | null {
  const id = (request.headers.get("x-device-id") ?? "").trim();
  return id.length >= 8 && id.length <= 128 ? id : null;
}

function clientIp(request: Request): string {
  const fwd = request.headers.get("x-forwarded-for");
  if (fwd) return fwd.split(",")[0].trim();
  return request.headers.get("x-real-ip")?.trim() || "unknown";
}

const NUM = /^-?\d+(\.\d+)?$/;

function parsePoint(raw: string | null): { lat: number; lng: number } | null {
  if (!raw) return null;
  const parts = raw.split(",");
  if (parts.length !== 2) return null;
  const [a, b] = [parts[0].trim(), parts[1].trim()];
  if (!NUM.test(a) || !NUM.test(b)) return null;
  const lat = Number(a);
  const lng = Number(b);
  if (!Number.isFinite(lat) || !Number.isFinite(lng)) return null;
  if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
  const r4 = (n: number) => Math.round(n * 1e4) / 1e4;
  return { lat: r4(lat), lng: r4(lng) };
}

function haversineMeters(
  a: { lat: number; lng: number },
  b: { lat: number; lng: number },
): number {
  const R = 6_371_000;
  const rad = (d: number) => (d * Math.PI) / 180;
  const dLat = rad(b.lat - a.lat);
  const dLng = rad(b.lng - a.lng);
  const h =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(rad(a.lat)) * Math.cos(rad(b.lat)) * Math.sin(dLng / 2) ** 2;
  return 2 * R * Math.asin(Math.min(1, Math.sqrt(h)));
}

// --- handler ---
export async function GET(request: Request): Promise<Response> {
  try {
    // 1. IP limit first, so unauthenticated floods are cheap to reject.
    let rl: { device: Ratelimit; ip: Ratelimit } | null = null;
    try {
      rl = getLimiters();
      const ip = await rl.ip.limit(clientIp(request));
      if (!ip.success) {
        return fail(429, "rate_limited", {
          "Retry-After": retryAfterSeconds(ip.reset),
        });
      }
    } catch {
      rl = null; // Redis unavailable: fail open (logged without PII below)
      console.error("eta: rate limiter unavailable");
    }

    // 2. Auth: X-Device-Id, same body shape as the existing NMD API.
    const deviceId = parseDeviceId(request);
    if (!deviceId) {
      return json(401, {
        error: "Device id is missing or invalid.",
        code: "unauthorized",
      });
    }

    // 3. Device limit.
    if (rl) {
      try {
        const dev = await rl.device.limit(deviceId);
        if (!dev.success) {
          return fail(429, "rate_limited", {
            "Retry-After": retryAfterSeconds(dev.reset),
          });
        }
      } catch {
        console.error("eta: rate limiter unavailable");
      }
    }

    // 4. Validate params.
    const url = new URL(request.url);
    const mode = (url.searchParams.get("mode") ?? "").trim().toLowerCase();
    if (mode === "transit") return fail(422, "unsupported_mode");
    const profile = PROFILES[mode];
    if (!profile) return fail(400, "bad_request");

    const from = parsePoint(url.searchParams.get("from"));
    const to = parsePoint(url.searchParams.get("to"));
    if (!from || !to) return fail(400, "bad_request");

    if (haversineMeters(from, to) > MAX_STRAIGHT_LINE_M) {
      return fail(422, "too_far");
    }
    if (from.lat === to.lat && from.lng === to.lng) {
      return json(200, { minutes: 0, distance_m: 0, traffic: false, source: "ors" });
    }

    // 5. Upstream call. The key never leaves the server and is never logged.
    const apiKey = process.env.ORS_API_KEY;
    if (!apiKey) {
      console.error("eta: ORS_API_KEY is not configured");
      return fail(502, "upstream");
    }

    let upstream: Response;
    try {
      upstream = await fetch(`${ORS_BASE}/${profile}`, {
        method: "POST",
        headers: {
          Authorization: apiKey,
          "Content-Type": "application/json",
          Accept: "application/json",
        },
        body: JSON.stringify({
          coordinates: [
            [from.lng, from.lat],
            [to.lng, to.lat],
          ],
          instructions: false,
          geometry: false,
        }),
        signal: AbortSignal.timeout(UPSTREAM_TIMEOUT_MS),
        cache: "no-store",
      });
    } catch {
      return fail(502, "upstream"); // timeout or network failure
    }

    if (upstream.status === 429) {
      const ra = Number(upstream.headers.get("retry-after"));
      return fail(503, "upstream_busy", {
        "Retry-After": String(Number.isFinite(ra) && ra > 0 ? Math.ceil(ra) : 60),
      });
    }

    if (!upstream.ok) {
      // ORS: 404 / error code 2010 = no routable point; 2009 = route not found.
      let code: number | undefined;
      try {
        const err = await upstream.json();
        code = typeof err?.error?.code === "number" ? err.error.code : undefined;
      } catch {
        /* ignore body */
      }
      if (upstream.status === 404 || code === 2010 || code === 2009) {
        return fail(404, "no_route");
      }
      return fail(502, "upstream");
    }

    let data: any;
    try {
      data = await upstream.json();
    } catch {
      return fail(502, "upstream");
    }
    const summary = data?.routes?.[0]?.summary;
    const duration = Number(summary?.duration);
    const distance = Number(summary?.distance);
    if (!summary || !Number.isFinite(duration) || !Number.isFinite(distance)) {
      return fail(404, "no_route");
    }

    return json(200, {
      minutes: Math.max(0, Math.ceil(duration / 60)),
      distance_m: Math.round(distance),
      traffic: false,
      source: "ors",
    });
  } catch {
    return json(500, { error: "Internal error.", code: "server" });
  }
}
```

Porting notes: the handler uses only `Request`/`Response`, so in a Hono-style catch-all it becomes `app.get("/nmd/eta", (c) => GET(c.req.raw))`. Do not log request URLs (they carry coordinates), device IDs or headers. If the repo already has a shared `X-Device-Id` helper or error helper, swap `parseDeviceId`/`json` for it so behavior stays identical.

## 4. Env vars and deploy (Marcus)

| Variable | Where | Value |
|---|---|---|
| `ORS_API_KEY` | Vercel (Production and Preview), already created | ORS key. Sensitive. Used only in the `Authorization` header to ORS |
| `UPSTASH_REDIS_REST_URL` | Vercel | from the Upstash Redis database (add if the repo has no Redis yet) |
| `UPSTASH_REDIS_REST_TOKEN` | Vercel | same database |

Steps:

1. In the fenna.tech repo create the route file (section 3), `npm i @upstash/ratelimit @upstash/redis` if missing.
2. Create an Upstash Redis database (free tier is enough) and set the two Upstash env vars in Vercel, or point to an existing store.
3. Confirm `ORS_API_KEY` exists for the environments you deploy to; redeploy so it is picked up.
4. Add `GET /api/nmd/eta` to `docs/integrations/fenna-api-structure.md` (the endpoint table, the `422`/`429`/`502`/`503` codes), then deploy (preview first, run section 5, then production).
5. ORS free tier limits (about 2,000 directions requests per day, 40 per minute) apply to the shared key; the 503 path covers an upstream `429`. Check the current limits in the ORS dashboard.

## 5. Smoke tests

Placeholder device ID only; no real key is needed because the ORS key is server-side.

```bash
BASE=https://fenna.tech/api/nmd
DEV=00000000-0000-4000-8000-000000000000

# 200: Union Station to the Lincoln Memorial, driving
curl -i -H "X-Device-Id: $DEV" \
  "$BASE/eta?from=38.8971,-77.0063&to=38.8893,-77.0502&mode=driving"
# expect {"minutes":N,"distance_m":N,"traffic":false,"source":"ors"}, Cache-Control: private, max-age=120

# 401: no device id
curl -i "$BASE/eta?from=38.8971,-77.0063&to=38.8893,-77.0502&mode=driving"

# 400: out of range / malformed / unknown mode
curl -i -H "X-Device-Id: $DEV" "$BASE/eta?from=95,-77&to=38.88,-77.05&mode=driving"
curl -i -H "X-Device-Id: $DEV" "$BASE/eta?from=38.89,-77.00&to=38.88,-77.05&mode=boat"

# 422 unsupported_mode
curl -i -H "X-Device-Id: $DEV" "$BASE/eta?from=38.8971,-77.0063&to=38.8893,-77.0502&mode=transit"

# 422 too_far (Washington to Los Angeles)
curl -i -H "X-Device-Id: $DEV" "$BASE/eta?from=38.8971,-77.0063&to=34.0522,-118.2437&mode=driving"

# 404 no_route (mid-ocean point)
curl -i -H "X-Device-Id: $DEV" "$BASE/eta?from=38.8971,-77.0063&to=36.0,-60.0&mode=driving"
# note: this may return 422 too_far first, since it is over 500 km; use a closer unroutable point if needed

# 429: 61 requests in 10 minutes with the same device id
for i in $(seq 1 61); do
  curl -s -o /dev/null -w "%{http_code}\n" -H "X-Device-Id: $DEV" \
    "$BASE/eta?from=38.8971,-77.0063&to=38.8893,-77.0502&mode=walking"
done | sort | uniq -c
# expect 60 x 200 and 1 x 429 with a Retry-After header
```

Use a throwaway device ID for the 429 test so a real installation is not limited.

## 6. Notes

- **App caching (M13-4, not the server's job):** cache a result for 10 minutes per destination + mode + origin cell of about 500 m; within 30 minutes of an event start use a 2 minute cache. The server's `max-age=120` is only a hint; dio does not honor it unless a cache interceptor is added.
- **App call:** dio via the existing NMD client (`lib/data/http/nmd_dio.dart`), base URL `AppEnv.nmdApiBaseUrl` (default `https://fenna.tech/api/nmd`), so the request is `GET {base}/eta`. No new `AppEnv` key, no new scope or platform config. The `X-Device-Id` interceptor already adds the header. The call is not group-scoped, so it must not use `kGroupIdExtra` or the 401 restore-once path (there is no token to restore); a `401` here means the device ID is invalid and is not retried. The repository returns `Result<EtaEstimate, AppFailure>`; `404`/`422`/`400` map to an "unknown" estimate rather than an error.
- **Privacy:** coordinates go to fenna.tech and then to ORS. Neither side should log them. The privacy text and store data-safety answers need to mention approximate travel-time lookups (PM/Marcus to decide).
- **Volume:** ORS free tier is shared by all users. If volume grows, move to a self-hosted Valhalla (same contract; only the upstream block changes), or a paid ORS plan.
- **Android has no traffic:** `traffic` is always `false`; the app should not present Android ETAs as traffic-aware.
