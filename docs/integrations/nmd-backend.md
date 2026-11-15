# NMD backend contract (fenna.tech), as implemented in `NmdApiClient`

**Server contract (authoritative, supplied by Marcus 2026-11-15): `docs/integrations/fenna-api-structure.md` (`as:N` below).** Sections 1-7 describe what the old client sent and tolerated; where they disagree with the server, section 11 lists the disagreement and the server wins. Section 12 holds the server facts (limits, roles, times, idempotency) that replaced the old UNKNOWNs.

Source of truth for the old client: `lib/features/groups/data/nmd_api_client.dart` (`:N` below), `lib/features/groups/models/group_models.dart` (`gm:N`), `lib/features/groups/controllers/groups_controller.dart` (`gc:N`), `test/features/groups/nmd_api_client_test.dart` (`t:N`). Extracted 2026-11-15 for M3 (`docs/design/groups/spec.md`). This documents what the **client sends and tolerates**. Line numbers are post `dart format` (the inventory/app-map numbers were stale).

Status: M3 step 3 added the new data layer (section 10), which supersedes `NmdApiClient`; the old client stays only until the Groups controller is rewired. Status of the old client: it is **never constructed in `lib/`** (`GroupsController()` at `lib/app/app_shell.dart:43`); only tests build it (`t:18`). `AppEnv.nmdApiBaseUrl` (`lib/core/config/app_env.dart:50`) is defined but read nowhere.

## 1. Base

| Item | Value | Source |
|---|---|---|
| Base URL | `https://fenna.tech/api/nmd` (constructor default; `AppEnv.nmdApiBaseUrl` default is an independent copy, unused). Server mounts `/api/nmd` and aliases `/nmd` | `:15`, `app_env.dart:50-53`, `as:38` |
| Health URL | `https://fenna.tech/api/health` (separate from base; not env-configurable). Server: `GET /api/health` -> `{"ok": true}` after a DB check | `:16`, `as:24-32` |
| Transport | `dart:io` `HttpClient`; **no connect/request timeout, no retry** | `:10,22,51-72` |
| Body encoding | JSON UTF-8, `Content-Length` set; GET/DELETE send no body (null body) | `:66-70` |
| Response parsing | empty body -> `null`; JSON -> decoded; non-JSON success body -> raw string | `:95-103` |

## 2. Headers

| Header | When | Source |
|---|---|---|
| `Content-Type: application/json` | every request, including GET | `:53` |
| `X-Device-Id: <deviceId>` | every request; 8-128 chars (constructor `assert`, debug only); never in a JSON body (test `t:38`). Server requires it on every `/api/nmd/*` call | `:9,18-21,54`, `as:66` |
| `Authorization: Bearer <token>` | when the call passes a non-empty per-group token (all `/groups/:id...` calls); **not** on `/groups`, `/groups/join`, `/groups/restore`, `/sync` | `:56-58` |
| `Idempotency-Key: <key>` | non-GET only, and only if the caller passes a non-empty key. **No caller in `lib/` passes one** (controller methods accept it, UI never supplies it) | `:60-64` |

## 3. Errors (all calls except `checkHealth`)

- HTTP status >= 400 -> `NmdApiException(statusCode, code, message)` (`:75-93`, `gm:516-562`).
- Error body shape the client understands: `{"error": "<msg>", "code": "<code>"}`; `message` is accepted as an alias for `error`; if `code` is absent it is derived from the status (`gm:527-538`). The server uses exactly `{error, code}` (`as:89-96`).
- Non-JSON or empty error body -> message = HTTP reason phrase, else `HTTP <status>`; code derived (`:86-92`).
- Status -> default code: 400 `bad_request`, 401 `unauthorized`, 403 `forbidden`, 404 `not_found`, 409 `conflict`, 410 `gone`, anything else (incl. 5xx and 402/422/429) `server` (`gm:540-557`). Server codes: `bad_request`, `unauthorized`, `forbidden`, `not_found`, `conflict`, `gone`, `server` (`as:96`). Same set.
- The code only branches on `410`/`gone` and `401`/`unauthorized` (`gc:580,583`).
- Not wrapped as `NmdApiException` (leak through): `SocketException`, `HandshakeException`, `TlsException`, `FormatException` (e.g. `DateTime.parse` on a bad event time, `gm:271-277`), `TypeError` (e.g. `list as List<dynamic>` when `groups`/`members` is not a list, `:202-204,331-334`).
- 401 restore-once and 410 cursor reset are implemented only inside `GroupsController.syncAll` (`gc:558-603`), never in the client.

## 4. Response tolerance (parsing)

- Every parser accepts **camelCase and snake_case** keys (`joinCode`/`join_code`, `memberCount`/`member_count`, `changeSeq`/`change_seq`, `displayName`/`display_name`/`name`, `isMe`/`is_me`, `groupId`/`group_id`, `startsAt`/`starts_at`, `endsAt`/`ends_at`, `eventIds`/`event_ids`, `daySheets`/`day_sheets`, `deleted*Ids`/`deleted_*_ids`, `revokedGroupIds`/`revoked_group_ids`, `hasMore`/`has_more`) (`gm:51-62,129-140,201-208,263-278,341-350,415-456`). The server is camelCase only, and some of the names above do not exist on it (section 11).
- Wrapper objects are optional: `{group: {...}}` or the group fields at top level (`:148-150` and equivalents); `{member}`, `{place}`, `{event}`, `{daySheet}` or `{daysheet}` likewise (`:315-317,380-382,412-414,459-461,531-535`). The server always wraps (`{group}`, `{member}`, `{place}`, `{event}`, `{daySheet}`).
- Missing fields default silently: `id`/`name`/`joinCode`/`title`/`address` -> `''`; `role` -> `viewer`; `memberCount` -> 1; `changeSeq` -> 0; event times -> epoch 0 (`gm:51-62,263-278`). Unknown role strings -> `viewer` (`gm:21-31`).
- Missing `token` in create/join/restore responses -> `''` (`:152,185,214`). Downstream, an empty token is treated as "no token" (see spec G-R12).
- `changeSeq` is read as `changeSeq`/`change_seq` from the body (num), or a bare number body, else 0 (`:106-124`). It is returned by the client but **stored nowhere except `SharedGroup.changeSeq`**. The server sends it as a string (`"101"`).

## 5. Endpoints

`T` = bearer token required by the client. "Body" lists fields the client sends; "Returns" lists what it reads. Server response shapes are in `docs/integrations/fenna-api-structure.md`.

| # | Method + path | T | Body (request) | Returns (response fields read) | Source |
|---|---|---|---|---|---|
| 1 | `GET <healthUrl>` | no | none | only status: 200 -> true; any other status or any exception -> false. Test uses `{"ok": true}` | `:31-41`, `t:313-346` |
| 2 | `POST /groups` | no | `name` (required); optional `deviceName`, `provider`, `idToken` (UI sends only `name`) | `group` (or flat), `token`, `changeSeq` | `:126-156` |
| 3 | `POST /groups/join` | no | `code` (required; UI sends trimmed, uppercased, 4-12 alnum), `asViewer` (bool, always sent); optional `deviceName`, `provider`, `idToken` (UI sends none) | `group`, `token`, `changeSeq` | `:158-189`; `groups_hub_page.dart:154-167` |
| 4 | `POST /groups/restore` | no (device id only) | `{}` | list, or `{groups}` / `{items}`; each item `{group, token}` (or flat group + `token`). **Server returns `{memberships: [...]}`** | `:191-217` |
| 5 | `POST /sync` | no (tokens in body) | `tokens`: `{groupId: token}`; `cursor` (omitted when null) | `cursor`, `hasMore`, `groups[]`, `places[]`, `events[]`, `daySheets[]`, `deletedGroupIds[]`, `deletedPlaceIds[]`, `deletedEventIds[]`, `revokedGroupIds[]`. **Server nests `deleted:{groups,places,events}` and `revoked`** | `:219-232`, `gm:390-456` |
| 6 | `PATCH /groups/:id` | yes | `name` and/or `rotateCode: true` | `group`, `changeSeq` | `:234-263` |
| 7 | `DELETE /groups/:id` | yes | none | `changeSeq` (body or bare num) | `:265-277` |
| 8 | `DELETE /groups/:id/members/me` (leave) | yes | none | `changeSeq` | `:279-291`, test `t:238-263` |
| 9 | `PATCH /groups/:id/members/me` | yes | optional `deviceName`, `provider`, `idToken` | `member` (or flat) -> `GroupMember`. **No caller outside the client** | `:293-319` |
| 10 | `GET /groups/:id/members` | yes | none | list, or `{members}` / `{items}`; each `id, displayName, role, isMe, provider?`. **Server: `memberId, name, account, joinedAt, isYou`** | `:321-343` |
| 11 | `DELETE /groups/:id/members/:memberId` (revoke) | yes | none | `changeSeq` | `:345-356` |
| 12 | `POST /groups/:id/places` | yes | `name`, `address`; optional client `id` | `place`, `changeSeq` | `:358-387` |
| 13 | `PATCH /groups/:id/places/:placeId` | yes | `name?`, `address?` | `place`, `changeSeq` | `:389-419` |
| 14 | `DELETE /groups/:id/places/:placeId` | yes | none | `changeSeq` | `:421-428` |
| 15 | `POST /groups/:id/events` | yes | `title`, `address`, `startsAt`, `endsAt` (ISO-8601 from `DateTime.toIso8601String()`: **no offset for local DateTimes, `Z` for UTC**), optional client `id` | `event`, `changeSeq` | `:430-466` |
| 16 | `PATCH /groups/:id/events/:eventId` | yes | any of `title`, `address`, `startsAt`, `endsAt` | `event`, `changeSeq` | `:468-502` |
| 17 | `DELETE /groups/:id/events/:eventId` | yes | none | `changeSeq` | `:504-511` |
| 18 | `PUT /groups/:id/daysheet/:date` | yes | `eventIds: [string]`; `:date` = `YYYY-MM-DD` | `daySheet`/`daysheet` (or flat), `changeSeq` | `:513-540`, test `t:265-311` |

Path segments (`groupId`, `placeId`, `eventId`, `memberId`, `date`) are interpolated **unencoded** in the old client (`:247,272,286,324,352,371,403,424,432,486,507,522`); the new client encodes them.

## 6. Models on the wire (fields the old client reads)

| Object | Fields | Source |
|---|---|---|
| Group | `id`, `name`, `joinCode`, `role` (`owner`/`editor`/`viewer`), `memberCount`, `changeSeq`. Server group: `id`, `name`, `role`, `joinCode` (owner only), `updatedAt`; no `memberCount`, no group-level `changeSeq` | `gm:51-62`, `as:130-135` |
| Member | `id`, `displayName`, `role`, `isMe`, `provider?`. Server: `memberId`, `name`, `role`, `account {provider, email}`/null, `joinedAt`, `isYou` | `gm:129-141`, `as:376-396` |
| Place | `id`, `groupId`, `name`, `address` (no coordinates). Server adds `lat`, `lng` (nullable), `updatedAt` | `gm:201-208`, `as:137-146` |
| Event | `id`, `groupId`, `title`, `address`, `startsAt`, `endsAt` (no all-day flag, no timezone field, no created-by). Server adds `lat`, `lng`, `updatedAt` | `gm:263-278`, `as:148-159` |
| DaySheet | `groupId`, `date` (`YYYY-MM-DD`), `eventIds[]`. Server adds `updatedAt` | `gm:341-350`, `as:161-168` |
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

Keychain storage of `X-Device-Id` and tokens (done in M3 step 3, section 10); outbox with attempts and permanent-error handling; skipping pending ids on sync; identity (`provider`/`idToken`) on create/join; `nmd-store.json` local store.

## 9. Former UNKNOWNs: answered by `docs/integrations/fenna-api-structure.md` (see section 12)

Answered: max lengths (12.2); `X-Device-Id` required on every `/api/nmd/*` call, not on `/api/health` (`as:66-67`, `as:24`); `asViewer` is chosen by the joiner (12.1); offset-less times (12.3); `restore` returns only active (non-deleted) memberships (`as:261`).

Still not stated by the server doc (ask the backend owner): `429` and rate limits (not listed in `as:96`); which endpoint(s) return `410 gone`; exact status for an invalid, rotated or blocked join code (the doc only says join is "blocked" for a revoked device or account, `as:222`); whether an invalid or expired token on `/sync` is a `401` or is reported in `revoked` (`as:174`); token lifetime; whether `restore` invalidates the old tokens; whether the idempotency store also replays `401`/`403` answers; what happens to a day sheet when one of its events is deleted.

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
| Event times | parsed to UTC (offset-less strings are read as UTC, safe because the server always returns `Z`), sent as UTC `...Z`; a missing or unparsable time is `invalidResponse` (single item) or a dropped row (sync), never 1970 |
| Paths | every path segment is percent-encoded |
| Errors | `Result<T, AppFailure>`; kinds `offline`, `timeout`, `unauthorized`, `forbidden`, `notFound`, `conflict`, `gone`, `badRequest`, `server` (5xx, 429 and any other status), `invalidResponse`, `storage`, `unknown` (TLS, cancel). Raw server text is in `debugMessage` for logs only |
| Cold start | `restoreIfEmpty()` calls `/groups/restore` once per run when no token is stored |

Still open (section 9): `429` body shape, join-code error status, token lifetime. Limits, role enforcement and offset-less time handling are answered in section 12. **Section 10 was written against the old client's assumptions; the new client does not match the server in several places: see section 11 (3 BLOCKERs in response parsing, 1 BLOCKER in request identity).**

## 11. Server vs client (checked 2026-11-15 against `lib/data/groups/**`, `lib/data/http/**`)

Severity: `BLOCKER` = the call fails or the feature cannot work; `RISK` = works on the happy path, wrong or unsafe in a reachable case; `INFO` = no action needed or optional.
Path and method check: all 17 server endpoints (`as:42-60`) are implemented by `NmdGroupsRepository` with the same method and path, and the client calls no endpoint the server lacks. Base `/api/nmd` matches `as:38`. No path or method mismatch.

| # | Sev | Area | Server (`as:`) | Client (code) | Effect and fix |
|---|---|---|---|---|---|
| 1 | BLOCKER | Create/join identity | Either `deviceName` (1-60) or `provider`+`idToken` must be supplied (`as:76-87`, `as:202`, `as:242`) | `createGroup` sends only `{name}` (`nmd_groups_repository.dart:83`); `joinGroup` only `{code, asViewer}` (`:97`) | Expect `400 bad_request` on every create and join. Add a `deviceName` argument to both (and a source for it, see questions Q22). `api-integrator`: `groups_repository.dart`, `nmd_groups_repository.dart`, fake |
| 2 | BLOCKER | Restore response | `{memberships: [{group, token}]}` (`as:271-282`) | reads a list, or `groups` / `items` (`nmd_groups_repository.dart:154-158`) | A `memberships` map falls to the empty default: restore "succeeds" with no groups and stores no tokens, so 401 recovery and `restoreIfEmpty` do nothing. Read `memberships` first (keep the old keys as fallback). `api-integrator`: `nmd_groups_repository.dart:157`, tests/fakes |
| 3 | BLOCKER | Sync tombstones | `deleted: {groups, places, events}` and `revoked: [groupId]` (`as:169-175`) | `SyncResponse` reads `deletedGroupIds`, `deletedPlaceIds`, `deletedEventIds`, `revokedGroupIds` (`group_models.dart:237-248`) | Deletions and revocations are silently ignored; removed places/events/groups stay on screen and tokens of revoked groups are never deleted (`_forgetRemovedGroups` never fires). Read the nested `deleted` object and `revoked`. `api-integrator`: `group_models.dart` (+ regenerate `*.g.dart`), `SyncOutcome` consumers |
| 4 | BLOCKER | Members list | each member `{memberId, role, name, account: {provider, email}\|null, joinedAt, isYou}` (`as:376-396`) | reads `id`, `displayName`/`name`, `isMe`, `provider` (`group_models.dart:143-153`) | `id` is `''` so revoke (`DELETE /members/:memberId`) hits `/members/` and cannot work; `isMe` is always false (no "You" marker, owner may try to remove self -> `409`); `provider` always null. Map `memberId`->`id`, `isYou`->`isMe`, `account.provider`; add `email` (owner-only data) and `joinedAt` if the UI wants them. `api-integrator`: `group_models.dart` |
| 5 | RISK | Invite code visibility | `joinCode` only when `role` is `owner` (`as:178`); the join answer for an editor has none (`as:248-252`) | `joinCode` defaults to `''`; invite sheet builds `navigatemyday://join/${group.joinCode}` for any role (`group_invite_members_sheet.dart:105,118,417`) | A non-owner's Invite tab shows an empty code and a dead link. Conflicts with the accepted decision "Invite tab for all roles" (spec Decisions log). `PRODUCT DECISION` Q10/Q23; `feature-builder` hides code/share for non-owners once decided |
| 6 | RISK | Member count | group object has no `memberCount` (`as:130-135`); the only count source is `GET /members`, owner-only (`as:364-365`) | `memberCount` defaults to `1` (`group_models.dart:132`) | Every group shows "1 member". Drop the field from the UI or show a count only to owners from the members list. `PRODUCT DECISION` Q24 |
| 7 | RISK | Members list for non-owners | `403 forbidden` for editors and viewers (`as:365`) | `listMembers` has no role check; the spec opens the Members sheet for all roles (G-R31) | Non-owners see an error. Show members only to owners, or show a role-appropriate empty state. `feature-builder` / spec |
| 8 | RISK | 401 retry and idempotency key | Same `deviceId`+key replays the stored response for any non-5xx (`as:70`) | After a 401 the recovery retries with the **same** key (`nmd_dio.dart:237-239,311-312`) | If the server stores the `401` (depends on whether auth runs before the idempotency check), the retried request replays the `401` and recovery looks broken. A 401 request was not executed, so a fresh key is safe: generate a new key for the post-restore retry. Verify with the backend owner. `api-integrator`: `nmd_dio.dart` |
| 9 | RISK | Sync auth failure shape | invalid tokens: not documented as `401`; a group the token no longer covers is in `revoked` (`as:174`) | restore-once is triggered only by `401`/`code: unauthorized` (`nmd_groups_repository.dart:253`) | An expired (not revoked) token may be reported as `revoked` and the group (and its local data) is dropped without a restore attempt. Confirm with the backend owner; if so, run `restore` before dropping a `revoked` group, or treat `revoked` only after one restore. Backend question |
| 10 | RISK | Event time validation | `endsAt` must not be before `startsAt` (`as:559`); times need an offset (`as:581`) | no start<=end check in the repository; UI check unknown | Invalid span -> `400 bad_request` shown as a generic failure. Validate in the form. `feature-builder` |
| 11 | RISK | Client `id` on create | `id` optional, must be a UUID (`as:479`, `as:578`) | passes any non-null `id` string (`nmd_groups_repository.dart:442,498`) | A non-UUID id -> `400`. Callers must pass `uuidV4()` (`lib/data/http/uuid_v4.dart`) or null. `api-integrator`: document/assert |
| 12 | RISK | Geocoding latency, POST not retried | places/events are geocoded server-side; `lat`/`lng` are `null` when unavailable (`as:462`) | 20 s receive timeout; POST/PATCH never retried (`nmd_dio.dart:52-61`) | A slow geocode can time out a create that actually succeeded; the user retries and gets a duplicate unless an `id` was sent. Send a client `id` on every create and consider retrying keyed POST/PATCH (the server replays by key). `api-integrator` |
| 13 | RISK | Join blocked / join errors | join is blocked for a previously revoked device or account (`as:222`); `409` documented for owner-leave and self-remove (`as:344,441`) | any 403/404/409 maps to a generic failure kind; 410 `gone` on join is treated as `GoneFailure` | Needs distinct copy for "invalid code", "you were removed from this group", and "owner cannot leave". Status for invalid code is not documented. `PRODUCT DECISION` copy; backend question for status |
| 14 | INFO | `changeSeq` | string (`"101"`, `as:215`) | read only when `num` (`nmd_groups_repository.dart:652-653`) | A string is ignored, field stays `0`. It is not used by the new client; sync uses `cursor`. No fix needed (optionally parse numeric strings) |
| 15 | INFO | Casing | server is camelCase only | client accepts camelCase and snake_case | Harmless; snake_case fallbacks can be removed later |
| 16 | INFO | Place/event extra fields | `lat`, `lng`, `updatedAt` on places/events; `updatedAt` on groups, day sheets (`as:137-168`) | not parsed | Coordinates could feed the M4/M8 maps handoff (the "Go" pill, Q16) without a second geocode. Optional |
| 17 | INFO | Write responses | `{ok, changeSeq}` for DELETEs (`as:335-357`) | bodies ignored (`parse: false`) | OK |
| 18 | INFO | Error shape and codes | `{error, code}`; codes `bad_request`, `unauthorized`, `forbidden`, `not_found`, `conflict`, `gone`, `server` (`as:89-96`) | `error_body.dart:54-62` same set; `429` and other statuses -> `server` | Matches. `429` is not documented by the server; the client's 429 retry with `Retry-After` is harmless |
| 19 | INFO | Headers | `X-Device-Id` 8-128 (`as:66`); `Idempotency-Key` optional on non-GET; bearer on `/groups/:id*` (`as:73-74`) | UUID v4 device id; key on all non-GET except `/sync` and `/groups/restore`; bearer via `kGroupIdExtra` | Matches. GETs also send `Content-Type` (harmless). Health call also sends `X-Device-Id` (not required there) |
| 20 | INFO | Sync request/paging | `tokens` max 100 groups; 500 rows per table per page; cursor opaque base64url (`as:121-122`, `as:102`) | one global cursor, 50-page cap, resets cursor on 410 | Matches. Which request returns `410` is not documented |
| 21 | INFO | Day sheet | `PUT /groups/:id/daysheet/:date`, `eventIds` max 200, deduped, all ids must belong to the group and be live (`as:662-680`); day sheets come in `daySheets[]`, no day-sheet tombstones in `deleted` (`as:169-173`) | `putDaySheet` and sync parsing implemented; no UI (Day sheet removed from Groups, spec G-R23/G-R28) | Matches. `date` carries no timezone: which calendar day it means is a product decision if the feature returns. Server has no delete-day-sheet endpoint; clearing = `PUT` with `[]` |
| 22 | INFO | Roles | owner / editor / viewer; writes need `editor`+, group PATCH/DELETE and members list/revoke need `owner` (`as:42-60`); no endpoint changes a member's role | `GroupRole.canEdit` exists | Role is fixed at join. Viewer write attempts return `403`. Matches |
| 23 | INFO | Health | `GET /api/health` -> `{ok: true}` after `SELECT 1` (`as:24-32`) | `checkHealth` true only on status 200 | Matches |

## 12. Server facts (from `docs/integrations/fenna-api-structure.md`)

### 12.1 Roles and the join code (Q10)
- The role is **chosen by the joiner**, not bound to the code: `asViewer` defaults to `false` and joins as `editor`; `true` joins as `viewer` (`as:241`). Anyone holding the code can join as editor, and the owner cannot issue a viewer-only code. There is no endpoint to change a role later.
- Only the **owner** receives `joinCode` (sync, create, restore, `PATCH` group; `as:178`). A viewer or editor never gets it from the server. `rotateCode: true` (owner only, `as:289-305`) replaces it.
- The members list is owner only (`as:365`); editors and viewers get `403`.

### 12.2 Limits (Q18)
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

### 12.3 Event times
- Request: `startsAt`/`endsAt` are "ISO 8601 datetime **with offset**" (`as:574-575,581`), e.g. `2026-11-16T13:30:00Z`. A string without an offset does not meet the documented format; the doc does not say the status, expect `400 bad_request`. The old client sent offset-less strings for local `DateTime`s (section 5 row 15) and would have failed; the new client always sends UTC with `Z` (`group_models.dart:88`, `nmd_groups_repository.dart:496-497,520-521`).
- Response: always UTC with milliseconds and `Z` (`2026-11-16T13:30:00.000Z`, `as:593-594`). The client reads an offset-less string as UTC (`group_models.dart:69-85`), which is safe because the server never returns one.
- The server stores one instant per time: no all-day flag, no timezone field, no end-exclusive date semantics. All-day and multi-day behavior is `PRODUCT DECISION` (Q21); day sheets use a bare `YYYY-MM-DD` (`as:662`) with no timezone, so whose local day it means is also undecided.
- `endsAt` must not be before `startsAt` (`as:559`); equal is allowed.

### 12.4 Idempotency and sync semantics
- `Idempotency-Key` is optional on non-GET; the same `deviceId`+key replays the stored response for any non-5xx answer (`as:70`). 5xx answers are not stored, so a retry after 5xx re-executes.
- `/sync` is a POST with tokens in the body; groups removed or revoked arrive in `deleted.groups` / `revoked` (`as:169-175`); `joinCode` only for owner rows.
- `restore` reissues a fresh token per active membership of `X-Device-Id`; it needs no bearer (`as:260-261`). A new device id (reinstall without secure-storage recovery) has no memberships to restore.
