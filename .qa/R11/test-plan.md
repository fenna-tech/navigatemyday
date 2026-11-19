Slice: R11 (work order R11-11)   Base: main (HEAD b6c2610)   Budget: ~45 new   Planned: 30 new here + 11 owned by R11-12 = 41

Decisions applied: C1 = a11y.md semantics (label = title, value = separate `value`); C2 = `settingsSourceDisconnected` is a new key; a pending interactive sign-in is not cancelled, its late result is ignored and `connect()` completes with `Err(cancelled)`.
Rule IDs live: R11-R1, R11-R7 … R11-R33 (28). R2–R6 are removed: delete their tests, never `skip:`.

## 0. Contract items (builders must match these names; tests use them)

Named in feasibility/spec (fixed):
- `ValueKey('disconnect-<source>')`, `<source>` = `CalendarSource.name` (`disconnect-google`, `disconnect-microsoft`); same widget identity idle and busy.
- `calendarDisconnectTimeoutProvider` (`Provider<Duration>`, default 15 s, `lib/data/calendars/accounts/calendar_accounts.dart`).
- `calendarDisconnectControllerProvider` (hand-written `NotifierProvider<…, Set<CalendarSource>>`, not auto-dispose); `.notifier.run(CalendarSource)` returns `Future<DisconnectOutcome?>` (null when already busy); `DisconnectOutcome` fields `source`, `appliedFallback` (`CalendarSource?`).
- `disconnectFallback({required source, required activeSource, required accounts, required platform})` returning `CalendarSource?` (`features/settings/models/calendar_fallback.dart`).
- `rootAttentionProvider` yielding `({CalendarAttention? calendars, bool remindersNotificationsOff})`; `enum CalendarAttention { needsSignIn, notConnected, checking }` (`features/settings/providers/root_attention_provider.dart`).
- `SettingRow({String? value, bool attention = false, bool card = true})`; `AppRadioRow`/`AppChoiceRowBase` gain `focusNode`.
- l10n keys: `settingsSourceDisconnected` (new), `settingsSourceDisconnectedFallback(fallback)`, `settingsRemindersValueNotificationsOff`, `settingsDisconnectingSource(source)`, `settingsAccountsTitle`, `calendarDisconnectConfirmTitle`, `calendarDisconnect`, `calendarDisconnectConfirmBody`, `calendarDisconnectConfirmBodyFallback`, `calendarPickerNotAllowed`, `calendarPickerAllow`, `settingsCalendarAccessRestricted`, `calendarPickerFixAccess`. Tests read copy through `AppLocalizations`, never literals (except where a11y.md quotes "Disconnecting Google").

Left open by feasibility; **named here, builders must match** (QUESTION-free: these are test hooks, not behavior):
1. `ValueKey('source-row-<source>')` on each source `AppRadioRow` on the Calendars page (`source-row-google|microsoft|apple`). Focus is asserted as: `primaryFocus` context has this key as an ancestor.
2. `ValueKey('manage-ios-settings')` on the "Manage in iOS Settings" button.
3. `ValueKey('setting-row-attention-glyph')` on the warning glyph inside `SettingRow` (`AppIcon` is not `IconData`, so `byIcon` is unusable).
4. `ValueKey('setting-row-card')` on the card `DecoratedBox`/`Container` of `SettingRow` (for fill, border, radius reads).
5. The Allow action in the not-asked banner is found by `calendarPickerAllow` text inside `AppBanner`; the Calendars root row by `find.widgetWithText(SettingRow, 'Calendars')`. No new keys.
6. The disconnect controller and `DisconnectOutcome` live in `lib/features/settings/providers/calendar_disconnect_controller.dart` (barrel not needed).
7. `FakeCalendarAccounts.disconnect` (test/support) is updated by S8 to mirror the new contract: always sets `signedOut`, then returns `disconnectResult`; add `Completer<void>? disconnectGate` (awaited before returning) so a test can hold the busy state. Pending sign-in reuses the existing `connectGate`; disconnect while `connecting` must complete the hung `connect` with `Err(cancelled)` (fake mirrors N1).

## 1. Doubles and setup

- App/page level: `SettingsV2Harness` (`test/features/settings/support/settings_v2_harness.dart`) with `accounts:` map, `FakePermissionService` (`lib/data/fakes/`), `FakeSettingsRepository`, `FakeGroupsRepository`, `ToastController`; `fxCalendar` -> `FakeCalendarAccounts` (`test/support/calendar_test_overrides.dart`: `disconnectCalls`, `disconnectResult`, `connectGate`, `setConnection`, `setStatus`); `settingsTest`/`withHarness`, `nodesLabelled`/`semanticsNodesLabelled`, `isButtonNode`/`isEnabledNode`. Platform via `settingsTest(platform:)` (iOS default; Android for the Android rows).
- Announcements: `AnnouncementLog` (`test/ui/support/semantics_probe.dart`); call `A11yAnnouncer.reset()` in setUp (1 s de-dup); assert `assertive == false`.
- Unit (R17/R18, fallback, attention): `ProviderContainer` + `dedupeOverrides`, `noProviderRetry`; real `CalendarAccounts` with `FakeCalendarProvider` (`lib/data/fakes/fake_calendar_provider.dart`, `signOutResult`, `signOutCalls`, `signInGate`) and `FakeCalendarCache`, as in `calendar_accounts_test.dart` `_Setup`. A hanging sign-out uses a test-local `class _HangingSignOut extends FakeCalendarProvider` overriding `signOut` to `Completer().future` (no new fake API).
- Deadline: `calendarDisconnectTimeoutProvider.overrideWithValue(const Duration(milliseconds: 50))` in the R17 test, plus `fakeAsync`/`tester.pump(Duration)` for the 15 s default check (owned by R11-12 D4). Never wait 15 s real time. The page-level R19 timeout case uses the same override plus a real `CalendarAccounts` override when needed; otherwise `FakeCalendarAccounts.disconnectGate` never completing is NOT a timeout test (do not use it as one).
- No mocktail. No real clock.

## 2. Rule tests: `test/features/settings/settings_r11_rules_test.dart`

Names `R11-R<n>: <rule>`. Merged tests are named with all IDs (`R11-R8/R9/R10: …`). PARAM = one table-driven test.

| ID | Level | Target | Covers | Risk | Given | When | Then | Data/doubles |
|---|---|---|---|---|---|---|---|---|
| R11-R1 | widget, PARAM:attention | root `SettingsPage`, `rootAttentionProvider` | R1 | wrong status mapped; connected shows a value; Apple stale state | iOS, active=Google: needsReauth / connecting / signedOut / notConfigured / denied / unavailable / connected; active=Apple with permission full / denied / notDetermined; Android with active=Apple (effective = platformDefault Google); offline-restored connected; connecting -> connected | pump root, then `setConnection` | needsReauth: "Needs sign-in" + glyph; connecting: "Checking…" no glyph; other non-connected: "Not connected" + glyph; connected / Apple full: no value; connecting->connected removes the value | harness `accounts`, `permissions` |
| R11-R7 | widget, PARAM:novalue | root rows | R7 | a removed preview resurfaces | Navigation, Groups (0 and 2 groups), Assisted Care on/off, Appearance each scheme, About; leaveByReminders on | pump root | those five rows have no value text and `value` semantics empty; the strings "Driving", "On, 10 min", "No groups", "Off", "Earth" are absent | `fxDemoSettings().copyWith`, `h.addGroup` |
| R11-R8/R9/R10 | widget | `SettingRow` via root + Calendars page | R8, R9, R10 | missing card; tile on page bg; chevron not trailing / not mirrored; double card in place editor | root at 393 dp, LTR then RTL | read `setting-row-card`, tile, chevron rects | card fill `palette.surface`, hairline border `palette.border`, radius `AppRadius.md`, height >= `AppSizes.rowSetting`, 8 dp gap, no `Divider`; whole card is the single tap target; tile 32 dp, radius `AppRadius.sm`, glyph 20, 12 dp gap, drawn inside the card rect; chevron right edge at card trailing inset, mirrored in RTL, with and without value; the two `SettingRow`s on Calendars are cards | `settingsTest`, `Directionality` via harness locale |
| R11-R11 | widget, PARAM:fit | `SettingRow` in root, Reminders and Calendars rows | R11 | value wraps beside the title; ellipsis; overflow; inline test uses literals | width 393 / 320 x scale 1.0 / 1.3 / 2.0 / 3.0; Reminders "Notifications off" (attention, glyph), Calendars "Not connected", Default row value; long title forcing stack | pump | inline iff `scale < 1.3` and `TextPainter` measured `title + 12 + value(+glyph 20+4)` <= text area (computed with the harness font, never a literal); else stacked under title, leading-aligned; never ellipsis (`Text.overflow` not ellipsis, rect not clipped), no `takeException`; 393/1.0 "Notifications off" inline, 320/1.0 stacked | harness `size`, `textScale` (`kSmallPhone`) |
| R11-R12/R26 | widget | `SettingRow` semantics, glyph | R12, R26 (C1: label + value separate) | merged label shape; glyph read by VoiceOver; wrong size/gap; no mirror | rows: no value, needsReauth, not connected, connecting, Reminders denied | `nodesLabelled(tester,'Calendars')`, `getSemanticsData` | one button node per row, `label == title`, `value == visible value` (empty when none), no `hint`; tile, glyph, chevron absent from the tree; node text has no glyph text; glyph present for every attention value except "Checking…"; glyph `AppSizes.iconSm`, 4 dp (`AppSpacing.xs`) before text; RTL mirrors with the text | `semantics probe` helpers |
| R11-R13 | widget, PARAM:visibility | Calendars page | R13 | button shown for a not-connected source; missing while connecting; shown for Apple | Google and Microsoft each in connected / needsReauth / connecting / signedOut / notConfigured / unavailable; Apple connected | pump Calendars | `disconnect-<source>` present for connected, needsReauth, connecting; absent for signedOut, notConfigured, unavailable; never for Apple | harness `accounts` |
| R11-R14 | widget | disconnect sheet | R14 | old Remove sheet; dismiss performs disconnect | Google connected; tap `disconnect-google` | tap Cancel; open again, tap scrim, back; open, tap "Disconnect"; connecting variant | title "Disconnect Google?", confirm `calendarDisconnect`; Cancel/scrim/back: `disconnectCalls` empty, no state change; confirm: one call; `settingsRemoveAccount*` text never rendered; same sheet while connecting | `FakeCalendarAccounts` |
| R11-R15/R28 | widget | `DisconnectAccountButton`, controller guard | R15, R28 | double tap runs two disconnects; button identity changes and drops focus; busy still enabled; label has ellipsis in semantics | Google + Microsoft connected; `disconnectGate` held | confirm; read node; tap Disconnect Google again; tap Microsoft | spinner + "Disconnecting Google…" visible; semantics label "Disconnecting Google" (no U+2026), `isEnabled == false`; same `Key`/element before and after; height >= 48; second tap opens no sheet, `disconnectCalls` length 1; controller `run` called twice synchronously returns null the second time; Microsoft button stays active; announcement "Disconnecting Google" exactly once, polite | `AnnouncementLog`, `disconnectGate` |
| R11-R16 | widget | Calendars page + fake accounts | R16 | row spinner never stops; late result revives source; row taps stay blocked | Google `connecting` (`connectGate` held) | confirm Disconnect; then complete the gate with Ok | spinner gone, row reads "Not connected", button gone; late Ok does not make it connected; the page accepts a row tap afterward (local connecting flag cleared) | `connectGate`, fake mirrors N1 (contract item 7) |
| R11-R17 | unit | real `CalendarAccounts.disconnect` | R17 | no deadline; hangs forever | provider `_HangingSignOut`; deadline override 50 ms | `disconnect(google)` | completes (not hung) within the override; result Ok; state `signedOut` (thin trace test; full matrix is R11-12 D3/D4) | real accounts, `FakeCalendarCache` |
| R11-R18 | unit | real `CalendarAccounts.disconnect` | R18 | tokens/cache survive a failed remote | seeded cache for Google and Microsoft; provider signOut Ok / Err / hang | `disconnect(google)` | Google cache and sync state empty in all three; Microsoft untouched; `eventsProvider` shows none of its events | PARAM:remote-outcome |
| R11-R19 | widget, PARAM:remote-outcome | Calendars page | R19 | error toast/banner after remote failure | Google connected; `disconnectResult` Ok / `Err(offline)` / `Err(storage)` | confirm | no toast (`h.toasts.current == null`), no `calendarDisconnectFailed` text, no banner; row "Not connected"; the existing failed-disconnect toast tests are removed (section 4) | `FakeCalendarAccounts` mirrored contract |
| R11-R20 | widget | Calendars page | R20 | stale button; wrong row text | Google connected | confirm and settle | no `disconnect-google`; Google row reads "Not connected"; other buttons remain in order | harness |
| R11-R21 | unit, PARAM:fallback | `disconnectFallback` | R21 | wrong fallback order; Apple outranks Microsoft; `needsReauth` used | table: iOS Google active + Microsoft connected -> Microsoft; iOS Microsoft active + Google connected -> Google; iOS Google-only -> Apple; Android Google-only -> null (stays Google); Android Microsoft active + Google needsReauth -> Google (platform default, since no account is connected; needsReauth is never picked as a connected fallback); iOS Google active + Microsoft `connecting` + none connected -> Apple; disconnected source not active -> null; iOS Microsoft active, Google needsReauth, Apple connected -> Apple (platform default, since Google not connected) | call the pure function | expected `CalendarSource?` per row; plus page-level: after confirm `settingsNotifierProvider.activeSource` equals the applied fallback and the root Calendars value follows R1 | pure inputs; one page case for the setter call |
| R11-R22 | widget | Calendars page after fallback to Apple | R22 | OS prompt fires by itself | iOS, Google active, only Google connected, Apple `notDetermined` | confirm Disconnect | `FakePermissionService` request count 0 and no `connect(apple)` in `FakeCalendarAccounts.connectCalls`; tapping "Allow" then calls `connect(apple)` once; root row "Not connected" + glyph | `FakePermissionService`, `FakeCalendarAccounts` |
| R11-R23/R30 | widget, PARAM:order | Calendars page | R23, R30 | missing header; wrong order; centered buttons; section shown when empty | iOS full access + both connected; iOS Google only; Android both; Android none connected; iOS Manage hidden + no Disconnect | pump | "Accounts" header (sentence case, `header` flag) appears once above the buttons; order Manage, Disconnect Google, Disconnect Microsoft by vertical order and by semantics traversal; Android no Manage; a not-connected source has no button and the rest keep order; buttons' leading edge == header leading edge, height >= 48; section absent when nothing to show | `verticalOrder` helper |
| R11-R24 | widget, PARAM:scale | Calendars buttons | R24 | clipped or truncated labels at large scale | 320 dp x scales 1.0, 1.3, 2.0, 3.0; "Manage in iOS Settings", busy "Disconnecting Microsoft…" | pump | no overflow, labels wrap (rect height grows), >= 48 dp, no ellipsis; at scale >= 2.0 `rowTitle`/`rowValue`/`attentionValue`/`buttonLabel` line height is 1.4, below 2.0 it is 1.2 (type.md §9) | `kSmallPhone`, `textScale` |
| R11-R25 | widget, PARAM:reminders | root Reminders row | R25 | value when off or not asked; stays after resume | leaveByReminders {on, off} x notifications {denied, allowed, notDetermined, loading}; then flip denied->allowed and call `onAppResumed` | pump | "Notifications off" + glyph only for on+denied; none otherwise; value disappears after resume; tap opens `/home/settings/reminders` | `FakePermissionService` |
| R11-R27 | widget | focus after disconnect | R27 | focus drops to page top; depends on the removed button; exception after pop | Google active, connected | confirm and settle; case 2: pop the page while `disconnectGate` is held, then release | `primaryFocus` is inside `source-row-google` (also when it was the active source, not Apple row); case 2 no focus request, `tester.takeException()` null | `disconnectGate`, `source-row-*` keys |
| R11-R29 | widget, PARAM:announce | page + controller | R29 | wrong, both, or assertive announcement | iOS Google active + Microsoft connected; iOS Google-only; Android Google-only; Android Microsoft active + Google connected; Google not active; each with remote Ok / Err / timeout | confirm | exactly one finish announcement after "Disconnecting …": `settingsSourceDisconnectedFallback` naming the applied source (Microsoft; Apple; Google), else `settingsSourceDisconnected`; never both; `assertive == false`; identical text across Ok/Err/timeout; Apple-without-access case followed by the banner in the tree | `AnnouncementLog`, `A11yAnnouncer.reset()` |
| R11-R31 | widget, PARAM:sheetbody | disconnect sheet | R31 | wrong body; stale fallback at confirm | iOS: Google active + Microsoft connected (fallback body naming Microsoft); Google not active (plain); Android Google-only (plain); connecting + active (fallback); fallback changes between open and confirm (Microsoft signs out meanwhile) | open sheet; confirm | body `calendarDisconnectConfirmBodyFallback(fallback)` iff fallback non-null, else `calendarDisconnectConfirmBody`; title and confirm identical in both; announcement names the **applied** fallback | `setConnection` while sheet open |
| R11-R32 | widget, PARAM:apple | Calendars page | R32 | wrong banner; `NotSetUp` copy; prompt fires | Apple active: notDetermined / denied / writeOnly / full; Apple not active + denied | pump | notDetermined: `calendarPickerNotAllowed` + `calendarPickerAllow` (>= 48 dp, name "Allow", same call as selecting Apple), not `calendarPickerNotSetUp`; denied/writeOnly: `settingsCalendarAccessRestricted` + `calendarPickerFixAccess`; full: Apple row "Connected", no banner, root no value; never a banner when Apple not active; Apple row "Not connected"; Default for new events disabled with note; zero OS prompts before a tap | `FakePermissionService` |
| R11-R33 | widget, PARAM:manage | Calendars page, iOS | R33 | redundant Manage; section visible empty | Apple active: restricted / not asked / full; Apple not active: denied / full; Google-only after fallback to restricted or not-asked Apple | pump | `manage-ios-settings` absent from tree for restricted and not-asked; present for full, and for denied/writeOnly when Apple is not active; Accounts header absent when Manage and all Disconnect are hidden | harness |

Rule coverage check: R1, R7, R8-R10, R11, R12+R26, R13, R14, R15+R28, R16, R17, R18, R19, R20, R21, R22, R23+R30, R24, R25, R27, R29, R31, R32, R33 = 28 live rules covered by 24 test blocks (R27 has 2 cases). PARAM tables are one test each.

Case count (this file): 25 test cases (24 blocks, R27 two cases, R17/R18 thin).

## 3. Cases in other files (new)

| ID | Level | File | Target | Risk | Then |
|---|---|---|---|---|---|
| U1 | widget | `test/ui/rows_cards_test.dart` | `SettingRow(card: false)` | place editor double border | no `setting-row-card` border/fill; still 56 dp min height, tap target intact |
| U2 | widget | `test/ui/rows_cards_test.dart` | `SettingRow(attention: true, value:)` vs default | wrong style/color | attention value uses `AppTextStyles.attentionValue` + `palette.warning` + glyph; default value `rowValue` + `mutedForeground`, no glyph |
| U3 | widget | `test/ui/rows_cards_test.dart` | `AppRadioRow(focusNode:)` | focus node ignored | `requestFocus()` focuses the row; ring draws only on keyboard focus (existing ring tests unchanged) |
| T1 | unit | `test/theme/app_theme_test.dart` | line-height function (type.md §9) | step at wrong scale | 1.2 at scale 1.0 and 1.3 (and 1.99), 1.4 at 2.0 and 3.0, `sectionLabel` 1.0 always; `rowValue` 15/400, `attentionValue` 15/500 |
| T2 | unit | `test/theme/app_palette_v2_test.dart` | new dark badge values | dark tile drift | earth/forest/coast/dusk dark `badgeBlue #4182B2`, `badgeAmber #B76815`, `badgeRed #D05347`, `badgeGreen #498958`, `badgePink #C15982`, `badgeIndigo #6A77C1`, `badgeSlate #707D8C`; light unchanged (this is the update of the existing dark palette maps, counted as one case) |

Total new, excluding R11-12: 25 + 5 = 30. Owned by R11-12: 11 more. Grand total 41, under the 45 budget.

## 4. Owned by R11-12 (api-integrator; listed so nothing is duplicated)

`test/data/calendars/accounts/calendar_accounts_test.dart` (+ Microsoft provider test file):
- D1 remote Ok: forgets tokens and cache, `signedOut`, returns Ok (rewrite of the existing "signs out, clears the cache and the account").
- D2 remote Err: still forgotten, `signedOut`, returns Ok.
- D3 remote timeout (shortened `calendarDisconnectTimeoutProvider`): forgotten, `signedOut`, Ok.
- D4 default deadline is 15 s and comes from the provider (override proves it; `fakeAsync`).
- D5 cache clear fails: `Err(storage)`, state still `signedOut` (keep existing test).
- D6 unavailable source: `Err(notConfigured)` (keep existing).
- D7 `restoreAll` after disconnect does not revive Google or Microsoft, including when remote sign-out failed.
- D8 Microsoft `signOut` clears the in-memory session on every path incl. non-`noAccount` `MsalError` (provider test).
- D9 late interactive `Ok` after disconnect: ignored (no `_set`, no reconcile), `provider.signOut()` called, `connect()` returns `Err(cancelled)`.
- D10 late `Err`/hang: `disconnect` completes the pending `connect()` with `Err(cancelled)` and clears `_connecting` so `restoreAll` is not blocked.
- D11 Google `signOut` throws: mapped to Err only after `_account` cleared; local forget still done.
Rule tests R11-R17/R11-R18 above are thin traces of D3/D4/D2; do not copy D-cases into the rules file beyond those.

## 5. Existing tests to update or delete

- `test/data/calendars/accounts/calendar_accounts_test.dart:416-461`: delete `'a failing sign-out changes nothing'` (:416-428, contract reversed; replaced by D2); update `'signs out, clears the cache and the account'` per D1; keep the storage-failure and `notConfigured` tests unchanged.
- `test/features/settings/settings_ui_test.dart`: update `'renders the seven root rows with their values'` (:272; drop value asserts :293-298); delete `'production starts with No groups'` (:351) and `'value follows the synced group count'` (:358) (group `SettingsPage Groups row (G-R36, V-SET-2)` goes if empty).
- `test/features/settings/settings_rules_test.dart:283` `'V-SET-2 / V-SET-12 (S-R20): the Groups row shows the group …'`: delete the `No groups` value assertion (:299), keep navigation if present, else delete.
- `test/features/settings/settings_v2_rules_test.dart`: `'V-SET-1: seven root rows in order …'` (:211): remove value-position asserts (`Driving` rects :228, :245); delete `'V-SET-2: row values are the travel mode, "On, <n> min" or "Off", …'` (:252; map :270-273); rewrite `'V-SET-9: "Disconnect Google/Microsoft" open the destructive Remove …'` (:758) to the new sheet or delete, since R11-R14 covers it (Remove sheet, failed toast :802-804); delete `'V-SET-9: a disconnect error shows the toast only when the account is …'` (:871); update `'V-SET-9: a Google or Microsoft account that needs sign-in still shows …'` (:911; replace `tapButton(tester,'Remove')` with "Disconnect").
- `test/features/settings/settings_v2_a11y_test.dart`: update `A11Y-SET-1` root test (:179-211; labels "Navigation, Driving", "Reminders, On, 10 min" become label + separate value per C1); update `'A11Y-SET-13: at 2.0 on 320 dp the root values move under the title …'` (:1015, `'On, 10 min'` rect :1025: use the Calendars or Reminders attention value instead, or drop the value part).
- `test/features/settings/calendar_picker_account_test.dart`: update `'V-SET-9: Disconnect asks first; Cancel keeps the account …'` (:187; new title "Disconnect Google?", `:198`, `:210`); update `'V-SET-9: confirming Remove calls disconnect …'` (:216; "Disconnect" confirm); delete `'V-SET-9: a failed Disconnect shows the error toast and keeps the account'` (:235-250); re-run `'V-SET-8: a source that needs sign-in …'` (:255; button still shows).
- `test/app/settings_routes_test.dart:273` (`'V-SET-12: the Groups row opens the hub …'`): drop `find.text('No groups')` assert.
- `test/ui/rows_cards_test.dart:925-1050` (`SettingRow (V-SET-1, Figma 121:272)` group): update exact-height tests (`'minimum height is AppSizes.rowSetting'` :1006, `'row without a value keeps its natural height …'` :1019 now includes the card border), `'value is end-aligned in the title row at 1.0'` (:997) and the scale tests (:962, :982) to the R11-R11 fit rule; keep `'one merged button node …'` (:934) renamed to label + value (C1); keep `'chevron mirrors under RTL'` (:1054).
- `test/ui/rows_a11y_test.dart`: update row semantics to label + value (C1), tile/glyph excluded.
- Goldens (Linux/CI only, never regenerate on macOS): `test/ui/goldens/rows_{light,dark}_{1.0,1.3}.png`, `surfaces_{light,dark}_{1.0,1.3}.png` (S4), plus any golden using `rowTitle`, `buttonLabel` or `sectionLabel` (`buttons_*`, `controls_*`, `home_header_*`; line height at 1.0/1.3 stays identical so only row/surface goldens should change).
- `test/theme/app_palette_v2_test.dart`: update the four dark maps (`_earthDark` :53 and forest/coast/dusk dark maps) for the dark badge palette; check `'shared roles are identical to every other palette'` (:360) and the onAccent contrast loop (:399) still hold with the new fills; re-run `test/theme/app_theme_test.dart` badge list.
- `test/support/calendar_test_overrides.dart` `FakeCalendarAccounts.disconnect` and `test/features/settings/support/settings_v2_harness.dart` accounts: mirror the new contract (contract item 7). Re-run `test/features/places/` row tests (place editor `card: false`), `test/app/home_page_test.dart`, `assisted_care_*_test.dart`.

## 6. Already covered

- Apple-without-access Default row disabled note: existing Calendars default-row tests in `settings_v2_rules_test.dart` (R11-R32 asserts it only once, via the banner case).
- 48 dp tap targets of existing rows: `rows_cards_test.dart` `'meets tap target guidelines'` (:1036).
- Startup-restore cancel through epoch: existing `calendar_accounts_test.dart` restore tests (D12, unchanged).
- Dark badge onAccent contrast: `app_palette_v2_test.dart:399`.

## 7. Not tested, why

- Real VoiceOver/TalkBack focus and OS sign-in sheet behavior (no `integration_test/`; UNVERIFIED, device smoke by Marcus).
- Late `Ok` from real Google/MSAL SDK after dismissal (fakes only; D9 covers the contract).
- Figma-only items (18 dp glyph, focus ring variants): not code.
- Pixel look of the card/tile: goldens on Linux CI only.
- R11-R14 "back button" at OS level beyond `Navigator.pop` via `tester.pageBack`.

## 8. Over budget

None.

## 9. Questions

None. (Contract items 1-7 in section 0 are named by this plan; builders must match them or tell test-writer.)
