# Integration plan: calendar disconnect (Google, Microsoft), R11

Status: APPROVED (by Marcus, 2026-11-19)
Stack: flutter   Platforms: ios (release target), android (secondary)

## Purpose
R11 lets the user disconnect a Google or Microsoft calendar account from Settings → Calendars in every state except Not connected, including while a sign-in is pending (`connecting`). Marcus decided on 2026-11-19 that disconnect shows a busy state, has a 15 s deadline, always clears local tokens and cached events, and silently ignores a remote sign-out failure. This plan changes only the sign-out and cancel semantics of the existing integrations. Scopes, client IDs, redirect URIs and config stay as they are. Sources: `docs/design/r11-settings-polish/feasibility.md` §4.3–4.5 (N1, N2), and spec rules R11-R16…R19.

## Auth
- Flow, client IDs, redirect URIs, scopes and token storage: unchanged (see `docs/integrations/google.md`, `microsoft.md`, `calendar-sync.md`).
- **Sign-out and revocation (changed):**
  - `CalendarAccounts.disconnect(source)` always forgets the source locally: tokens, cached events and account state (`_forget`). It then sets `signedOut` and returns `Ok`, even when the remote or plugin sign-out fails or times out.
  - It returns `Err(storage)` only when the local cache clear itself failed; the page ignores that error.
  - Remote sign-out runs under a 15 s deadline that comes from a new `calendarDisconnectTimeoutProvider` (`Provider<Duration>`), modeled on `calendarRestoreTimeoutProvider`, so tests can shorten it.
  - Today the code returns early on `Err` (`calendar_accounts.dart:355`). That early return goes away.
- **Microsoft (N2):** `MicrosoftCalendarProvider.signOut` clears its in-memory session (`_clearSession()`) on every path, including a non-`noAccount` `MsalError`, and makes a best-effort attempt at removing the MSAL account. Today it returns `Err` before `_clearSession()` (`microsoft_calendar_provider.dart:136-147`), so the next `restoreAll` can bring the account back as `connected`.
- **Google:** keep the current order: drop `_account`, swallow `disconnect()`, call `GoogleSignIn.signOut()` (`google_auth.dart:189-200`). A throw from `signOut()` is mapped to `Err` after the local state is already cleared.
- **Pending interactive sign-in:** the SDK cannot cancel it (`GoogleSignIn.authenticate` and MSAL `acquireToken` return no cancel handle). Instead:
  - `_connect` captures the source epoch before `await provider.signIn`. `disconnect` already bumps the epoch.
  - A result that comes back after the epoch changed is stale and is ignored: no `_set`, no reconcile. If that result is `Ok`, `provider.signOut()` is called best effort so the plugin session does not survive.
  - `connect()` returns `Err(cancelled)`, and its future completes so the page's tap block clears.
  - The OS sign-in sheet stays on screen until the user closes it; the app cannot dismiss it.
  - A startup restore that is still `connecting` is already cancellable this way (`calendar_accounts.dart:127-133`).

## Endpoints and contracts
| Operation | SDK call | Change |
| --- | --- | --- |
| Disconnect Google | `GoogleSignIn.disconnect()` then `signOut()` | under the 15 s deadline; failure ignored after the local clear |
| Disconnect Microsoft | MSAL `signOut` / remove account | `_clearSession()` on every path; failure ignored |
| Interactive connect | `GoogleSignIn.authenticate`, MSAL `acquireToken` | epoch guard; a late result is ignored and signed out best effort |

## Errors, limits and retries
- Remote sign-out failure or timeout: not shown to the user (no `calendarDisconnectFailed` toast for remote errors), and not retried.
- `Err(cancelled)` from a superseded `connect()`: not shown.
- Timeouts: disconnect 15 s; connect has no deadline (Marcus, 2026-11-19).

## Configuration and secrets
None change. No Info.plist, entitlements, manifest, env or CI changes.

## Data handling
Disconnecting deletes the source's cached events and tokens on the device. Nothing is deleted from the provider's calendar. Tokens and account emails are never logged.

## Verification checklist (integration-verifier, release check mode)
- [ ] `disconnect` always calls `_forget` and sets `signedOut`, for remote Ok, Err and timeout → evidence: `calendar_accounts.dart` and tests
- [ ] The deadline comes from `calendarDisconnectTimeoutProvider` (15 s), overridable in tests → evidence: provider plus a test with a shortened deadline
- [ ] Microsoft `signOut` calls `_clearSession()` on every path → evidence: `microsoft_calendar_provider.dart` and tests
- [ ] After disconnect, `restoreAll` does not revive the source, for both providers including the case where the remote sign-out failed → evidence: test
- [ ] A late interactive sign-in result after disconnect is ignored, `signOut` is called best effort, and `connect()` completes with `Err(cancelled)` → evidence: test
- [ ] No scope, client ID, redirect or config changes → evidence: `git diff origin/main -- ios/ android/ env/ pubspec.yaml`
- [ ] No secrets in the repo: `git grep -nIE "client_secret|api[_-]?key|BEGIN PRIVATE KEY"`
- [ ] Device smoke test (Marcus, iOS): connect Google → Disconnect → relaunch → still Not connected; same for Microsoft; Disconnect while the Google sign-in sheet is open → the sheet result is ignored

## Slices
1. **S1** (api-integrator): `lib/data/calendars/accounts/calendar_accounts.dart`, `lib/data/calendars/microsoft/microsoft_calendar_provider.dart`, `lib/data/calendars/google/google_auth.dart`; tests `test/data/calendars/accounts/calendar_accounts_test.dart` (+ `test/support/calendar_test_overrides.dart` if its fake overrides `disconnect`).

## Open decisions
None. Cancelling a pending sign-in is done by ignoring the late result; the OS sheet stays on screen (SDK limit).
