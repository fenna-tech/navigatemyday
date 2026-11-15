# NMD backend contract (fenna.tech), as implemented in `NmdApiClient`

Source of truth: `lib/features/groups/data/nmd_api_client.dart` (`:N` below), `lib/features/groups/models/group_models.dart` (`gm:N`), `lib/features/groups/controllers/groups_controller.dart` (`gc:N`), `test/features/groups/nmd_api_client_test.dart` (`t:N`). Extracted 2026-11-15 for M3 (`docs/design/groups/spec.md`). This documents what the **client sends and tolerates**; the server's own validation, error codes beyond those below, rate limits and field limits are **not visible in the code** and are marked UNKNOWN. Line numbers are post `dart format` (the inventory/app-map numbers were stale).

Status: M3 step 3 added the new data layer (section 10), which supersedes `NmdApiClient`; the old client stays only until the Groups controller is rewired. Status of the old client: it is **never constructed in `lib/`** (`GroupsController()` at `lib/app/app_shell.dart:43`); only tests build it (`t:18`). `AppEnv.nmdApiBaseUrl` (`lib/core/config/app_env.dart:50`) is defined but read nowhere.

## 1. Base

| Item | Value | Source |
|---|---|---|
| Base URL | `https://fenna.tech/api/nmd` (constructor default; `AppEnv.nmdApiBaseUrl` default is an independent copy, unused) | `:15`, `app_env.dart:50-53` |
| Health URL | `https://fenna.tech/api/health` (separate from base; not env-configurable) | `:16` |
| Transport | `dart:io` `HttpClient`; **no connect/request timeout, no retry** | `:10,22,51-72` |
| Body encoding | JSON UTF-8, `Content-Length` set; GET/DELETE send no body (null body) | `:66-70` |
| Response parsing | empty body -> `null`; JSON -> decoded; non-JSON success body -> raw string | `:95-103` |

## 2. Headers

| Header | When | Source |
|---|---|---|
| `Content-Type: application/json` | every request, including GET | `:53` |
| `X-Device-Id: <deviceId>` | every request; 8-128 chars (constructor `assert`, debug only); never in a JSON body (test `t:38`) | `:9,18-21,54` |
| `Authorization: Bearer <token>` | when the call passes a non-empty per-group token (all `/groups/:id...` calls); **not** on `/groups`, `/groups/join`, `/groups/restore`, `/sync` | `:56-58` |
| `Idempotency-Key: <key>` | non-GET only, and only if the caller passes a non-empty key. **No caller in `lib/` passes one** (controller methods accept it, UI never supplies it) | `:60-64` |

## 3. Errors (all calls except `checkHealth`)

- HTTP status >= 400 -> `NmdApiException(statusCode, code, message)` (`:75-93`, `gm:516-562`).
- Error body shape the client understands: `{"error": "<msg>", "code": "<code>"}`; `message` is accepted as an alias for `error`; if `code` is absent it is derived from the status (`gm:527-538`).
- Non-JSON or empty error body -> message = HTTP reason phrase, else `HTTP <status>`; code derived (`:86-92`).
- Status -> default code: 400 `bad_request`, 401 `unauthorized`, 403 `forbidden`, 404 `not_found`, 409 `conflict`, 410 `gone`, anything else (incl. 5xx and 402/422/429) `server` (`gm:540-557`).
- Server-provided `code` strings other than `gone` and `unauthorized`: UNKNOWN. The code only branches on `410`/`gone` and `401`/`unauthorized` (`gc:580,583`).
- Not wrapped as `NmdApiException` (leak through): `SocketException`, `HandshakeException`, `TlsException`, `FormatException` (e.g. `DateTime.parse` on a bad event time, `gm:271-277`), `TypeError` (e.g. `list as List<dynamic>` when `groups`/`members` is not a list, `:202-204,331-334`).
- 401 restore-once and 410 cursor reset are implemented only inside `GroupsController.syncAll` (`gc:558-603`), never in the client.

## 4. Response tolerance (parsing)

- Every parser accepts **camelCase and snake_case** keys (`joinCode`/`join_code`, `memberCount`/`member_count`, `changeSeq`/`change_seq`, `displayName`/`display_name`/`name`, `isMe`/`is_me`, `groupId`/`group_id`, `startsAt`/`starts_at`, `endsAt`/`ends_at`, `eventIds`/`event_ids`, `daySheets`/`day_sheets`, `deleted*Ids`/`deleted_*_ids`, `revokedGroupIds`/`revoked_group_ids`, `hasMore`/`has_more`) (`gm:51-62,129-140,201-208,263-278,341-350,415-456`).
- Wrapper objects are optional: `{group: {...}}` or the group fields at top level (`:148-150` and equivalents); `{member}`, `{place}`, `{event}`, `{daySheet}` or `{daysheet}` likewise (`:315-317,380-382,412-414,459-461,531-535`).
- Missing fields default silently: `id`/`name`/`joinCode`/`title`/`address` -> `''`; `role` -> `viewer`; `memberCount` -> 1; `changeSeq` -> 0; event times -> epoch 0 (`gm:51-62,263-278`). Unknown role strings -> `viewer` (`gm:21-31`).
- Missing `token` in create/join/restore responses -> `''` (`:152,185,214`). Downstream, an empty token is treated as "no token" (see spec G-R12).
- `changeSeq` is read as `changeSeq`/`change_seq` from the body (num), or a bare number body, else 0 (`:106-124`). It is returned by the client but **stored nowhere except `SharedGroup.changeSeq`**.

## 5. Endpoints

`T` = bearer token required by the client. "Body" lists fields the client sends; "Returns" lists what it reads.

| # | Method + path | T | Body (request) | Returns (response fields read) | Source |
|---|---|---|---|---|---|
| 1 | `GET <healthUrl>` | no | none | only status: 200 -> true; any other status or any exception -> false. Test uses `{"ok": true}` | `:31-41`, `t:313-346` |
| 2 | `POST /groups` | no | `name` (required); optional `deviceName`, `provider`, `idToken` (UI sends only `name`) | `group` (or flat), `token`, `changeSeq` | `:126-156` |
| 3 | `POST /groups/join` | no | `code` (required; UI sends trimmed, uppercased, 4-12 alnum), `asViewer` (bool, always sent); optional `deviceName`, `provider`, `idToken` (UI sends none) | `group`, `token`, `changeSeq` | `:158-189`; `groups_hub_page.dart:154-167` |
| 4 | `POST /groups/restore` | no (device id only) | `{}` | list, or `{groups}` / `{items}`; each item `{group, token}` (or flat group + `token`) | `:191-217` |
| 5 | `POST /sync` | no (tokens in body) | `tokens`: `{groupId: token}`; `cursor` (omitted when null) | `cursor`, `hasMore`, `groups[]`, `places[]`, `events[]`, `daySheets[]`, `deletedGroupIds[]`, `deletedPlaceIds[]`, `deletedEventIds[]`, `revokedGroupIds[]` | `:219-232`, `gm:390-456` |
| 6 | `PATCH /groups/:id` | yes | `name` and/or `rotateCode: true` | `group`, `changeSeq` | `:234-263` |
| 7 | `DELETE /groups/:id` | yes | none | `changeSeq` (body or bare num) | `:265-277` |
| 8 | `DELETE /groups/:id/members/me` (leave) | yes | none | `changeSeq` | `:279-291`, test `t:238-263` |
| 9 | `PATCH /groups/:id/members/me` | yes | optional `deviceName`, `provider`, `idToken` | `member` (or flat) -> `GroupMember`. **No caller outside the client** | `:293-319` |
| 10 | `GET /groups/:id/members` | yes | none | list, or `{members}` / `{items}`; each `id, displayName, role, isMe, provider?` | `:321-343` |
| 11 | `DELETE /groups/:id/members/:memberId` (revoke) | yes | none | `changeSeq` | `:345-356` |
| 12 | `POST /groups/:id/places` | yes | `name`, `address`; optional client `id` | `place`, `changeSeq` | `:358-387` |
| 13 | `PATCH /groups/:id/places/:placeId` | yes | `name?`, `address?` | `place`, `changeSeq` | `:389-419` |
| 14 | `DELETE /groups/:id/places/:placeId` | yes | none | `changeSeq` | `:421-428` |
| 15 | `POST /groups/:id/events` | yes | `title`, `address`, `startsAt`, `endsAt` (ISO-8601 from `DateTime.toIso8601String()`: **no offset for local DateTimes, `Z` for UTC**), optional client `id` | `event`, `changeSeq` | `:430-466` |
| 16 | `PATCH /groups/:id/events/:eventId` | yes | any of `title`, `address`, `startsAt`, `endsAt` | `event`, `changeSeq` | `:468-502` |
| 17 | `DELETE /groups/:id/events/:eventId` | yes | none | `changeSeq` | `:504-511` |
| 18 | `PUT /groups/:id/daysheet/:date` | yes | `eventIds: [string]`; `:date` = `YYYY-MM-DD` | `daySheet`/`daysheet` (or flat), `changeSeq` | `:513-540`, test `t:265-311` |

Path segments (`groupId`, `placeId`, `eventId`, `memberId`, `date`) are interpolated **unencoded** (`:247,272,286,324,352,371,403,424,432,486,507,522`).

## 6. Models on the wire (fields the client reads)

| Object | Fields | Source |
|---|---|---|
| Group | `id`, `name`, `joinCode`, `role` (`owner`/`editor`/`viewer`), `memberCount`, `changeSeq` | `gm:51-62` |
| Member | `id`, `displayName`, `role`, `isMe`, `provider?` | `gm:129-141` |
| Place | `id`, `groupId`, `name`, `address` (no coordinates) | `gm:201-208` |
| Event | `id`, `groupId`, `title`, `address`, `startsAt`, `endsAt` (no all-day flag, no timezone field, no created-by) | `gm:263-278` |
| DaySheet | `groupId`, `date` (`YYYY-MM-DD`), `eventIds[]` | `gm:341-350` |
| Sync | `cursor` (opaque string), `hasMore`, lists above; **no member lists, no deleted day sheets** | `gm:415-456` |

## 7. Sync semantics (client-side)

- Single global `cursor` for all groups (`gc:19,572-578`); request sends every known token each time (`gc:574`).
- Loop while `hasMore` (no page cap) (`gc:570-578`). `_cursor = response.cursor` even when null (`gc:577`).
- Apply order: `deletedGroupIds`, `revokedGroupIds` (remove group + token + all its data), upsert `groups`; delete places by id across all groups, upsert places; same for events; upsert day sheets (`gc:186-232`).
- 410 / `code == gone`: cursor reset to null, loop again, **no cap** (`gc:580-582`).
- 401 / `code == unauthorized`: first time only, `POST /groups/restore`, overwrite tokens + upsert groups from the answer, loop again; second 401 -> error (`gc:583-591`). Restore never removes tokens or groups missing from its answer.
- Other `NmdApiException` rethrown to the outer catch -> `_error = e.toString()`, swallowed (`gc:592-599`).
- Tested: 410 reset only (`t:167-236`). Not tested: 401/restore, `hasMore` paging, tombstones, every non-sync mutation except `leaveGroup`, `putDaySheet`, create, join.

## 8. Not in the code (planned in `docs/technical-architecture.md` section 2/5, unimplemented)

Keychain storage of `X-Device-Id` and tokens; outbox with attempts and permanent-error handling; skipping pending ids on sync; identity (`provider`/`idToken`) on create/join; `nmd-store.json` local store.

## 9. UNKNOWN (code does not settle; needs the backend owner)

Max lengths for names/addresses/code; whether `X-Device-Id` is required on `/health`; rate limits and `429` shape; exact `code` strings for an invalid or rotated join code (probably `404`/`409`/`410`); whether `asViewer` is honored for an expired code; whether `/sync` returns `410` for expired cursors only or also for unknown tokens; whether the server treats offset-less ISO times as UTC or rejects them; token expiry/rotation lifetime; whether `restore` returns groups the device has been revoked from.

## 10. New data layer (M3 step 3): what changed against sections 1-7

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
| Event times | parsed to UTC (offset-less strings are read as UTC; the server's handling of offset-less times is still UNKNOWN), sent as UTC `...Z`; a missing or unparsable time is `invalidResponse` (single item) or a dropped row (sync), never 1970 |
| Paths | every path segment is percent-encoded |
| Errors | `Result<T, AppFailure>`; kinds `offline`, `timeout`, `unauthorized`, `forbidden`, `notFound`, `conflict`, `gone`, `badRequest`, `server` (5xx, 429 and any other status), `invalidResponse`, `storage`, `unknown` (TLS, cancel). Raw server text is in `debugMessage` for logs only |
| Cold start | `restoreIfEmpty()` calls `/groups/restore` once per run when no token is stored |

Still UNKNOWN (section 9): server limits, `429` body shape, join-code error codes, role enforcement, offset-less time handling, token lifetime.
