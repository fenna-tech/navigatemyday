# NMD backend contract (fenna.tech)

**Server contract (authoritative, supplied by Marcus 2026-11-15): `docs/integrations/fenna-api-structure.md`.** `as:N` below is a line in that file. Section 1 describes how the Flutter client implements the contract, section 2 lists where the client still differs from the server, and section 3 lists the server facts the app relies on.

The old `NmdApiClient` and `GroupsController` (and the earlier notes on what they sent and tolerated) are removed; history keeps them. Client code: `lib/data/groups/` and `lib/data/http/`. Groups behavior: `docs/design/groups/spec.md`.

## 1. Client data layer (as built)

Code: `lib/data/http/` (dio client), `lib/data/groups/` (`GroupsRepository`, `NmdGroupsRepository`, `AppFailure`, models), `lib/data/storage/` (secure storage). Contract endpoints and payloads are unchanged; the differences are client behavior. No OAuth scope, client ID or platform config is involved (the NMD backend uses a device id and per-group bearer tokens).

| Topic | Now |
|---|---|
| Transport | dio, 10 s connect / 20 s receive timeouts, plain-text responses parsed by the repository |
| Base / health URL | `AppEnv.nmdApiBaseUrl` (`NMD_API_BASE_URL`, default `https://fenna.tech/api/nmd`); health is derived as `<origin>/api/health` |
| `X-Device-Id` | random UUID v4 created on first use, stored in secure storage as `nmd.deviceID`, never regenerated; storage failure is `AppFailure.storage` |
| Tokens | secure storage `nmd.token.<groupId>` (iOS Keychain `first_unlock`, Android Keystore via `flutter_secure_storage` defaults); written after create / join / restore, deleted on delete, leave, and sync tombstones (`deletedGroupIds`, `revokedGroupIds`); never in app state or logs. Missing/empty token in a create, join or restore answer is `invalidResponse` and nothing is stored |
| `Idempotency-Key` | a UUID on every POST/PATCH/PUT/DELETE except `/sync` and `/groups/restore`; kept on every retry |
| 401 | group calls: one `POST /groups/restore` (concurrent 401s share one), then one retry with the refreshed token; if the group's token is unchanged after restore there is no retry and the call fails `unauthorized`. `/sync`: restore once per `syncAll`. Create/join/restore never restore. A body `code: unauthorized` counts as 401 |
| Retry | GET, PUT, DELETE only (POST/PATCH never), at most 2 retries, on connection errors and 429/502/503/504; exponential backoff (500 ms base, 50-100% jitter), `Retry-After` (seconds or HTTP date) honored, a wait over 30 s is not waited for. 400/403/404/409/410/500 are never retried |
| Sync | `syncAll`: at most 50 pages, one cursor reset on 410 (a second 410 is `gone`), previous cursor kept when a page has none, `hasMore` without a cursor is `invalidResponse`, single-flight, no request when no token is stored; malformed rows in a page are dropped |
| Event times | parsed to UTC (offset-less strings are read as UTC, safe because the server always returns `Z`), sent as UTC `...Z`; a missing or unparsable time is `invalidResponse` (single item) or a dropped row (sync), never 1970 |
| Paths | every path segment is percent-encoded |
| Errors | `Result<T, AppFailure>`; kinds `offline`, `timeout`, `unauthorized`, `forbidden`, `notFound`, `conflict`, `gone`, `badRequest`, `server` (5xx, 429 and any other status), `invalidResponse`, `storage`, `unknown` (TLS, cancel). Raw server text is in `debugMessage` for logs only |
| Cold start | `restoreIfEmpty()` calls `/groups/restore` once per run when no token is stored |

Still open with the backend owner: `429` body shape, the status for an invalid or rotated join code, token lifetime, and the other questions in section 3. The server-vs-client differences found on 2026-11-15 are in section 2; the four BLOCKERs there are fixed and pinned by `test/data/groups/nmd_contract_test.dart`.

## 2. Server vs client (checked 2026-11-15 against `lib/data/groups/**`, `lib/data/http/**`)

Severity: `BLOCKER` = the call fails or the feature cannot work; `RISK` = works on the happy path, wrong or unsafe in a reachable case; `INFO` = no action needed or optional.
Path and method check: all 17 server endpoints (`as:42-60`) are implemented by `NmdGroupsRepository` with the same method and path, and the client calls no endpoint the server lacks. Base `/api/nmd` matches `as:38`. No path or method mismatch.
Rows 1-4 (the 2026-11-15 BLOCKERs: create/join `deviceName`, restore `memberships`, sync `deleted`/`revoked`, members `memberId`/`isYou`) are fixed and pinned by `test/data/groups/nmd_contract_test.dart`, so they are removed from this table.

| # | Sev | Area | Server (`as:`) | Client (code) | Effect and fix |
|---|---|---|---|---|---|
| 5 | RISK | Invite code visibility | `joinCode` only when `role` is `owner` (`as:178`); the join answer for an editor has none (`as:248-252`) | `joinCode` defaults to `''`; invite sheet builds `navigatemyday://join/${group.joinCode}` for any role (`group_invite_members_sheet.dart:105,118,417`) | A non-owner would see an empty code and a dead link. Decided 2026-11-15 (groups spec decisions log): the Invite and Members sheet is owner-only. The join link moves to `https://fenna.tech/join/<code>` in M11 |
| 6 | RISK | Member count | group object has no `memberCount` (`as:130-135`); the only count source is `GET /members`, owner-only (`as:364-365`) | `memberCount` defaults to `1` (`group_models.dart:132`) | Every group would show "1 member". Decided 2026-11-15 (groups spec decisions log): owners see the count once the members list has loaded; non-owners see the role only |
| 7 | RISK | Members list for non-owners | `403 forbidden` for editors and viewers (`as:365`) | `listMembers` has no role check; the spec opens the Members sheet for all roles (G-R31) | Non-owners would see an error. Decided 2026-11-15 (groups spec decisions log): only owners open the Members list |
| 8 | RISK | 401 retry and idempotency key | Same `deviceId`+key replays the stored response for any non-5xx (`as:70`) | After a 401 the recovery retries with the **same** key (`nmd_dio.dart:237-239,311-312`) | If the server stores the `401` (depends on whether auth runs before the idempotency check), the retried request replays the `401` and recovery looks broken. A 401 request was not executed, so a fresh key is safe: generate a new key for the post-restore retry. Verify with the backend owner. `api-integrator`: `nmd_dio.dart` |
| 9 | RISK | Sync auth failure shape | invalid tokens: not documented as `401`; a group the token no longer covers is in `revoked` (`as:174`) | restore-once is triggered only by `401`/`code: unauthorized` (`nmd_groups_repository.dart:253`) | An expired (not revoked) token may be reported as `revoked` and the group (and its local data) is dropped without a restore attempt. Confirm with the backend owner; if so, run `restore` before dropping a `revoked` group, or treat `revoked` only after one restore. Backend question |
| 10 | RISK | Event time validation | `endsAt` must not be before `startsAt` (`as:559`); times need an offset (`as:581`) | no start<=end check in the repository; UI check unknown | Invalid span -> `400 bad_request` shown as a generic failure. Validate in the form. `feature-builder` |
| 11 | RISK | Client `id` on create | `id` optional, must be a UUID (`as:479`, `as:578`) | passes any non-null `id` string (`nmd_groups_repository.dart:442,498`) | A non-UUID id -> `400`. Callers must pass `uuidV4()` (`lib/data/http/uuid_v4.dart`) or null. `api-integrator`: document/assert |
| 12 | RISK | Geocoding latency, POST not retried | places/events are geocoded server-side; `lat`/`lng` are `null` when unavailable (`as:462`) | 20 s receive timeout; POST/PATCH never retried (`nmd_dio.dart:52-61`) | A slow geocode can time out a create that actually succeeded; the user retries and gets a duplicate unless an `id` was sent. Send a client `id` on every create and consider retrying keyed POST/PATCH (the server replays by key). `api-integrator` |
| 13 | RISK | Join blocked / join errors | join is blocked for a previously revoked device or account (`as:222`); `409` documented for owner-leave and self-remove (`as:344,441`) | any 403/404/409 maps to a generic failure kind; 410 `gone` on join is treated as `GoneFailure` | Needs distinct copy for "invalid code", "you were removed from this group", and "owner cannot leave". Status for invalid code is not documented. `PRODUCT DECISION` copy; backend question for status |
| 14 | INFO | `changeSeq` | string (`"101"`, `as:215`) | read only when `num` (`nmd_groups_repository.dart:652-653`) | A string is ignored, field stays `0`. It is not used by the new client; sync uses `cursor`. No fix needed (optionally parse numeric strings) |
| 15 | INFO | Casing | server is camelCase only | client accepts camelCase and snake_case | Harmless; snake_case fallbacks can be removed later |
| 16 | INFO | Place/event extra fields | `lat`, `lng`, `updatedAt` on places/events; `updatedAt` on groups, day sheets (`as:137-168`) | not parsed | Coordinates could feed the maps hand-off (`docs/integrations/maps.md`) without a second geocode. Optional |
| 17 | INFO | Write responses | `{ok, changeSeq}` for DELETEs (`as:335-357`) | bodies ignored (`parse: false`) | OK |
| 18 | INFO | Error shape and codes | `{error, code}`; codes `bad_request`, `unauthorized`, `forbidden`, `not_found`, `conflict`, `gone`, `server` (`as:89-96`) | `error_body.dart:54-62` same set; `429` and other statuses -> `server` | Matches. `429` is not documented by the server; the client's 429 retry with `Retry-After` is harmless |
| 19 | INFO | Headers | `X-Device-Id` 8-128 (`as:66`); `Idempotency-Key` optional on non-GET; bearer on `/groups/:id*` (`as:73-74`) | UUID v4 device id; key on all non-GET except `/sync` and `/groups/restore`; bearer via `kGroupIdExtra` | Matches. GETs also send `Content-Type` (harmless). Health call also sends `X-Device-Id` (not required there) |
| 20 | INFO | Sync request/paging | `tokens` max 100 groups; 500 rows per table per page; cursor opaque base64url (`as:121-122`, `as:102`) | one global cursor, 50-page cap, resets cursor on 410 | Matches. Which request returns `410` is not documented |
| 21 | INFO | Day sheet | `PUT /groups/:id/daysheet/:date`, `eventIds` max 200, deduped, all ids must belong to the group and be live (`as:662-680`); day sheets come in `daySheets[]`, no day-sheet tombstones in `deleted` (`as:169-173`) | `putDaySheet` and sync parsing implemented; no UI (Day sheet removed from Groups, spec G-R23/G-R28) | Matches. `date` carries no timezone: which calendar day it means is a product decision if the feature returns. Server has no delete-day-sheet endpoint; clearing = `PUT` with `[]` |
| 22 | INFO | Roles | owner / editor / viewer; writes need `editor`+, group PATCH/DELETE and members list/revoke need `owner` (`as:42-60`); no endpoint changes a member's role | `GroupRole.canEdit` exists | Role is fixed at join. Viewer write attempts return `403`. Matches |
| 23 | INFO | Health | `GET /api/health` -> `{ok: true}` after `SELECT 1` (`as:24-32`) | `checkHealth` true only on status 200 | Matches |

## 3. Server facts (from `docs/integrations/fenna-api-structure.md`)

### 3.1 Roles and the join code
- The role is **chosen by the joiner**, not bound to the code: `asViewer` defaults to `false` and joins as `editor`; `true` joins as `viewer` (`as:241`). Anyone holding the code can join as editor, and the owner cannot issue a viewer-only code. There is no endpoint to change a role later.
- Only the **owner** receives `joinCode` (sync, create, restore, `PATCH` group; `as:178`). A viewer or editor never gets it from the server. `rotateCode: true` (owner only, `as:289-305`) replaces it.
- The members list is owner only (`as:365`); editors and viewers get `403`.

### 3.2 Limits
| Field | Limit | Source |
|---|---|---|
| Group `name` | trimmed, 1-120 | `as:201`, `as:305` |
| Place `name` | trimmed, 1-120 | `as:480` |
| Place `address` | trimmed, 1-400 | `as:481` |
| Event `title` | trimmed, 1-120 | `as:579` |
| Event `address` | trimmed, 1-400 | `as:580` |
| Join `code` | 4-20 chars, normalized to uppercase alphanumeric (generated codes are 6, e.g. `K7M4P9`) | `as:240` |
| `deviceName` | trimmed, 1-60 | `as:85` |
| `idToken` | 20-8000; `provider` is `google` or `microsoft` and required with `idToken` | `as:86-87` |
| `X-Device-Id` | trimmed, 8-128 | `as:66` |
| Day sheet `eventIds` | max 200 | `as:680` |
| Sync `tokens` | max 100 groups; 500 rows per table per page | `as:122`, `as:102` |

Limits are in characters after trimming; the server does not state how it counts (UTF-16 vs code points). The UI join field accepts 4-12 characters (spec); the server accepts up to 20. Not stated: whether group names must be unique (no `409` documented for it).

### 3.3 Event times
- Request: `startsAt`/`endsAt` are "ISO 8601 datetime **with offset**" (`as:574-575,581`), e.g. `2026-11-16T13:30:00Z`. A string without an offset does not meet the documented format; the doc does not say the status, expect `400 bad_request`. The old client sent offset-less strings for local `DateTime`s (the removed client) and would have failed; the new client always sends UTC with `Z` (`group_models.dart:88`, `nmd_groups_repository.dart:496-497,520-521`).
- Response: always UTC with milliseconds and `Z` (`2026-11-16T13:30:00.000Z`, `as:593-594`). The client reads an offset-less string as UTC (`group_models.dart:69-85`), which is safe because the server never returns one.
- The server stores one instant per time: no all-day flag, no timezone field, no end-exclusive date semantics. All-day and multi-day behavior is deferred (groups spec decisions log); day sheets use a bare `YYYY-MM-DD` (`as:662`) with no timezone, so whose local day it means is also undecided.
- `endsAt` must not be before `startsAt` (`as:559`); equal is allowed.

### 3.4 Idempotency and sync semantics
- `Idempotency-Key` is optional on non-GET; the same `deviceId`+key replays the stored response for any non-5xx answer (`as:70`). 5xx answers are not stored, so a retry after 5xx re-executes.
- `/sync` is a POST with tokens in the body; groups removed or revoked arrive in `deleted.groups` / `revoked` (`as:169-175`); `joinCode` only for owner rows.
- `restore` reissues a fresh token per active membership of `X-Device-Id`; it needs no bearer (`as:260-261`). A new device id (reinstall without secure-storage recovery) has no memberships to restore.

### 3.5 Open questions for the backend owner
- Rate limits and the `429` body (not listed in `as:96`); which endpoints return `410 gone`.
- The status for an invalid, rotated or blocked join code (the doc says only that join is "blocked" for a revoked device or account, `as:222`).
- Whether an invalid or expired token on `/sync` is a `401` or is reported in `revoked` (`as:174`). If it is `revoked`, the client drops local data without a restore attempt (section 2, row 9).
- Token lifetime, and whether `restore` invalidates the old tokens.
- Whether the idempotency store also replays `401`/`403` answers (section 2, row 8).
- What happens to a day sheet when one of its events is deleted.
