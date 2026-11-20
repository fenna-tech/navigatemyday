# R11 Settings polish: feasibility (app-bridge, 2026-11-19, work order R11-10)

Inputs: `context.md`, `spec.md` (db25560, R11-R1 to R33, option C), `type.md`, `tokens.md`, `a11y.md`, `flow.md`. Code wins over docs. Figma not re-read (view only; every Figma point is in the FIGMA CHANGE section below). Nothing was run; "Not verified on device" applies to every sign-in and focus claim (no `integration_test/`).

## 0. Summary

| Tag | Count | Items |
|---|---|---|
| `OK` | most of the 28 live rules (R11-R1, R11-R7 to R11-R33) | R11-R12 is CONFLICT; R11-R16 to R11-R19 NEEDS API CHANGE; R11-R15, R11-R27, R11-R28 need a new or extended component; the rest OK (section 1) |
| `NEEDS API CHANGE` | 2 | N1 disconnect contract in `CalendarAccounts` (deadline, always-local-clear, cancel a pending sign-in); N2 provider `signOut` must clear the local session when the remote call fails (api-integrator) |
| `NEEDS NEW COMPONENT` | 4 | `focusNode` on `AppRadioRow`; busy-capable Disconnect button; root-attention provider; disconnect controller + fallback function |
| `CONFLICT` | 2 | C1 row semantics shape (spec R11-R12 / section 9 merged "title, value" vs a11y.md label + value); C2 spec says `settingsSourceDisconnected` is "changed", it does not exist in the arb (it is new) |
| `PRODUCT DECISION` | 0 | none needed; two notes for the PM in section 8 |

Already true in code (no change, contrary to the work order list): glyph and chevron are 20 dp (`AppSizes.iconMd`, `setting_badge.dart:30`, `setting_row.dart:93`); `rowTitle` is already w600 (`app_theme.dart:50-54`); the Groups tile is `badgeGreen` (`settings_page.dart:68`). Those are Figma-only fixes.

## 1. Per rule: where it lands

R11-R2 to R11-R6 are removed (IDs unused; delete their tests, do not skip). Paths are `lib/` unless noted.

| Rule | Lands in | New / change | Tag | Reason |
|---|---|---|---|---|
| R11-R1 | `features/settings/providers/root_attention_provider.dart` (new); read by `settings_page.dart` | new + change | OK | Inputs exist: `calendarAccountsProvider` (`data/calendars/accounts/calendar_accounts.dart:44-47`, `AccountStatus.connection`), `settingsNotifierProvider.activeSource`. Resolve the **effective** active source as the Calendars page does (`calendars_settings_page.dart:163-168`: Apple off iOS falls back to `CalendarSource.platformDefault`); the root today does not (`settings_page.dart:62`). Mapping: `needsReauth` -> Needs sign-in; `connecting` -> Checking… (no glyph); `connected` -> none; every other state -> Not connected. For Apple prefer `permissionStatusNotifierProvider.calendar` over the account state (as `activeCalendarAccessProvider` does, `providers/calendar_access_provider.dart:30-52`): a user who revokes access in iOS Settings while Apple is `connected` is not re-restored on resume (`calendar_accounts.dart:111-119`, `connected` with an account is left alone), so the account state alone could stay silent. |
| R11-R7 | `settings_page.dart:39-83` | change | OK | Drop `value:` from Navigation, Groups, Assisted Care, Appearance; remove the `groupsNotifierProvider` watch (`:24-26`) and `schemeName` switch (`:29-34`) from this page. |
| R11-R8 | `ui/setting_row.dart:74-102` | change | OK | Wrap in `Container`/`DecoratedBox`: `palette.surface`, `Border.all(palette.border, AppStroke.hairline)`, `BorderRadius.circular(AppRadius.md)`, `clipBehavior: Clip.antiAlias`; keep `ringInside: true` (`:76-77`, commit 73df7ee) and clip the press overlay to the card radius. Other callers: `about_settings_page.dart:33,40,56`, `assisted_care_settings_page.dart:119`, `calendars_settings_page.dart:275,408` get the card too (consistent); `places/widgets/place_editor_sheet.dart:674,881` already sit in their own `_RowCard` (`:998-1019`, radius lg, `borderStrong`) or a sheet: add `card: false` there, or they double-border. |
| R11-R9 | `ui/setting_badge.dart` | none | OK | Already 32 dp (`AppSizes.settingBadge`), `AppRadius.sm`, glyph 20, gap 12 (`setting_row.dart:83`). Only the dark fills change (section 3). |
| R11-R10 | `ui/setting_row.dart:85-96` | none | OK | Chevron already trailing, `chevronForward` mirrors via the icon font direction as built; verify RTL in the existing rows test. |
| R11-R11 | `ui/setting_row.dart` | change | OK | Fit test, section 2.4. |
| R11-R12 | `settings_page.dart:106-141` (`_RootRow`), `ui/setting_row.dart` | change | CONFLICT C1 | See section 1.1. Tile is already `ExcludeSemantics` (`setting_badge.dart:16`), chevron too (`setting_row.dart:91`); the new warning glyph must be wrapped as well. |
| R11-R13 | `calendars_settings_page.dart:211-219` | change | OK | `removable` becomes: Google/Microsoft whose connection is not `signedOut`, `notConfigured`, `unavailable`, `denied`. i.e. `connected`, `needsReauth`, `connecting`. Note `signedOut` after a failed connect with admin consent stays hidden (as today). |
| R11-R14 | `features/settings/widgets/remove_calendar_account_sheet.dart:10-21` | change | OK | Swap to `calendarDisconnectConfirmTitle(provider)`, `calendarDisconnect`, body `calendarDisconnectConfirmBody` or new `...BodyFallback(fallback)`; add parameter `String? fallbackName`. All three `calendarDisconnect*` getters exist with no readers today. Rename the file/function to `disconnect_calendar_account_sheet.dart` (builder's call; `showRemoveCalendarAccountSheet` has one caller, `calendars_settings_page.dart:113`). `SheetWithActions.show` returns bool, Cancel/scrim/back = false (`ui/sheet_with_actions.dart:37-`). |
| R11-R15, R11-R28 | `features/settings/widgets/disconnect_account_button.dart` (new, replaces `_DestructiveTextButton`, `calendars_settings_page.dart:483-533`) + `features/settings/providers/calendar_disconnect_controller.dart` (new) | new | NEEDS NEW COMPONENT | `AppButton(loading: true)` cannot be reused: it keeps semantics `enabled: true` while loading (`ui/app_button.dart:119,153`, D-5.4) but the spec wants `enabled: false` and label without ellipsis. Extend the existing private button: `busy` flag, spinner `AppSizes.spinner` + `AppSpacing.sm` gap + `settingsDisconnectingSource`, `ValueKey('disconnect-<source>')` set by the caller, same node idle/busy. Guard: controller state `Set<CalendarSource> busy`; `run(source)` returns immediately if already in the set (set synchronously before the first `await`). |
| R11-R16 | `data/calendars/accounts/calendar_accounts.dart` | change | NEEDS API CHANGE N1 | Cancel path, section 4.4. |
| R11-R17 | same, `disconnect` (`:345-364`) | change | NEEDS API CHANGE N1 | `_call(provider.signOut).timeout(ref.read(calendarDisconnectTimeoutProvider))` with a new `Provider<Duration>` (15 s) like `calendarRestoreTimeoutProvider` (`:28-30`) so tests can shorten it. |
| R11-R18, R11-R19 | same + `microsoft_calendar_provider.dart:136-147`, `google/google_auth.dart:189-200` | change | NEEDS API CHANGE N1, N2 | Today `if (result.isErr) return result;` (`:355`) leaves the source connected and the page shows `calendarDisconnectFailed` (`calendars_settings_page.dart:122-132`). New contract: always `_forget(source)` then set `signedOut`; remote failure/timeout ignored; return `Ok` (keep `Err(storage)` only when the cache clear failed, the page ignores it). N2: Microsoft `signOut` returns `Err` on a non-`noAccount` `MsalError` **before** `_clearSession()` (`:139-144`), so the MSAL account can survive and the next `restoreAll` (state `signedOut` is restorable, `:113`) would revive it as `connected`. The provider must clear its in-memory session on every path and make a best effort at the plugin cache. Google already drops `_account` and calls `GoogleSignIn.signOut()` after a swallowed `disconnect()` (`google_auth.dart:189-200`) but `_guard` maps a throw from `signOut()` into `Err` after `_account = null`; keep that order. Residual risk (cannot be closed in app code): if the plugin's own sign-out throws, its keychain entry may remain; not verified on device. |
| R11-R20 | `calendars_settings_page.dart` + controller | change | OK | Button leaves the tree when the connection is `signedOut` (R11-R13 set); row text already reads "Not connected" via `_SourceRow` default branch (`:335-343`). |
| R11-R21 | `features/settings/models/calendar_fallback.dart` (new, pure function) + controller calls `settingsNotifierProvider.notifier.setActiveSource` (`providers/settings_notifier.dart:116`) | new | OK | `CalendarSource? disconnectFallback({required source, required activeSource, required accounts, required platform})`: if `source != activeSource` -> null; else first of `[google, microsoft]` excluding `source` whose connection is `connected`; else `CalendarSource.platformDefault(platform)`; if that equals `source` -> null (Android Google-only). Needs `isAvailableOn` filter for Apple off iOS (`calendar_source.dart:11`). Note the spec's order is Google then Microsoft, **not** full source order: a connected Apple does not outrank a connected Microsoft. Today `disconnect` never touches `activeSource` (`calendar_accounts.dart:357-360`; context.md G3). Order of operations: `setActiveSource(fallback)` after `disconnect` returns and before the announcement. |
| R11-R22, R11-R32 | `calendars_settings_page.dart:174-244` | change | OK | `isRestricted` already exists (`:176-179`, `denied` or `writeOnly`). Add `isNotAsked = activeSource == apple && calendarPermission == notDetermined` -> `AppBanner(kind: info, text: calendarPickerNotAllowed, actionLabel: calendarPickerAllow, onAction: () => _selectSource(CalendarSource.apple, accounts[apple]?.connection))` (reuses the select path, `:62-109`; it asks the OS via `connect` -> `AppleCalendarProvider.signIn`, `apple_calendar_provider.dart:70-77`, then `permissions.onAppResumed()` at `:94`). Suppress `calendarPickerNotSetUp` (`:175`, `notSetUp`) while `isNotAsked`. `settingsRowSemanticLabel`/default-row disabled note already work (`_DefaultCalendarRow`, `candidates.isNotEmpty` `:265`). `_selectSource` returns early while `_connecting != null`, so a repeat "Allow" tap is a no-op. No OS prompt fires by itself: nothing in the fallback calls `connect`. |
| R11-R23 | `calendars_settings_page.dart:283-304` | change | OK | New "Accounts" `SettingsSectionLabel(settingsAccountsTitle)` (`widgets/settings_section_label.dart`), placed after the source radio group and before "Default for new events" (today the buttons come last, after "Choose calendars", `:283`). Hidden when empty. Start-aligned and 48 dp as built (`_DestructiveTextButton` `:493-531`). |
| R11-R24 | button widget | change | OK | `Text` already wraps; `ConstrainedBox(minHeight: minTapTarget)` grows. Test at 320 dp / 2.0. |
| R11-R25 | `root_attention_provider.dart` | new | OK | `settings.leaveByReminders` (`settingsNotifierProvider`) and `permissionStatusNotifierProvider.select((s) => s.value?.notifications) == AppPermissionStatus.denied` (same read as `reminders_settings_page.dart:102-103`). `notDetermined` and loading give no value. |
| R11-R26 | `ui/setting_row.dart` | change | OK | Glyph `AppIcons.warning` (verify the glyph exists in `theme/app_icons.dart`; if not, add through `AppIcons`), `AppSizes.iconSm`, `AppSpacing.xs`, `ExcludeSemantics`, color `palette.warning`. |
| R11-R27 | `calendars_settings_page.dart`, `ui/app_radio_row.dart`, `ui/app_radio_row.dart` `AppChoiceRowBase` | change | NEEDS NEW COMPONENT | `AppRadioRow`/`AppChoiceRowBase` have **no** `focusNode` parameter (`app_radio_row.dart:13-37,139-157`), although `AppPressable` supports one (`app_pressable.dart:26,104`, as `AppButton.focusNode` does). Add `focusNode` to both and pass it down. Page owns `Map<CalendarSource, FocusNode>` in `State`, disposed in `dispose`. After the flow: `WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) nodes[source]!.requestFocus(); })`. |
| R11-R29 | page + `A11yAnnouncer.announce(context, msg, afterRoutePop: false)` (`ui/a11y_announcer.dart:20-`) | change | OK | Announcement needs a live `BuildContext` (`View.of`, `Directionality.of`, `:25-27`). If the page was popped mid-flight there is no context: use `rootNavigatorKey.currentContext` (`app/app_router.dart`) as the fallback, or skip; the spec says it still fires, so the controller must outlive the page (`keepAlive`-style hand-written `NotifierProvider`, not auto-dispose). |
| R11-R30 | page | change | OK | Order: Manage (iOS) then `removable` buttons in `CalendarSource.values` order. Currently Disconnect first (`:285-303`). |
| R11-R31 | sheet + `calendar_fallback.dart` | new | OK | Compute `disconnectFallback(...)` when the sheet opens (`_removeAccount` before `showRemove...`) and again at confirm. Fallback body iff result is non-null. |
| R11-R33 | page | change | OK | `showManage = iOS && !isRestricted && !isNotAsked` (Apple `fullAccess`, or denied/writeOnly while Apple is not active). `isRestricted`/`isNotAsked` today only mean "active source is Apple"; per R11-R33 a denied Apple that is not active still shows Manage: compute the permission state separately from `activeSource == apple`. Section shown iff `showManage || removable.isNotEmpty`. |

### 1.1 CONFLICT C1: row semantics shape
Spec R11-R12 ("one button 'title, value'") and section 9 line 201 ("Reminders, Notifications off") match the built node: `_RootRow` sets `Semantics(label: settingsRowSemanticLabel(title, value), excludeSemantics: true)` (`settings_page.dart:122-140`), tests assert strings like "Navigation, Driving" (`test/features/settings/settings_v2_a11y_test.dart:179-211`). a11y.md section 2 specifies `label` = title and `value` = value as separate properties. Both read the same on VoiceOver but the semantics-tree tests differ. Recommendation: keep the built merged label (A11Y-SET-1, fewer changes) and drop `a11y.md` test hook 1 "value" wording. Needs the PM or a11y-designer to pick one before test-designer plans.

### 1.2 CONFLICT C2: `settingsSourceDisconnected`
spec 9 lists it as "changed"; `lib/l10n/app_en.arb` has no such key (grep: none). It is new, with `settingsSourceDisconnectedFallback`. No behavior impact.

## 2. Settings root (option C)

### 2.1 Remove the previews
`lib/features/settings/settings_page.dart`: delete `value:` on Navigation (`:41`), Groups (`:62`), Assisted Care (`:70-73`), Appearance (`:80`), the `groupsCount` watch (`:24-26`), `schemeName` (`:29-34`) and the `app_settings.dart` import if unused after. `settings_page.dart` remains a `ConsumerWidget`; it then watches only the new attention provider.

### 2.2 Attention values
New hand-written `Provider<RootAttention>` in `features/settings/providers/root_attention_provider.dart` (hand-written like `calendar_access_provider.dart:1-8`, because `calendarAccountsProvider` is hand-written for the drift_flutter/riverpod_generator reason in `build.yaml`). Shape: `enum CalendarAttention { needsSignIn, notConnected, checking }` and `({CalendarAttention? calendars, bool remindersNotificationsOff})`; use `select` so the root rebuilds only on change. Providers it reads:

| Need | Provider | Source |
|---|---|---|
| active source | `settingsNotifierProvider.select((s) => s.activeSource)` | `providers/settings_notifier.dart` |
| connection | `calendarAccountsProvider` -> `AccountStatus.connection` | `calendar_accounts.dart:44-47`, `accounts/models/account_status.dart` |
| Apple access | `permissionStatusNotifierProvider.select((s) => s.value?.calendar)` | `providers/permission_status_provider.dart:47-48` |
| reminders on | `settingsNotifierProvider.select((s) => s.leaveByReminders)` | |
| notifications denied | `permissionStatusNotifierProvider.select((s) => s.value?.notifications)` | `permission_status_provider.dart:23` |

**Does the notification permission refresh on resume? Yes.** `lib/main.dart:118-127` (`didChangeAppLifecycleState` -> `permissionStatusNotifierProvider.notifier.onAppResumed()`, S-R37) and `lib/app/reminder_coordinator.dart:70-73` both call it; `onAppResumed` calls `_service.onAppResumed()` then `_refresh()` (`permission_status_provider.dart:104-107`), so the root row's value disappears or appears when the user returns from iOS Settings without leaving the page. A request through the Reminders page also refreshes (`:94-98`). Calendar accounts refresh on resume too through `_refreshCalendars` -> `restoreAll` (`main.dart:128-`), but only for restorable states (see R11-R1 note).

`_RootRow` (`settings_page.dart:106-141`) gains `attention: bool` and passes it to `SettingRow`.

### 2.3 Row cards, 32 dp tile
`lib/ui/setting_row.dart`: see R11-R8. New API: `SettingRow({..., String? value, bool attention = false, bool card = true})`. `attention` selects `AppTextStyles.attentionValue`, `palette.warning`, and prepends the glyph. Without `attention`, `AppTextStyles.rowValue` + `palette.mutedForeground` (replaces the inline `TextStyle` at `setting_row.dart:35-38`).

### 2.4 R11-R11 fit test (measuring approach)
`LayoutBuilder` placed **inside** the `Expanded` text area (`setting_row.dart:86`). In the row the siblings are tile (32), 12 gap, 4 gap and chevron (20), so `constraints.maxWidth` there is already the spec's "text area" (361 - 32 - 32 - 12 - 20 - 4 = 261 on a 393 phone; the card's 1 dp border is part of the card, so build the padding inside the border and the number stays exact). Measure with `TextPainter(text: TextSpan(text:, style:), textDirection: Directionality.of(context), textScaler: MediaQuery.textScalerOf(context), maxLines: 1)..layout()`, read `.width` (single line, unbounded), and `dispose()` it. `titleWidth + AppSpacing.md + valueWidth <= maxWidth` where `valueWidth = (attention ? AppSizes.iconSm + AppSpacing.xs : 0) + textWidth`, and `MediaQuery.textScalerOf(context).scale(1) < _stackScale (1.3)`. Re-evaluated on every layout, so width, scale, font and locale all feed it. A `LayoutBuilder` is safe here because the row has no intrinsic-size parents in the pages (`Column`/`ListView`); the place editor `_RowCard` sheet is also a plain column. Tests use the Ahem font (`settings_v2_harness.dart` header): assert `inline <=> measured fit` using the same `TextPainter` with the harness font, never a literal result. Stacked layout: `Column(start)` with `AppSpacing.xs` between title and a `Row(glyph, gap, Text)`.

### 2.5 Glyph and chevron 20 dp
No change in code: `AppSizes.iconMd = 20` (`theme/app_sizes.dart:46`) already drives the tile glyph and chevron. Figma only (FIGMA CHANGE below).

### 2.6 Semantics
Tile: already excluded. Chevron: already excluded. Warning glyph: `ExcludeSemantics`. "Checking…" gets no live region and no "warning" wording (a11y A11Y-R11-4): plain value text in the row label.

## 3. Tokens

| Item | Where | Change |
|---|---|---|
| Dark badge values | `lib/theme/app_palette.dart`, four dark blocks (`earthDark` `:231-262` and the Forest, Coast, Dusk dark blocks at `:313-`, same seven lines each) | `badgeBlue #4182B2`, `badgeAmber #B76815`, `badgeRed #D05347`, `badgeGreen #498958`, `badgePink #C15982`, `badgeIndigo #6A77C1`, `badgeSlate #707D8C` (tokens.md 2.1). Light blocks and `badgeBlueLight` unchanged. Other users of these badges (About, place editor, Assisted Care) get the lifted tile in dark. Update `test/theme/app_palette_v2_test.dart` (asserts the old values, and "badges identical across modes" if it exists). |
| Attention color | `palette.warning` | exists, all 8 palettes (`app_palette.dart:88,201,242,283,324`); no change |
| Row surface / outline | `palette.surface`, `palette.border` | exist |
| Text roles | `lib/theme/app_theme.dart` `AppTextStyles` (`:28-62`) | add `rowValue(AppPalette)` 15/400/h1.2 and `attentionValue(AppPalette)` 15/500/h1.2 (color supplied by caller, as `rowTitle` takes a palette); add `height: 1.2` to `rowTitle` and `buttonLabel`, `height: 1.0` to `sectionLabel`. Uses: `rowTitle` and `buttonLabel`/`sectionLabel` appear in 24 places in `lib/`; the height change affects every goldens/layout test with those styles (section 7). |
| Row title 600 | `rowTitle` | already w600 |
| Groups tile | `settings_page.dart:68` | `palette.badgeGreen`: confirmed |

## 4. Calendars Disconnect

### 4.1 Visibility
R11-R13 above. `connecting` includes startup restore and interactive sign-in (`calendar_accounts.dart:77-86`, `:277-284`).

### 4.2 Busy state, guard, deadline
Controller `CalendarDisconnectController` (hand-written `NotifierProvider<..., Set<CalendarSource>>`, not auto-dispose): `Future<DisconnectOutcome?> run(CalendarSource)`: return null if `source` already busy; add to state; compute fallback; `await accounts.disconnect(source)` (15 s deadline lives in the data layer, N1); apply `setActiveSource(fallback)` if non-null; remove from state; return `DisconnectOutcome(source, appliedFallback?)`. The page announces "Disconnecting {source}" on confirm (before `run`), then after `run`: post-frame focus, then the finished announcement. The sheet pop precedes both.

### 4.3 Local clear and ignore remote failure (R11-R18, R11-R19)
`calendar_accounts.dart:354-364` becomes: `await _call(provider.signOut).timeout(15 s)` caught (`TimeoutException` and `Err` both ignored); `_forget(source)` (`:388-397`, `drift_calendar_sync_repository.dart` `forgetSource` bumps its generation so in-flight refreshes cannot repopulate); set `signedOut`. The page stops showing `calendarDisconnectFailed` (`calendars_settings_page.dart:122-132`), that block and the `connected/needsReauth` re-check are deleted. Existing tests that assert the old behavior: `test/data/calendars/accounts/calendar_accounts_test.dart:416-461` (Err keeps state) and `test/features/settings/calendar_picker_account_test.dart:236-250` (error toast).

### 4.4 Can a pending interactive sign-in be cancelled? No (with the current SDK calls)
- Google: `GoogleSignIn.instance.authenticate(scopeHint:)` (`google_auth.dart:~126`) returns a future with no cancel handle; `google_sign_in` offers no abort for an in-flight `authenticate`.
- Microsoft: `pca.acquireToken(scopes:, prompt: Prompt.selectAccount)` via `msal_auth` (`msal_client.dart:225-227`) has no cancel either.
- The OS sign-in sheet stays on screen until the user closes it; the app cannot dismiss it. (An interactive sign-in is modal, so in practice the user reaches Disconnect during `connecting` mostly in the **startup restore** case, which is already cancelable: `disconnect` bumps the epoch, `_restore`'s `superseded()` drops the late answer, `calendar_accounts.dart:127-133,353`.)

**Fallback (ignore the late result), in `calendar_accounts.dart`:**
1. In `_connect` capture `epoch = _epochOf(source)` before `await _call(provider.signIn)` (`:285`). `disconnect` already bumps the epoch (`:353`).
2. After the await, `if (_epochOf(source) != epoch)` the result is stale: do **not** `_set` or `_reconcileAccount`. If it was `Ok`, call `provider.signOut()` best effort so the plugin session does not survive (otherwise the next `restoreAll` finds a live session for a `signedOut` source and revives it, `:111-119`). Return `Err(cancelled)`.
3. `disconnect` must release the hung `connect` future: make `connect()` return a `Completer`-backed future that `disconnect` completes with `Err(cancelled)` and removes from `_connecting` (`:51-52,249-259`). Otherwise (a) `_restore` stays blocked by `_connecting.containsKey` (`:126`) and (b) the page's `_selectSource` await never returns and its local `_connecting` flag (`calendars_settings_page.dart:47,66,76`) blocks every row tap.
4. Row spinner: `_SourceRow.connecting` (`:254`) is page-local; clearing it follows from (3).

Not verified on device (no `integration_test/`): behavior of Google's and MSAL's late `Ok` after the session is dropped.

### 4.5 integration-verifier: **yes**
Run it in release check mode on the data-layer subtask (S1). This is auth-adjacent: it changes sign-out semantics, token clearing and the sign-in cancel path. It does not change scopes, client ids, bundle IDs or OAuth registration, so the plan template is not required; `google-apis` and `microsoft-graph` skills apply to api-integrator. Checklist: no secret added; local session cleared on every `signOut` path; stale sign-in result discarded and the plugin session dropped; no new scope.

### 4.6 Fallback and sheet
R11-R21, R11-R31 above. The fallback target is known when the sheet opens: the page calls `disconnectFallback(...)` with `ref.read(calendarAccountsProvider)` and passes `fallbackName` to the sheet (`l10n.calendarSourceShortLabel(fallback)`), then recomputes at confirm (the controller does it; the announcement names the applied one).

### 4.7 Focus, announcements
R11-R27, R11-R29 above. "Disconnecting {source}" on confirm: `settingsDisconnectingSource` with the trailing `…` removed: the arb has the ellipsis in the string; strip a trailing U+2026 in the page or add a second key without it (builder's call; a second key avoids string surgery, but a11y.md specifies one key, so strip).

### 4.8 Apple not-asked banner, Manage
R11-R22/R11-R32/R11-R33 above. Allow = `_selectSource(CalendarSource.apple, ...)`.

## 5. Strings (`lib/l10n/app_en.arb`, one subtask only; regenerate `lib/l10n/app_localizations*.dart`)

New (each with an `@key` description; placeholders typed `String`):

| Key | Copy | Placeholders |
|---|---|---|
| `settingsAccountsTitle` | `Accounts` | none |
| `settingsDisconnectingSource` | `Disconnecting {source}…` | `source` |
| `settingsSourceDisconnected` | `{source} disconnected` | `source` (new, see C2) |
| `settingsSourceDisconnectedFallback` | `{source} disconnected. {fallback} is now your calendar source.` | `source`, `fallback` |
| `settingsRemindersValueNotificationsOff` | `Notifications off` | none |
| `calendarDisconnectConfirmBodyFallback` | `Events from this account will be removed from NavigateMyDay. Nothing is deleted from your calendar. {fallback} will become your calendar source.` | `fallback` (place next to `calendarDisconnectConfirmBody`, `app_en.arb:1041`) |

Reused unchanged (all exist): `calendarDisconnectConfirmTitle` (`{provider}`), `calendarDisconnect`, `calendarDisconnectConfirmBody`, `calendarPickerNotAllowed`, `calendarPickerAllow` (these four have no readers in `lib/` today), `settingsDisconnectSource`, `settingsManageInIosSettings`, `settingsCalendarAccessRestricted`, `calendarPickerFixAccess`, `settingsAccountNeedsSignIn`, `settingsAccountNotConnected`, `settingsAccountChecking`, `settingsAccountConnected`, `settingsRowSemanticLabel`, `calendarPickerNotSetUp`, `calendarSourceShortLabel` mapping.

Now unused after R11 (removal is the builder's call; removing needs the generated files regenerated): `settingsRemoveAccountTitle`, `settingsRemoveAccountBody`, `settingsRemoveAccountConfirm` (single reader: the old sheet), `settingsRemindersValueOn`, `settingsGroupsCount`, `settingsValueOn` (readers: `settings_page.dart` only), `calendarDisconnectFailed` (reader: `calendars_settings_page.dart:131` only). `settingsValueOff` (readers: `settings_page.dart:50,73` only) becomes unused too; `travelModeLabel` stays (also used in `features/directions/start_directions_flow.dart:230`); `calendarPickerPermission*` stay as they are (used by `calendarPermissionLabel`, `app_settings.dart:36-46`). Recommendation: remove only the six dead preview/remove keys, leave the rest.

Also add one `CHANGELOG.md` entry under `## [Unreleased]` (Hard rule: user-visible changes): Settings rows as cards with attention values; Calendars "Accounts" with Disconnect that no longer fails; fallback source.

## 6. Build split proposal

All subtasks `Commit: yes`. Shared file `lib/l10n/app_en.arb` appears in S3 only. Generated files follow their source.

| ID | Agent | Files (about 3 or fewer) | Depends on | Notes |
|---|---|---|---|---|
| S1 | api-integrator (+ integration-verifier release check after) | `lib/data/calendars/accounts/calendar_accounts.dart`, `lib/data/calendars/microsoft/microsoft_calendar_provider.dart`, `lib/data/calendars/google/google_auth.dart`; tests `test/data/calendars/accounts/calendar_accounts_test.dart` (+ `test/support/calendar_test_overrides.dart` fake if it overrides `disconnect`) | none | N1, N2: deadline provider, always-local-clear, stale-sign-in guard, completer-backed `connect`. Plan template not required (no scope/config). |
| S2 | feature-builder (haiku, token values) | `lib/theme/app_palette.dart`, `lib/theme/app_theme.dart`; tests `test/theme/app_palette_v2_test.dart` | none | dark badges, `rowValue`, `attentionValue`, heights. Parallel with S1, S3. |
| S3 | feature-builder (haiku, copy) | `lib/l10n/app_en.arb` + regenerated `app_localizations*.dart`, `CHANGELOG.md` | none | six new keys; remove six dead keys. Parallel with S1, S2. |
| S4 | component-builder | `lib/ui/setting_row.dart`, `lib/ui/app_radio_row.dart`, `lib/features/places/widgets/place_editor_sheet.dart` (two `card: false`); tests `test/ui/rows_cards_test.dart` (`:925-1050`), `test/ui/goldens_surfaces_test.dart`, goldens `test/ui/goldens/rows_*`, `surfaces_*` (Linux) | S2 | card, fit test, `attention`/`card` params, warning glyph + semantics, `focusNode` on `AppRadioRow`/`AppChoiceRowBase`. |
| S5 | component-builder | `lib/features/settings/widgets/disconnect_account_button.dart` (new), `lib/features/settings/widgets/remove_calendar_account_sheet.dart` (rename to `disconnect_calendar_account_sheet.dart`, new `fallbackName` param) | S3 (strings) | busy button, stable key, semantics. Parallel with S4, S6. |
| S6 | logic-builder | `lib/features/settings/providers/root_attention_provider.dart` (new), `lib/features/settings/providers/calendar_disconnect_controller.dart` (new), `lib/features/settings/models/calendar_fallback.dart` (new); tests `test/features/settings/` (fallback matrix of R11-R21 edge cases, attention mapping) | S1 | pure fallback function, busy guard, outcome type. |
| S7a | wiring-builder | `lib/features/settings/settings_page.dart` | S4, S6 | previews out, attention in. Tiny. |
| S7b | feature-builder (sonnet: the page is 533 lines and does state, banners, focus, announcements; beyond wiring-builder's "mapping only") | `lib/features/settings/pages/calendars_settings_page.dart` | S4, S5, S6, S3 | Accounts section and order, not-asked banner, R11-R33, focus nodes, announcements, drop the error toast. Parallel with S7a (different files). |
| S8 | test-designer then test-writer | `test/features/settings/settings_r11_rules_test.dart` (new, `R11-R<n>: ...`), update `settings_ui_test.dart`, `settings_v2_a11y_test.dart`, `settings_v2_rules_test.dart`, `calendar_picker_account_test.dart`, `test/ui/rows_a11y_test.dart` | S7a, S7b | one test per rule; removed rules' tests deleted. |
| S9 | tester, code-reviewer, qa-reviewer, integration-verifier, final-reviewer | n/a | S8 | goldens regenerate on Linux only (CI). |

Waves: **(S1 ∥ S2 ∥ S3)** then **(S4 ∥ S5 ∥ S6)** then **(S7a ∥ S7b)** then S8, S9.

## 7. Risks (tests and goldens likely to break)

- Values removed from the root: `test/features/settings/settings_ui_test.dart:293-298,351-355` ("Driving", "On, 10 min", "No groups", "Off", "Earth"); `settings_v2_a11y_test.dart:179-211` (labels "Navigation, Driving", ...) and `:1025` (`'On, 10 min'` rect); the V-SET-2 rules in `settings_v2_rules_test.dart` (51 `V-SET` references, check the value-preview ones).
- Remove sheet and failure path: `calendar_picker_account_test.dart:188-250` ("Remove calendar account?", "Remove", failed-disconnect toast); `calendar_accounts_test.dart:416-461`.
- `SettingRow` card and text-height changes: `test/ui/rows_cards_test.dart:925-1050` (exact heights `:1014,1024`), goldens `rows_{light,dark}_{1.0,1.3}.png`, `surfaces_*`, plus any golden with `rowTitle`, `buttonLabel` or `sectionLabel` (`buttons_*`, `controls_*`, `home_header_*`); regenerate on Linux only (macOS skips them). `test/app/settings_routes_test.dart`, `home_page_test.dart`, `assisted_care_*_test.dart` touch the settings pages or `SettingRow`: re-run.
- Place editor double card (`place_editor_sheet.dart:674,881`) unless `card: false`; `test/features/places/` row tests may check geometry.
- Dark badge values: `test/theme/app_palette_v2_test.dart` and any test that asserts badge equality across modes.
- Fake accounts in `test/support/calendar_test_overrides.dart` and `test/features/settings/support/settings_v2_harness.dart` subclass `CalendarAccounts` (they expose `disconnectCalls`, `disconnectResult`): a changed `disconnect` contract or a new cancel hook must be mirrored there.
- A `LayoutBuilder` in `SettingRow` breaks any caller that asks it for intrinsic sizes (none found in `lib/`); the place editor sheet and `Column`/`ListView` pages are fine.
- Hand-written providers (S6) must not be added to `build.yaml` generators; the accounts provider imports `drift_flutter` indirectly.
- Not verified on device: late `Ok` after a dropped sign-in; VoiceOver focus after the button leaves the tree; Apple access revoked while connected.

## 8. Notes for the PM (no decision needed)

- The fallback never prefers a connected Apple over a connected Microsoft (spec order Google, Microsoft, then platform default); the work order wording "first a connected account in source order" would include Apple. The spec wins; it is DECIDED (R11-R21).
- Interactive sign-in cancel is best effort only (section 4.4). The OS sign-in sheet cannot be closed from the app; the user can still see it after the row reads "Not connected".

## 9. FIGMA CHANGE (bridge notes; apply with the pending canvas-designer work order)

FIGMA CHANGE: 188:9270 (`calendars/default`) bridge note (locked `notes/bridge` group): "Route `/home/settings/calendars` (`calendars_settings_page.dart`). Source rows from `calendarAccountsProvider`; Accounts section order: Manage (iOS, per R11-R33), then Disconnect per `removable`. Feasibility: OK."
FIGMA CHANGE: 188:9428 (`calendars/busy`) bridge note: "Busy button = new `DisconnectAccountButton` (not `AppButton`; semantics enabled:false). Data: `CalendarDisconnectController`; deadline 15 s in `CalendarAccounts.disconnect` (NEEDS API CHANGE N1, api-integrator)."
FIGMA CHANGE: 188:9349 (`calendars/connecting`) bridge note: "Disconnect while `connecting`: pending interactive sign-in cannot be cancelled by the SDK; the late result is ignored (N1). Feasibility: NEEDS API CHANGE."
FIGMA CHANGE: `calendars/after-apple-not-asked` and `calendars/after-apple-restricted` bridge note: "Banners from `permissionStatusNotifierProvider.calendar` (`notDetermined` -> Allow, `denied`/`writeOnly` -> Fix access). `Allow` reuses `_selectSource(apple)`. OK."
FIGMA CHANGE: 188:8848, 192:9731, 188:9874 bridge note: "Attention values from new `root_attention_provider.dart`; notification status refreshes on resume (`main.dart:118-127`). OK."
FIGMA CHANGE: 121:272 bridge note and Code Connect later: "`SettingRow(card, attention)` in `lib/ui/setting_row.dart`; glyph and chevron already 20 dp in code (`AppSizes.iconMd`); the Figma 18 dp is a Figma-only fix (spec section 8)."

## Blockers before build

1. **C1 row semantics shape** (merged label vs label + value): PM or a11y-designer picks one; blocks S8 test planning, not S4.
2. **N1 and N2** (S1, api-integrator, plus integration-verifier release check) must land before S6 and S7b can be verified end to end; S6's pure functions and S4, S5 can start earlier.
3. Figma items in section 9 and the earlier lists are not build blockers; Code Connect drafts follow after the build.
