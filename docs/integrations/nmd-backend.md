# NMD backend (shared groups)

Shared groups (family or care teams) sync through the NMD backend, which is part of the fenna.tech server. The server code and its full API reference live in the fenna repo. This file covers what the app needs. Client code: `lib/data/groups/` and `lib/data/http/`. Groups behaviour: `docs/design/groups/spec.md`.

There's no OAuth scope, client ID or platform config. The backend uses a device ID and a bearer token per group.

## Endpoints
All paths are under the base URL (`NMD_API_BASE_URL`, default `https://fenna.tech/api/nmd`).

| Method | Path | Auth / role | Purpose |
|---|---|---|---|
| `POST` | `/sync` | `X-Device-Id` + tokens in the body | Incremental sync across groups |
| `POST` | `/groups` | `X-Device-Id` | Create a group (caller becomes owner) |
| `POST` | `/groups/join` | `X-Device-Id` | Join by code, as editor or viewer |
| `POST` | `/groups/restore` | `X-Device-Id` | Reissue tokens for this device's memberships |
| `PATCH` | `/groups/:id` | owner | Rename or rotate the join code |
| `DELETE` | `/groups/:id` | owner | Delete a group |
| `GET` | `/groups/:id/members` | owner | List members |
| `PATCH` | `/groups/:id/members/me` | viewer and up | Update this device's name |
| `DELETE` | `/groups/:id/members/me` | viewer, editor | Leave (owners can't leave) |
| `DELETE` | `/groups/:id/members/:memberId` | owner | Remove a member |
| `POST`, `PATCH`, `DELETE` | `/groups/:id/places[/:placeId]` | editor and up | Shared places (geocoded on the server) |
| `POST`, `PATCH`, `DELETE` | `/groups/:id/events[/:eventId]` | editor and up | Shared events (geocoded on the server) |
| `PUT` | `/groups/:id/daysheet/:date` | editor and up | Ordered event IDs for a day (no UI at the moment) |

Health check: `GET <origin>/api/health` returns `{ok: true}`.

Errors come back as `{error, code}` with `code` one of `bad_request`, `unauthorized`, `forbidden`, `not_found`, `conflict`, `gone` or `server`.

## Client behaviour
| Topic | Now |
|---|---|
| Transport | dio, 10 s connect / 20 s receive timeouts, plain-text responses parsed by the repository |
| Base / health URL | `AppEnv.nmdApiBaseUrl` (`NMD_API_BASE_URL`, default `https://fenna.tech/api/nmd`); health is derived as `<origin>/api/health` |
| `X-Device-Id` | random UUID v4 created on first use, stored in secure storage as `nmd.deviceID`, never regenerated; storage failure is `AppFailure.storage` |
| Tokens | secure storage `nmd.token.<groupId>` (iOS Keychain `first_unlock`, Android Keystore via `flutter_secure_storage` defaults); written after create / join / restore, deleted on delete, leave, and sync tombstones (`deletedGroupIds`, `revokedGroupIds`); never in app state or logs. Missing/empty token in a create, join or restore answer is `invalidResponse` and nothing is stored |
| `Idempotency-Key` | a UUID on every POST/PATCH/PUT/DELETE except `/sync` and `/groups/restore`; kept on every retry |
| 401 | group calls: one `POST /groups/restore` (concurrent 401s share one), then one retry with the refreshed token; if the group's token is unchanged after restore there is no retry and the call fails `unauthorized`. `/sync`: restore once per `syncAll`. Create/join/restore never restore. A body `code: unauthorized` counts as 401 |
| Retry | GET, PUT, DELETE only (POST/PATCH never), at most 2 retries, on connection errors and 429/502/503/504; exponential backoff (500 ms base, 50-100% jitter), `Retry-After` (seconds or HTTP date) honoured, a wait over 30 s is not waited for. 400/403/404/409/410/500 are never retried |
| Sync | `syncAll`: at most 50 pages, one cursor reset on 410 (a second 410 is `gone`), previous cursor kept when a page has none, `hasMore` without a cursor is `invalidResponse`, single-flight, no request when no token is stored; malformed rows in a page are dropped |
| Event times | parsed to UTC (offset-less strings are read as UTC, safe because the server always returns `Z`), sent as UTC `...Z`; a missing or unparsable time is `invalidResponse` (single item) or a dropped row (sync), never 1970 |
| Paths | every path segment is percent-encoded |
| Errors | `Result<T, AppFailure>`; kinds `offline`, `timeout`, `unauthorized`, `forbidden`, `notFound`, `conflict`, `gone`, `badRequest`, `server` (5xx, 429 and any other status), `invalidResponse`, `storage`, `unknown` (TLS, cancel). Raw server text is in `debugMessage` for logs only |
| Cold start | `restoreIfEmpty()` calls `/groups/restore` once per run when no token is stored |


## Server rules the app relies on
- **Roles:** owner, editor or viewer. The joiner picks editor or viewer (`asViewer`), so anyone with the code can join as an editor. Roles can't change after joining.
- **Join code:** only the owner receives `joinCode`. The owner can rotate it. Codes are 4 to 20 characters, uppercase letters and digits (generated codes have 6). The app's join field accepts 4 to 12.
- **Members list** is owner only. Editors and viewers get a 403, so the app shows the Invite and Members sheet to owners only.
- **Times:** requests send UTC with `Z`. Responses are always UTC with `Z`. `endsAt` can't be before `startsAt`. There's no all-day flag or time zone field.
- **Idempotency:** the same device ID and `Idempotency-Key` replays the stored answer for anything but a 5xx.
- **Restore** needs no bearer token. A new device ID (for example after a reinstall that lost secure storage) has nothing to restore.

### Limits
Characters after trimming.

| Field | Limit |
|---|---|
| Group `name` | trimmed, 1-120 |
| Place `name` | trimmed, 1-120 |
| Place `address` | trimmed, 1-400 |
| Event `title` | trimmed, 1-120 |
| Event `address` | trimmed, 1-400 |
| Join `code` | 4-20 chars, normalized to uppercase alphanumeric (generated codes are 6, e.g. `K7M4P9`) |
| `deviceName` | trimmed, 1-60 |
| `idToken` | 20-8000; `provider` is `google` or `microsoft` and required with `idToken` |
| `X-Device-Id` | trimmed, 8-128 |
| Day sheet `eventIds` | max 200 |
| Sync `tokens` | max 100 groups; 500 rows per table per page |

## Known gaps
- After a 401 the retry reuses the same `Idempotency-Key`. If the server stored the 401, the retry replays it. A fresh key for the retry would be safer.
- If an expired token on `/sync` is reported as `revoked` rather than 401, the app drops the group without trying a restore.
- The repository doesn't check that the end is after the start, so the form has to.
- A create's `id` must be a UUID (`uuidV4()` in `lib/data/http/uuid_v4.dart`) or null.
- A slow server-side geocode can time out a create that actually succeeded. Sending a client `id` on every create avoids a duplicate on retry.
- Invalid code, removed from group and owner can't leave all show the same generic error.

## Open questions for the server
- Rate limits and the 429 body. Which endpoints return 410.
- The status for an invalid, rotated or blocked join code.
- Token lifetime, and whether `restore` invalidates old tokens.
- Whether the idempotency store also replays 401 and 403 answers.
- What happens to a day sheet when one of its events is deleted.
