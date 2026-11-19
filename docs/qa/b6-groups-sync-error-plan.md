# B6 test plan: "Couldn't sync groups" with no groups

Branch `fix/groups-sync-error`. Budget 1-3, planned 2.

**These are regression pins, not failing repros.** Root cause was hosting
(`fenna.tech` 308-redirected to `www.fenna.tech`; dio did not follow it and the mapper
returned `AppFailure.server`). Hosting is fixed and there is no app code change, so both
cases are expected to PASS against current code. Marcus decided a 3xx stays `server`.

## Cases

| ID | Level | Target test file | Inputs / doubles | Expected | Risk covered |
| --- | --- | --- | --- | --- | --- |
| B6-T1 | integration (notifier + real `NmdGroupsRepository`) | `test/features/groups/groups_sync_rules_test.dart`, in group `persistence` next to the G-R54 cold-start test | Existing fake NMD server and `c` container from that file. Empty `FakeSecureStore`. Handler: `/groups/restore` -> `FakeResponse(200, {'memberships': []})`, anything else -> `FakeResponse(500)` so an unexpected `/sync` would fail the test. | `restoreIfEmptyThenSync()` returns `null`; `groupsState.syncFailure` is null; `groupsState.groups` is empty; `hasSyncedOnce` is true; requests are exactly `['/groups/restore']` (no tokens, so no `/sync`, per G-R41). | The real fresh-device cold start with no groups yields no failure, so the hub has no banner. Existing tests only cover non-empty restore bodies or a fake repository. The `{'memberships': []}` empty object is not pinned anywhere. |
| B6-T2 | unit (repository) | `test/data/groups/nmd_groups_repository_test.dart`, in group `restore (G-R45, G-R54)` after `restoreIfEmpty retries after a failure` | Fresh `FakeSecureStore` and `server.newRepository(store:)`. Handler: `i == 0 ? FakeResponse(308) : FakeResponse(200, {'memberships': []})`. | First `restoreIfEmpty()` is `Err` with `ServerFailure` and `statusCode == 308`. Second call is `Ok` and empty, with 2 requests in total (a failed restore is retried). | Pins Marcus's decision: a redirect is a server config fault, so it maps to `server` and is not followed, retried or swallowed. Also pins that the one-per-run guard is not set by a failed restore. |

Both should be written as plain tests (no `PARAM` group). T2 could instead be one more
row in `error mapping to AppFailure (G-R40)`, but that table calls `createGroup`, not
restore, so a separate test is clearer.

## Already covered (dropped)

- Candidate 2, "restore or sync answers 5xx -> banner still shows". Three tests cover it:
  - `test/features/groups/groups_v2_rules_test.dart`, `V-GR-3: a failed sync shows the banner with Retry...`, and `V-GR-3: the banner never shows raw server text` (server 500 -> `groupsFailureGeneric`).
  - `test/features/groups/groups_notifier_test.dart`, `a failed restore is returned, stored in syncFailure and skips the sync`.
  - `test/data/groups/nmd_groups_repository_test.dart`, `restoreIfEmpty retries after a failure` (503) and `500 -> ServerFailure` in `error mapping to AppFailure (G-R40)`.
- Hub UI for an empty list with no failure showing `groupsEmptyTitle`: `groups_v2_rules_test.dart` (test "V-GR-3: no groups shows the empty copy with Create and Join", lines 380-388) and `groups_rules_test.dart:123`. No widget case added.
- No-token sync makes no request and is not a failure: `groups_sync_rules_test.dart`, `G-R41`. T1 builds on it.

## Not tested, why

- A widget test of hub + real repository + HTTP double: the failure is decided in the repository/notifier (T1) and the banner rendering is already covered by V-GR-3, so a combined test adds cost and no new risk.
- Other 3xx codes (301/302/307): the mapper treats all non-listed statuses alike (`422 -> ServerFailure` is already in the table). One 308 is enough.
- Redirect following in dio: out of scope, hosting fix and a deliberate decision not to follow.
