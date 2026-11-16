# Groups: behavior spec (extracted from live code, M3)

Extracted 2026-11-15 on `feature/groups-data-layer`. Describes **today's** behavior of Shared Groups (hub, detail, invite/members sheet, `GroupsController`, `NmdApiClient`). Rules marked `KNOWN BUG` or `PRODUCT DECISION` are not safe to build until resolved. The backend contract is in `docs/integrations/nmd-backend.md`.

Source abbreviations (all under `lib/features/groups/` unless noted; line numbers are current, post `dart format`; older line numbers elsewhere were stale):
`gc` = `controllers/groups_controller.dart`, `gm` = `models/group_models.dart`, `api` = `data/nmd_api_client.dart`, `hub` = `groups_hub_page.dart`, `det` = `group_detail_page.dart`, `inv` = `widgets/group_invite_members_sheet.dart`, `shell` = `lib/app/app_shell.dart`, `set` = `lib/features/settings/settings_page.dart`.

Decided conventions this migration follows (PM, 2026-11-15): dio with interceptors in `lib/data/http/`; repositories in `lib/data/groups/` returning a hand-written sealed `Result<T, AppFailure>`; `flutter_secure_storage` for device id and per-group tokens, group data in memory; Riverpod 2 + codegen and freezed + json_serializable for models; `intl` for dates; sample data only in `lib/data/fakes/` + `test/fixtures/`.

## 1. Summary and public surface

Groups lives under Settings -> "Shared groups" (`set:204-219`) -> `GroupsHubPage` -> `GroupDetailPage` (tabs Events / Places / Day sheet) -> `GroupInviteMembersSheet` (Invite / Members). State is one `ChangeNotifier`, `GroupsController`, built **without an API client** in `shell:43` and passed by constructor to `SettingsPage` (-> hub) and `AssistedCareHomePage` (which only forwards it to `SettingsPage`, `assisted_care_home_page.dart:165`). Today every group, token and member is local sample or fake data; the network client exists and is tested but never constructed in `lib/`.

| Symbol | Where | Used by |
|---|---|---|
| `GroupsController` (`groups`, `selectedGroup(Id)`, `getMembers/membersForGroup`, `getPlaces/placesForGroup`, `getEvents/eventsForGroup`, `getDaySheet`, `getToken`, `tokens`, `cursor`, `isLoading`, `error`) | `gc:8-80` | hub, detail, sheet, settings subtitle (`set:116`), tests. **No UI reads** `selectedGroup`, `selectGroup`, `isLoading`, `error`, `getToken`, `tokens`, `cursor` |
| Mutations used by UI: `createGroup`, `joinGroup`, `rotateJoinCode`, `deleteGroup`, `leaveGroup`, `revokeMember`, `saveDaySheet` | `gc:234-556` | hub (`hub:67,161`), detail (`det:64`), sheet (`inv:53,129,178,224`) |
| Mutations with **no UI caller**: `renameGroup`, `createPlace/updatePlace/deletePlace`, `createEvent/updateEvent/deleteEvent`, `syncAll`, `loadMembers`, `selectGroup` | `gc:396-435,605-850,558-603,852-868,48` | tests only (`syncAll`: `nmd_api_client_test.dart:218,224`). The Events tab's group "destination" is a name tag on a local event (`docs/legacy-inventory.md`, summary) |
| Models `SharedGroup`, `GroupMember`, `GroupPlace`, `GroupEvent`, `GroupDaySheet`, `SyncResponse`, `GroupRole`, `NmdApiException` | `gm:1-562` | all of the above |
| `NmdApiClient` | `api:6-541` | `GroupsController` (optional), tests |
| `AppEnv.nmdApiBaseUrl` | `lib/core/config/app_env.dart:50` | nothing (defined, unread) |

Group data shape: group (`id, name, joinCode, role, memberCount, changeSeq`), member (`id, displayName, role, isMe, provider?`), place (`id, groupId, name, address`), event (`id, groupId, title, address, startsAt, endsAt`), day sheet (`groupId, date YYYY-MM-DD, eventIds`). Not available: member emails, event/place coordinates, all-day flag, event timezone, event author, change history, per-group notification settings (`gm:1-388`).

## 2. Behavior rules

Format note: AGENTS.md uses `| ID | Rule | Edge cases | Status |`; this table follows the work order (`| ID | Rule | Source | Status |`) and puts edge cases and the recommendation inside the Rule cell.

### 2.1 List, selection, hub screen

| ID | Rule | Source | Status |
|---|---|---|---|
| G-R1 | Groups are listed in insertion order (create/join append; sync and restore upsert in place by `id`); there is no sort. | `gc:165-172`, `hub:305-388` | DECIDED |
| G-R2 | `selectedGroupId` is the explicit selection, else the first group's id, else null; `selectedGroup` falls back to the first group when the id is missing; removing the selected group selects the first remaining one; `selectGroup` notifies only on change. No UI reads these today. | `gc:32-53,181-183` | SUPERSEDED (M3: GroupsNotifier keeps no selection; nothing read it) |
| G-R3 | A group just created or joined becomes the selected group. | `gc:283,345` | SUPERSEDED (M3: create/join return the group and the hub pushes its detail page) |
| G-R4 | Hub shows a row per group: name, subtitle `<Role label> · <memberCount> members`, chevron; tap pushes `GroupDetailPage(groupId)`. Count comes from `SharedGroup.memberCount`, not the members list. The subtitle never singularizes ("1 members"): copy/l10n question, see section 4. | `hub:305-388`, `gm:6-15` | DECIDED |
| G-R5 | Empty list shows "No shared groups yet. Create one or join below." | `hub:285-303` | DECIDED |
| G-R6 | Settings row subtitle is `"1 active group"` or `"N active groups"` (0 gives "0 active groups"); counts `groups.length`. | `set:116-119` | DECIDED |
| G-R7 | The hub has no loading, empty-because-offline, or error-banner state; it renders whatever the controller holds. **Target:** loading and error states (needed once the list comes from the network). | `hub:261-285` | DECIDED (Marcus 2026-11-15: recommendation accepted): recommend skeleton row while the first sync is in flight; inline retry banner on sync failure |

### 2.2 Create and join

| ID | Rule | Source | Status |
|---|---|---|---|
| G-R8 | Create: "+" in the app bar opens a dialog; the name is `trim()`med; an empty name leaves the dialog open (nothing submitted); no maximum length is enforced client-side. | `hub:29-63` | DECIDED (max length: UNKNOWN server limit, see Open questions) |
| G-R9 | Create sends only `name` (no `deviceName`, `provider`, `idToken`). On success: group upserted, token stored, group selected, snackbar `Created <name>` (2 s), push `GroupDetailPage`. On failure: error snackbar `Failed to create group: <raw exception text>`; nothing stored. | `hub:65-93`, `gc:234-292`, `api:126-156` | DECIDED (raw text replaced by G-R40) |
| G-R10 | Join code: input restricted to `[a-zA-Z0-9]`, max 12 chars, displayed uppercase; "Join group" is enabled only when `trim().length >= 4` and no join is in flight; the submitted code is `trim().toUpperCase()`; a `< 4` code is silently ignored. | `hub:154-157,489-497,593-597` | DECIDED |
| G-R11 | Join sends `{code, asViewer}` only (no identity). `asViewer` defaults to false and is toggled by a "Join as viewer" switch labelled "Read-only access to group day sheets". On success: field cleared, snackbar `Joined <name>`, push detail. On failure: error snackbar `Failed to join group: <raw text>`; the switch and field keep their state. The role is requested by the joiner (`asViewer`); whether the server lets a viewer-code holder join as editor, and whether a code is role-bound, is UNKNOWN. | `hub:154-196`, `api:158-189` | DECIDED (role enforcement: see Open questions) |
| G-R12 | Joining or creating a group whose `id` is already in the list replaces the group and its token (upsert) and resets its member list. No "already a member" message. | `gc:273-283,335-345` | DECIDED |
| G-R13 | After create or join with a real server, the member list is **overwritten with one stub member** `id: member_you`, `You (Owner)` / `You (Editor)` / `You (Viewer)`, `isMe: true`, even though the server did not return members. | `gc:275-282,337-344` | KNOWN BUG (scaffolding). Target: no stub; members empty until `loadMembers` (G-R31); show a loading row |
| G-R14 | If the server omits `token`, the client stores `''` and every later call for that group silently takes the **offline-fake branch** (rotate, rename, day sheet, places, events apply locally; delete/leave/revoke skip the server and succeed locally). | `api:152,185,214`; `gc:366-376,407-410,443-452,468-472,489-493,526-529` | KNOWN BUG. Target: a missing/empty token in a create, join or restore answer is `AppFailure.invalidResponse`; nothing is stored; no offline-fake branch exists in production (G-R35) |

### 2.3 Detail screen

| ID | Rule | Source | Status |
|---|---|---|---|
| G-R15 | Detail has an app bar (back "Groups", title = group name, 1 line, ellipsis, "Members" button for **every role**) and a three-segment control Events / Places / Day sheet (default Events). Switching tabs hides the current snackbar. | `det:151-281` | DECIDED |
| G-R16 | If the group id is no longer in the controller (left, deleted, revoked, tombstoned), the page shows "Group no longer exists" with a back button; it does not pop itself. | `det:104-146` | DECIDED (Marcus 2026-11-15: recommendation accepted): recommend auto-pop to the hub (or to wherever the user came from) plus a notice; when removal came from sync (`revokedGroupIds`), notice names the group (name must be captured before removal) |
| G-R17 | Events tab lists **all** events of the group in stored order (create appends; sync upserts in place; no sort, no date window, no day grouping). Card: calendar icon, title, time range, address (1 line, ellipsis). Empty: "No events scheduled" / "Group events will appear here once added." | `det:299-422`, `gc:218-226` | DECIDED (Marcus 2026-11-15: recommendation accepted): recommend sort by `startsAt` ascending, group by local day like Events (`docs/design/events/spec.md` R3/R4), include in-progress and upcoming only |
| G-R18 | Event time text is `h:mm AM/PM – h:mm AM/PM` built by hand, 12-hour only (ignores the 24-hour setting), no date (a multi-day or other-day event looks like a same-day event), and formats `dt.hour` **without `toLocal()`**. | `det:48-57` | KNOWN BUG (violates Dates hard rule). Target: `intl` `DateFormat`, local time, 24-hour setting, date shown when not today or when the range spans days |
| G-R19 | Event times parse with `DateTime.parse`: a string with `Z`/offset yields a UTC (or offset-normalised) instance and G-R18 then shows **UTC clock hours**; an offset-less string is treated as device-local; missing `startsAt`/`endsAt` become the epoch (1970-01-01) with no error; an unparsable string throws `FormatException` (not an `NmdApiException`). | `gm:263-278` | KNOWN BUG. Target: parse to UTC instant; convert for display only. Malformed single rows: PRODUCT DECISION, recommend dropping the row in a sync and returning `invalidResponse` for single-item calls, never defaulting to 1970 |
| G-R20 | Event writes serialise `startsAt`/`endsAt` with `toIso8601String()`: a local `DateTime` is sent **with no offset**, a UTC one with `Z`. No caller in `lib/` creates group events today. | `api:440-445,481-482`, `gm:280-289` | KNOWN BUG. Target: always send UTC (`...Z`). PRODUCT DECISION: whether the server treats offset-less times as UTC or local is UNKNOWN; recommend UTC `Z` regardless |
| G-R21 | Places tab lists places in stored order: map-pin icon, name, address (1 line), and a "Go" pill. Empty: "No places saved" / "Shared clinic, home, or frequent places will show up here." "Go" is a stub: snackbar `Starting directions to <name>...`. | `det:424-566` | Go: PRODUCT DECISION (Maps handoff, M4/M8; recommend keep stub out of production or hide the pill until decided). Rest DECIDED |
| G-R22 | Places and events have no create/edit/delete UI in Groups. The controller and client methods exist. | `gc:605-850`, `api:358-511` | DECIDED: keep the repository methods and test them; no new UI in M3 |

### 2.4 Day sheet

| ID | Rule | Source | Status |
|---|---|---|---|
| G-R23 | The Day sheet tab is for **today only**: key = device-local `yyyy-MM-dd` from `DateTime.now()`, recomputed on every build; header `Today · <yyyy-MM-dd>` (raw ISO date, not localized) and the explanatory sentence "Choose which events to broadcast on the active shared day sheet for viewers and caregivers." There is no date picker. | `det:148,568-621`, `gc:75-80` | REMOVED (Marcus 2026-11-15: Day sheet removed from Groups) |
| G-R24 | The selected-id set is initialised once per page instance, at first build: the existing sheet for today if any, **else every event of the group** (any date). It is never refreshed by sync or by a newly arrived sheet. | `det:36-46,149` | REMOVED (Marcus 2026-11-15: Day sheet removed from Groups) |
| G-R25 | If the clock passes local midnight while the page is open, the date key changes (G-R23) but the selection set does not, so the old selection is saved under the new date. | `det:148-149` | REMOVED (Marcus 2026-11-15: Day sheet removed from Groups) |
| G-R26 | Rows toggle a check mark on tap (44 pt target); all events of the group are listed regardless of date; empty: "No events to add to today's sheet." | `det:623-735` | REMOVED (Marcus 2026-11-15: Day sheet removed from Groups) |
| G-R27 | Save: PUT the selected ids (`Set` -> `toList`, insertion order); an empty selection is allowed and saved as an empty sheet; success replaces the sheet in memory and shows snackbar "Day sheet saved"; failure shows `Failed to save day sheet: <raw text>`; the button shows a spinner and is disabled while saving. Selected ids that refer to deleted events are sent as-is. | `det:59-87,740-774`, `gc:514-556` | REMOVED (Marcus 2026-11-15: Day sheet removed from Groups) |
| G-R28 | **Viewers get a read-only Day sheet**: no toggles, no "Save day sheet" button (replace with a read-only list of the saved sheet). Driven by `GroupRole.canEdit` (owner, editor). Today `canEdit` is unused and viewers can save. | `gm:17`, `det:740-774` | REMOVED (Marcus 2026-11-15: Day sheet removed from Groups) |

### 2.5 Invite and Members sheet

| ID | Rule | Source | Status |
|---|---|---|---|
| G-R29 | Invite segment (default): real QR code of the invite URL `https://fenna.tech/join/<CODE>`, the same URL as link text, the join code in monospace, "Copy link" (copies the invite URL, snackbar "Invite link copied to clipboard"), "Share" (opens the system share sheet with the invite URL, M11). Shown to every role. Legacy `navigatemyday://join/<CODE>` links are still accepted when opened (see G-R37 for the join path) but are not shown or copied. | `inv:78-102,367-450`, grep of native configs | DECIDED (Marcus 2026-11-15: recommendation accepted): link format and handling (planned in the removed Gemini architecture doc, see `docs/legacy-inventory.md` Planned, not built); M11: invite URL `https://fenna.tech/join/<CODE>`, real QR, Share opens the system share sheet |
| G-R30 | "Rotate join code" is shown only to the owner (`role.isOwner`); PATCH `{rotateCode: true}`; replaces the group (new `joinCode`); snackbar "Join code rotated"; failure `Failed to rotate code: <raw text>`; button disabled while any sheet action runs. Whether the server also rejects non-owners is UNKNOWN (client-side gating only). | `inv:50-76,523-555`, `api:234-263` | DECIDED |
| G-R31 | Members segment lists `membersForGroup` (local list): initial letter (first char uppercased, `?` if empty), display name, `provider` text if present (raw string), role badge (Owner/Editor/Viewer), and for owners a "Revoke" button on every row except `isMe`. Header text is `<members.length> members` (local list length, not `memberCount`). `loadMembers` (GET members, replace the list) **has no caller**, so after a real sync the list is empty ("0 members"). | `inv:560-606,650-743`, `gc:852-868` | DECIDED for rendering. Trigger: PRODUCT DECISION, recommend call `loadMembers` when the sheet opens (and show a loading row; on failure show retry). Count source: recommend `members.length` once loaded, else `group.memberCount` |
| G-R32 | `loadMembers` with no client or no token returns the local list unchanged (no error); on failure stores the error and rethrows; it does not set `isLoading`. | `gc:852-868` | DECIDED (fake path moves to fakes; no-token becomes a failure, G-R35) |
| G-R33 | Revoke (owner, other member): confirm dialog `Are you sure you want to remove <name> from <group>?`; DELETE the member; remove it from the local list and set `memberCount = max(1, memberCount - 1)`; snackbar `<name> removed`; failure `Failed to revoke member: <raw text>`. The count is updated locally, not from the server. | `inv:104-153`, `gc:483-512` | DECIDED |
| G-R34 | Bottom button on Members: owner -> "Delete group" (confirm: "...This will remove all group events and places for everyone."); non-owner -> "Leave group" (confirm). Success removes the group, its token and its members/places/events/day sheets from memory, then pops the sheet (the detail page behind then shows G-R16). Failure snackbar, sheet stays. An owner cannot leave without deleting; a sole owner and a multi-member owner behave the same. | `inv:155-247,607-646`, `gc:437-481` | DECIDED (owner transfer / owner leave: Open questions) |

### 2.6 Offline fakes, errors, loading state

| ID | Rule | Source | Status |
|---|---|---|---|
| G-R35 | When `apiClient == null` (the only way the app runs today) every mutation is applied locally with fabricated data: ids from `DateTime.now().millisecondsSinceEpoch`, tokens `token_$id`, `Shared Group ($code)` with 2 members, random 6-char join codes (alphabet without `I`, `O`, `0`, `1`), rotate/rename/day-sheet locally. In production this path must not exist: no token or no client means a typed failure. | `gc:23-25,82-163,260-271,322-333,377-383,419-424,539-544,629-636,750-757` | Scaffolding: moves to `lib/data/fakes/` (demo profile `APP_FLAVOR=demo`, tests). DECIDED |
| G-R36 | The controller seeds a sample group in its constructor in **every** build: "Family Care", code `XK92P4`, token `token_family_care_sample`, 3 members (Mom, Alex, You), place "Oak Clinic", events "Cardiology Checkup" 10:00-11:30 and "Pharmacy Pickup" 13:00-13:30 today, a day sheet for today. | `gc:82-157` | Scaffolding: demo profile and tests only; other profiles start empty. DECIDED |
| G-R37 | The hub's "Scan QR code" opens a camera sheet (`QrScanSheet`, mobile_scanner). An invite QR (`https://fenna.tech/join/<code>`, legacy `navigatemyday://join/<code>`, or a bare 4–12 character code) closes the sheet and fills the code field (no auto-join); any other QR shows "This QR code isn't a NavigateMyDay invite." and keeps scanning; "Enter code instead" closes it and focuses the field; Cancel changes nothing. Torch toggle; camera-denied and unavailable states keep the manual-entry button. | `groups_hub_page.dart`, `widgets/qr_scan_sheet.dart` | Implemented (M11) |
| G-R38 | Every controller mutation sets `isLoading = true`, clears `error`, notifies, and in `finally` sets `isLoading = false`; on exception stores `e.toString()` in `error` and **rethrows** (except `syncAll`, G-R46, and `loadMembers`). `isLoading` is one global flag, so overlapping operations clear each other's state. No widget reads `isLoading` or `error`; pages use their own `_isJoining`, `_isSavingDaySheet`, `_isActionInProgress`. | `gc:234-292,605-850` and UI `hub:21,158`; `det:26,61`; `inv:41` | KNOWN BUG (design). Target: per-operation async state in the Riverpod notifier; no global flag |
| G-R39 | All user-visible failures are SnackBars with the **raw exception text** (`Failed to ...: $e`) on the error color. | `hub:88,186`, `det:77`, `inv:66,142,186,232` | KNOWN BUG. Target: see G-R40 |
| G-R40 | **Target (decided):** no transport exception reaches the UI; raw exception text is never shown. The repository returns `Result<T, AppFailure>`; the UI maps `AppFailure` kinds to friendly copy. Kinds the code distinguishes today: `unauthorized` (401), `forbidden` (403), `notFound` (404), `conflict` (409), `gone` (410), `badRequest` (400), `server` (5xx and everything else), plus transport failures the code does **not** classify (offline, timeout, TLS, malformed body). Copy is a token/l10n question (section 4). | `gm:516-562`, `api:75-93` | DECIDED (structure); copy: PRODUCT DECISION |

### 2.7 Sync, restore, tokens, identity

| ID | Rule | Source | Status |
|---|---|---|---|
| G-R41 | `syncAll` is a no-op without a client. It has **no UI trigger** anywhere in `lib/`. | `gc:558-561` | DECIDED (Marcus 2026-11-15: recommendation accepted): recommend sync when the hub opens, pull-to-refresh on the hub list (and on the detail Events/Places/Day sheet tabs), and once after create/join; no background or resume sync in M3 |
| G-R42 | Sync request: `POST /sync` with one global `cursor` (omitted when null) and a map of **all** known group tokens. Loop while `response.hasMore`. | `gc:570-578`, `api:219-232` | DECIDED |
| G-R43 | The `hasMore` loop has no page cap (a server that always answers `hasMore: true` loops forever). | `gc:568-578` | DECIDED (Marcus 2026-11-15: recommendation accepted): recommend cap 50 pages per `syncAll`, then `AppFailure.server` (keep the partial progress and cursor) |
| G-R44 | 410 (or `code == gone`) on `/sync`: cursor reset to null and the loop continues, **uncapped** (a persistent 410 loops forever; each retry also re-sends all tokens). The reset path is tested once (cursor expired then clean resync). | `gc:580-582`, `nmd_api_client_test.dart:167-236` | DECIDED (Marcus 2026-11-15: recommendation accepted): recommend **1 cursor reset per `syncAll`**; a second 410 in the same call returns `AppFailure.gone` and keeps the cursor null |
| G-R45 | 401 (or `code == unauthorized`) on `/sync`: first time per `syncAll`, `POST /groups/restore` (device id only, body `{}`), overwrite stored tokens for every returned group, upsert the returned groups, then retry the sync; a second 401 propagates. Restore never removes tokens or groups absent from its answer. Untested. | `gc:583-591`, `api:191-217` | DECIDED, and **broadened per the decision**: the 401 -> restore-once -> retry behavior moves into a dio interceptor for **all** group calls (the retry must rebuild the `Authorization` header from the refreshed token for that group; `POST /groups/restore` itself never triggers it; concurrent 401s share one in-flight restore; at most one retry per request). If the group is absent from the restore answer, the call fails with `AppFailure.unauthorized` and the group is kept (the next sync reports `revokedGroupIds`) |
| G-R46 | Any other sync error is caught at the outer `try`, stored as `error = e.toString()`, and **swallowed**; `isLoading` false; callers cannot tell it failed. | `gc:597-602` | KNOWN BUG. Target (decided): `syncAll` returns `Result<void, AppFailure>`; the UI shows a non-blocking retry banner |
| G-R47 | A sync page is applied as: remove `deletedGroupIds` and `revokedGroupIds` (group, token, members, places, events, day sheets, and selection reset); upsert `groups`; remove `deletedPlaceIds` / `deletedEventIds` from every group, then upsert `places` / `events` by id (appending unknown ids); upsert `daySheets` by `(groupId, date)`. There are no day-sheet tombstones. An id that is both deleted and upserted in the same page is re-added (group case) because tombstones apply first. Events/places for a group not in the list are stored anyway. | `gc:165-232` | DECIDED |
| G-R48 | After a sync page, `_cursor = response.cursor` even when `cursor` is null/absent, which silently restarts the next sync from scratch. | `gc:577` | DECIDED (Marcus 2026-11-15: recommendation accepted): recommend keep the previous cursor when the response omits one, and flag it as `invalidResponse` when `hasMore` is true and `cursor` is null |
| G-R49 | Sync does not return members; member lists exist only from `loadMembers` or the local stub (G-R13, G-R31). `memberCount` arrives with each group. | `gm:390-456` | DECIDED |
| G-R50 | A group removed by sync (`revokedGroupIds`, `deletedGroupIds`) disappears with no notice to the user. | `gc:187-192` | DECIDED (Marcus 2026-11-15: recommendation accepted): recommend a one-time non-blocking notice `Removed from <name>` / `<name> was deleted` (see G-R16) |
| G-R51 | Concurrent `syncAll` calls are not guarded (two loops would race on `_cursor` and tokens). | `gc:558-603` | DECIDED (Marcus 2026-11-15: recommendation accepted): recommend single-flight (a second call awaits the first's result) |
| G-R52 | `X-Device-Id` is required (8-128 chars, never in a body) but **nothing generates or stores one** in `lib/`; only the test passes a constant. Target (decided): a random UUID v4 created on first use, persisted in secure storage as `nmd.deviceID`, reused for every request, never regenerated; if secure storage cannot be read or written the API is unusable and calls fail with `AppFailure.storage`. | `api:9,18-21,54`; built in `docs/integrations/nmd-backend.md` section 1 | DECIDED |
| G-R53 | Per-group tokens are held in an in-memory map `{groupId: token}`. Target (decided): persisted in secure storage as `nmd.token.<groupId>` (`kSecAttrAccessibleAfterFirstUnlock` on iOS per architecture doc), written after create/join/restore, deleted when the group is removed (leave, delete, revoked, tombstone). | `gc:12,176`; built in `docs/integrations/nmd-backend.md` section 1 | DECIDED |
| G-R54 | Group data (groups, members, places, events, day sheets) and the cursor stay in memory only; a cold start has no groups until sync. Target (decided): group data in memory; on cold start read tokens, then run a full sync (cursor null). | `gc:11-19` | DECIDED. Edge: no stored tokens at cold start (reinstall, token lost): PRODUCT DECISION, recommend call `POST /groups/restore` once on first launch when the token store is empty (iOS keychain survives reinstall, Android secure storage does not, so restore can only help on iOS), then sync |
| G-R55 | `checkHealth` (`GET /api/health`) returns true only on 200 and swallows all errors; no caller. | `api:31-41` | DECIDED (Marcus 2026-11-15: recommendation accepted): recommend keep it in the repository for diagnostics, no UI in M3 |

## 3. Fixtures and fakes needed (scaffolding)

| Scaffolding | Source | Destination |
|---|---|---|
| Sample group `group_family_care` "Family Care", code `XK92P4`, role owner, `memberCount` 3, `changeSeq` 1 | `gc:83-93` | `test/fixtures/groups_fixtures.dart`, `FakeGroupsRepository` (demo profile) |
| Sample members You (Owner) / Mom (Viewer) / Alex (Editor) | `gc:95-114` | same |
| Sample place Oak Clinic, `100 Medical Center Way`; events Cardiology Checkup (10:00-11:30, `100 Medical Center Way, Suite 300`) and Pharmacy Pickup (13:00-13:30, `250 Main Street Pharmacy`), built from "today" | `gc:116-142` | same; fixtures take a `now`/`Clock` so tests are deterministic |
| Sample day sheet for today with both event ids | `gc:144-148` | same |
| Fake tokens `token_$id`, `token_family_care_sample`; ids from `DateTime.now()`; `Shared Group ($code)`, 2 members; random 6-char join code generator; offline create/join/rotate/rename/delete/leave/revoke/day-sheet/place/event mutations | `gc:84,159-163,260-271,322-333,377-383,419-424,549-554,629-636,750-757` | `lib/data/fakes/fake_groups_repository.dart` (stateful, in memory), demo profile and tests only; fake tokens never reach secure storage |
| Mock QR scanner dialog and "Use code XK92P4" | `hub:97-152` | demo-only action or removed; not production |
| Placeholder QR icons (join card, invite card) | `hub:419-440`, `inv:385-406` | placeholder UI, not scaffolding data; real QR is out of M3 |
| Tests that depend on the seed (`Family Care`, `XK92P4`, `1 active group`, `Owner · 3 members`, `Shared Group (XK92P4)`, `Cardiology Checkup`) | `test/features/groups/groups_ui_test.dart:44,52,67,109,120,138,197` | rewrite against `FakeGroupsRepository` overrides; the `AppShell` test must set the demo repository, because production starts empty |

## 4. Token / l10n questions

| Item | Source | Question |
|---|---|---|
| Hard-coded strings: all hub, detail and sheet copy, dialog titles/actions, snackbars (`Created <name>`, `Joined <name>`, `Day sheet saved`, `Join code rotated`, `Invite link copied to clipboard`, `Invite link ready to share`, `<name> removed`), empty states, "Group no longer exists", role labels `Owner/Editor/Viewer` in `GroupRole.label` (`gm:6-15`) | `hub`, `det`, `inv`, `gm` | l10n keys in M5; M3 must not add more literals than needed. New copy for failures (G-R40) |
| Plural: "`1 members`" in hub rows and Members header | `hub:365`, `inv:571` | pluralization via `intl` `Intl.plural` (M5); Settings subtitle already singularizes (`set:117`) |
| `Today · yyyy-MM-dd` ISO date in the day sheet header | `det:599` | localized date format via `intl` (Dates decision) |
| Hand-rolled 12-hour time | `det:48-57` | `intl` `DateFormat` + 24-hour setting (G-R18) |
| Hard-coded colors/sizes (`Colors.white`, `Colors.black` shadow, fixed radii/paddings) | `hub:600-608`, `det:761`, `inv:394,475` | token work is M5; out of M3 |

## 5. Data layer target

Everything here is already decided by the PM (section "Decided conventions") unless marked.

- **Layout.** `lib/data/http/` (dio client, interceptors); `lib/data/groups/` (models, `GroupsRepository` interface, `NmdGroupsRepository`, `AppFailure`, `Result`); `lib/data/fakes/fake_groups_repository.dart`; UI/state stays in `lib/features/groups/`. Models become freezed + json_serializable with the camelCase/snake_case tolerance (the tolerance rules were in section 4 of the old backend notes, removed; history keeps them) kept as explicit `@JsonKey(readValue:)` helpers or a pre-normaliser.
- **dio.** Base URL from `AppEnv.nmdApiBaseUrl` (default `https://fenna.tech/api/nmd`; health URL becomes derived or a second env key: PRODUCT DECISION, recommend derive `<origin>/api/health`). Add explicit connect/receive timeouts (the current client has none; recommend 10 s connect, 20 s receive). Interceptors: (1) headers: `Content-Type`, `X-Device-Id` from secure storage; (2) auth: add `Bearer <token>` for `/groups/:id...` calls by looking up that group's token; (3) idempotency: generate a UUID `Idempotency-Key` per mutating call and reuse it on retries (today no caller supplies one, so a retried create makes duplicates); (4) 401: single-flight `POST /groups/restore` once, refresh tokens, retry once (G-R45); (5) retry: at most 2 retries with backoff for idempotent GET/PUT/DELETE on connection errors and 502/503/504 only; never retry a non-idempotent POST without an idempotency key. Path segments must be encoded (`Uri.encodeComponent`; today unencoded).
- **Result and failures.** Hand-written `sealed class Result<T, E>` with `Ok`/`Err`; `sealed class AppFailure` with kinds: `offline`, `timeout`, `unauthorized`, `forbidden`, `notFound`, `conflict`, `gone`, `badRequest`, `server`, `invalidResponse`, `storage`, `unknown`. dio exceptions, `FormatException`, `TypeError` and `NmdApiException` are mapped inside the repository; raw `message` and exception text are kept for logs only, never shown.
- **Repository surface (per decisions):** `createGroup`, `joinGroup`, `restore`, `sync(cursor, tokens)` (returns page + cursor), `syncAll` orchestration (page cap G-R43, single 410 reset G-R44, single-flight G-R51), `updateGroup` (rename, rotate), `deleteGroup`, `leaveGroup`, `listMembers`, `updateMyMember`, `revokeMember`, place CRUD, event CRUD, `putDaySheet`, `checkHealth`. Repositories hold the token store and device-id provider and own the secure-storage keys `nmd.deviceID` and `nmd.token.<groupId>` behind a `SecureStore` interface (fake in tests).
- **State.** A Riverpod `@riverpod` notifier replaces `GroupsController`; state is an immutable value (groups, members/places/events/day sheets per group, cursor, per-operation async status); `AppShell`, `SettingsPage`, `AssistedCareHomePage`, hub, detail and sheet read the provider instead of a constructor-passed controller. Provider files must not import Flutter material (build.yaml note in AGENTS.md).
- **Profiles.** `APP_FLAVOR=demo` and tests override `groupsRepositoryProvider` with `FakeGroupsRepository` seeded from fixtures; `dev` and `prod` use `NmdGroupsRepository` and start with no groups.
- **Time.** Parse event times to UTC; serialize UTC `Z`; format for display with `intl` in local time (G-R18..G-R20).
- **UI wiring.** Sync on hub open and pull-to-refresh (G-R41), `loadMembers` when the Members sheet opens (G-R31), viewers read-only via `GroupRole.canEdit` (G-R28), no raw errors (G-R40).

## 6. Out of M3 scope (not rules)

- Outbox, attempts, permanent-error drop, skip-pending-ids on sync (`docs/legacy-inventory.md` Planned, not built).
- Real QR scanning and QR generation; camera permission; registering the `navigatemyday://join/` deep link.
- Identity on join/create (`provider`, `idToken`, `deviceName`) and `PATCH /groups/:id/members/me` UI.
- Local persistence of group data and the cursor (`nmd-store.json`).
- Rename-group, place and event editing UI inside Groups; saving local events to a group destination (inventory row 39).
- Owner transfer, member role change, notifications.
- Native share sheet (would need a new dependency).

## 7. Open questions

PRODUCT DECISIONs above, collected with a recommendation each.

| # | Question | Recommendation | Rules |
|---|---|---|---|
| Q1 | Give `syncAll` and `loadMembers` UI triggers in M3? | Yes: sync on hub open + pull-to-refresh (+ once after create/join); `loadMembers` when the Members sheet opens. No background/resume sync | G-R41, G-R31 |
| Q2 | 410 cap | 1 cursor reset per `syncAll`, then `AppFailure.gone` | G-R44 |
| Q3 | Sync page cap | 50 pages per `syncAll` | G-R43 |
| Q4 | Event time offset on write | Send UTC `...Z`; store/parse UTC; display local with `intl` (matches the Dates decision). Backend handling of offset-less times is UNKNOWN | G-R19, G-R20 |
| Q5 | Malformed event/place row in a sync | Drop the row and continue; single-item calls return `invalidResponse`; never default to 1970 | G-R19 |
| Q6 | Group removed while its detail page is open (leave, delete, revoked) | Auto-pop to the hub with a notice naming the group | G-R16, G-R50 |
| Q7 | Detail Events/Day sheet list window and order | Sort by `startsAt`; Events tab shows in-progress and upcoming grouped by local day; Day sheet default selection = today's events | G-R17, G-R24, G-R26 |
| Q8 | Whose "today" is the Day sheet date | Saver's device-local date; document it | G-R23 |
| Q9 | Members count source | `members.length` once loaded, else `memberCount` | G-R31 |
| Q10 | Can a viewer see the invite/join code? Is the role bound to the code or chosen by the joiner (`asViewer`)? | Backend question. If the joiner chooses, hiding the code from viewers does nothing; keep the Invite tab for all roles until the backend owner confirms | G-R11, G-R29 |
| Q11 | Owner leaves | Owner can only delete (today). Recommend keep, and disable Delete confirm copy ambiguity: show member count in the dialog | G-R34 |
| Q12 | Cold start with no stored tokens | Call `POST /groups/restore` once on first launch with an empty token store (helps on iOS only), then sync | G-R54 |
| Q13 | Sync/removal notices | One non-blocking notice per removed group | G-R50 |
| Q14 | Single-flight sync | Yes | G-R51 |
| Q15 | Cursor null in response | Keep previous cursor; `invalidResponse` if `hasMore` with no cursor | G-R48 |
| Q16 | "Go" pill stub on places | Hide until the Maps handoff (M4/M8) is decided | G-R21 |
| Q17 | Share button behavior and deep link | Out of M3; keep copy-link, rename Share's snackbar or hide Share until a share sheet exists | G-R29 |
| Q18 | Group and member name length limits, join code validity errors | Backend owner to confirm (UNKNOWN in code); until then enforce only trim and non-empty | G-R8 |
| Q19 | Loading and error UI on the hub | Skeleton row while first sync runs; inline retry banner on failure | G-R7, G-R46 |
| Q20 | Health URL and timeouts | Derive health URL from the base origin; 10 s connect / 20 s receive | section 5 |

## Decisions log (2026-11-15, Marcus)
- All PRODUCT DECISION recommendations in this spec and in Open questions accepted as written (sync triggers, UTC send / local display, 1 cursor reset per `syncAll`, 50-page cap, single-flight sync, drop malformed sync rows, auto-pop removed group with notice, day sheet defaults to today, hide Places Go stub, skeleton + retry banner, 10 s connect / 20 s receive timeouts, Invite tab for all roles and trim/non-empty only until the backend owner answers Q10/Q18).
- Cold start (G-R54): with no stored tokens, call `POST /groups/restore` once, then sync.
- Error copy (G-R40): PM drafts short messages per `AppFailure` kind as literal strings (until M5 l10n); Marcus reviews in the PR.
- G-R25 removed with the Day sheet (no longer an open item).
- 2026-11-15 (PR #11 review): error copy approved; tap targets are 48 dp minimum (app-wide standard); Day sheet removed from Groups UI and app state (G-R23–G-R28 REMOVED); repository `putDaySheet` and sync model fields stay so backend payloads still parse.
- 2026-11-15 (server contract, `docs/integrations/fenna-api-structure.md`): create/join send `deviceName` = a platform default (`iPhone` / `Android device`, no new dependency), trimmed to 60; editing it via `PATCH /members/me` stays out of M3 (Q22). The Invite + Members sheet is owner-only; editors and viewers don't get the button (Q23; supersedes "Invite tab for all roles"). Hub rows: owners show the member count once the Members list has loaded, non-owners show the role only (Q24). All-day/multi-day for group events (Q21) deferred: Groups has no event-editing UI.
