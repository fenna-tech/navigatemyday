# R11 Settings polish: context (app-bridge, 2026-11-19)

Code wins over docs. Figma viewed read-only (file `gCyRS7ViJOKR9IUwyQJWIt`).

## 1. Settings root as built

Page: `lib/features/settings/settings_page.dart` (`SettingsPage`, `ConsumerWidget`; `_RootRow` `:106-141` wraps `SettingRow` in one merged button node "title, value", `settingsRowSemanticLabel`). Frame: `SettingsScaffold` (`lib/features/settings/widgets/settings_scaffold.dart:33-52`): `Scaffold` background `palette.background`, `LargeTitleBar`, 16 dp side padding. Rows are 8 dp apart (`settings_page.dart:96`, `AppSpacing.sm`). **Rows have no card/surface fill and no divider**: each sits directly on `palette.background` (`lib/ui/setting_row.dart:74-102`, `AppPressable`, press overlay only).

Row widget: `lib/ui/setting_row.dart` (`SettingRow`, Figma `row/setting` `121:272`, min height `AppSizes.rowSetting` 56). Badge: `lib/ui/setting_badge.dart` (32 dp, `AppRadius.sm`, fill = `badgeColor`, glyph `palette.onAccent` (white), `AppSizes.iconMd` 20). Value stacks under the title at text scale >= 1.3 (`setting_row.dart:34`).

| # | Row | Icon (`AppIcons.`) | Tile color (palette role) | Value preview: source and string | l10n |
|---|---|---|---|---|---|
| 1 | Navigation | `navigation` | `badgeBlue` | `settings.defaultTravelMode` -> `travelModeLabel` (`lib/features/settings/models/app_settings.dart:18`): "Driving" / "Walking" / "Transit" / "Cycling" (`settingsTravelMode*`, `app_en.arb:587-599`). Note the Navigation page segmented control says Drive/Transit/Walk/Bike (V-SET-4) but the root uses the longer sheet-era labels | `settingsRowNavigation` |
| 2 | Reminders | `bell` | `badgeAmber` | `settings.leaveByReminders` ? `settingsRemindersValueOn(leaveByLeadMinutes)` = "On, 10 min" : `settingsValueOff` = "Off" | `settingsRowReminders` |
| 3 | Calendars | `calendar` | `badgeRed` | `settings.activeSource` -> `calendarSourceShortLabel` (`app_settings.dart:30`): "Apple" / "Google" / "Microsoft" (`calendarPickerSource*`, `app_en.arb:615-623`). Reads the **selected** source even if it is not connected or the user is on Android (page falls back only on the Calendars page, `calendars_settings_page.dart:166-168`; the root does not) | `settingsRowCalendars` |
| 4 | Groups | `groups` | `badgeGreen` | `groupsNotifierProvider.select(groups.length)` -> `settingsGroupsCount` ICU plural: "No groups" / "1 group" / "N groups". While groups are still loading or none joined it reads "No groups" (count of the in-memory list) | `settingsRowGroups` |
| 5 | Assisted Care | `assistedCare` | `badgePink` | `settings.assistedCareEnabled` ? `settingsValueOn` "On" : `settingsValueOff` "Off" | `settingsRowAssistedCare` |
| 6 | Appearance | `appearance` | `badgeIndigo` | `settings.colorScheme` -> `appearanceColorScheme{Earth,Forest,Coast,Dusk}` (`settings_page.dart:29-34`). Shows the scheme only, not light/dark | `settingsRowAppearance` |
| 7 | About & support | `info` | `badgeSlate` | none | `settingsRowAbout` |

Styles and tokens (all `AppPalette`, `lib/theme/app_palette.dart`; no literal colors in the row):
- Title: `AppTextStyles.rowTitle` (`lib/theme/app_theme.dart:50-54`): `AppFontSize.headline` (17), w600, `palette.foreground`.
- Value preview: inline `TextStyle(fontSize: AppFontSize.callout /*15*/, color: palette.mutedForeground)` (`setting_row.dart:35-38`), regular weight, no text-style token (not in `AppTextStyles`); end-aligned, `Flexible`.
- Chevron: `AppIcons.chevronForward.regular`, `AppSizes.iconMd`, `palette.mutedForeground` (`setting_row.dart:92-96`).
- Badge glyph: `palette.onAccent` = `0xFFFFFFFF` in all 8 palettes.

How they resolve (`app_palette.dart`; scheme chosen by `AppPalette.of(scheme, brightness)` `:172-184`):

| Scheme / mode | background | foreground | mutedForeground | muted on bg (measured) | foreground on bg |
|---|---|---|---|---|---|
| Earth light (`:188`) | `F6EFE6` | `2B2118` | `6A5848` | 5.93 | 13.8 |
| Earth dark (`:229`) | `1B1511` | `F4EBDF` | `B8A794` | 7.74 | 15.32 |
| Forest light | `F1F0E6` | `1F2A22` | `566258` | 5.59 | 12.99 |
| Forest dark | `111A15` | `EBF0E4` | `A5B3A5` | 8.11 | 15.32 |
| Coast light | `F3EFE6` | `1B2A30` | `506069` | 5.69 | 12.88 |
| Coast dark | `101A1E` | `E8F0F1` | `A3B4B8` | 8.23 | 15.28 |
| Dusk light | `F3EFEF` | `2A2229` | `62575F` | not measured | |
| Dusk dark | `19151B` | not read | `B5A9B8` | not measured | |

**Badge fills are theme-independent**: every `badge*` role has the same hex in all 4 schemes and both modes (`app_palette.dart:212-221` light, `:253-262` dark, identical in Forest/Coast/Dusk). Values: blue `2E6F9E`, amber `B3650F`, red `C0453A`, green `3F7F4F`, pink `B8507A`, indigo `5560A8`, slate `5F6B7A`. Measured: white glyph on fill 4.39 (amber) to 5.79 (indigo); fill against Earth dark bg `1B1511`: blue 3.34, amber 4.12, red 3.57, green 3.75, pink 3.84, indigo 3.12, slate 3.33; against Earth light bg: 3.85 to 5.08 (amber lowest).

Contrast suspects (facts, no design):
1. Seven saturated, light-luminance tiles with identical fills on a very dark brown background in dark mode, no row surface to hold them (`setting_row.dart` has no fill). Tile-to-background ratio is 3.1 to 4.1 (indigo lowest) in Earth dark; white glyph on amber is 4.39 (< 4.5 for the 20 dp glyph, non-text so 3:1 applies).
2. Value previews and chevron use one role, `mutedForeground`, at 15 pt regular. It measures 7.7:1 on Earth dark (passes AA/AAA numerically), so the "grey on dark" impression is hue/weight, not a failing ratio. It is a warm grey (`B8A794`) against the badge colors.
3. Light mode amber tile vs `F6EFE6` is 3.85 (above 3:1).
4. Previews that do not carry a value on light/dark: Appearance shows scheme only, so the row does not reflect Light/Dark/System.

## 2. Spec and Figma traceability

- `docs/design/v2/spec.md` section 6 (`:547-602`): root frame row `:555` (`132:879`, 1.3x `133:2965`; `row/setting` `121:272`; badge colors "`badge*` roles"). **V-SET-1** (`:582`) order, one button per row, >= 56 high, value right-aligned and under the title at >= 1.3. **V-SET-2** (`:583`) values: Navigation = default mode label; Reminders = "On, <n> min" / "Off"; Calendars = active source short label; Groups = ICU plural; Assisted Care = "On"/"Off"; Appearance = scheme name; About = none (source: "design, S-R20", i.e. no prior source). **V-SET-12** (`:593`) Groups opens the hub. S-R17 (seven grouped rows), S-R20 (Groups count), S-R22 (Appearance row shows scheme) in the table at `:622-627`.
- `docs/design/settings/spec.md`: not opened in full; V-SET rows above supersede its S-R rows ("changed"/"kept" table `:606-634`).
- A11y: `docs/design/v2/a11y.md:217` A11Y-SET-1 (row = one button "title, value"; badge and chevron excluded).
- Feasibility `docs/design/v2/feasibility.md:109` (St1).
- Figma `132:879` "settings/root/default" confirmed (393x852): `nav/large-title` + frame `groups` (16 dp inset, 8 dp top) with 7 `row/setting` instances (`132:909, 918, 927, 936, 945, 954, 963`, 361x56, 8 dp gaps), `tap:back` `132:972`. Row component set `121:272`. Matches the build structurally: no per-row surface in either. (I did not pull variable bindings; use `get_variable_defs` on `121:272` for the badge/muted bindings.)

## 3. Disconnect on iOS after B7

**Is the source list filtered on iOS?** No for Google/Microsoft. `CalendarSource.isAvailableOn` (`lib/data/calendars/models/calendar_source.dart:11-12`) excludes only Apple off-iOS; Google and Microsoft show on iOS (`calendars_settings_page.dart:163-165`). Whether a provider exists is decided by `calendarProvidersForFlavor` (`lib/data/calendars/calendar_providers_provider.dart:38-52`); an unconfigured one reads `notConfigured` (`calendar_accounts.dart:77-86`).

**Where the button shows**: `removable` = Google/Microsoft with connection in `{connected, needsReauth}` (`calendars_settings_page.dart:209-219`), rendered at `:283-291` as `_DestructiveTextButton` "Disconnect <Source>" (`settingsDisconnectSource`, `app_en.arb:2666`), regardless of which source is active.

| State of the account | Button | Why / file:line |
|---|---|---|
| `connected` (with or without `account`, e.g. offline restore) | Yes | `:215` |
| `needsReauth` (expired session, scope missing, **B7 15 s restore deadline**) | Yes | `:216`; deadline sets `needsReauth` + `TimeoutFailure`, keeps the account (`calendar_accounts.dart:139-153`). `restoreAll` retries that source silently on the next resume (`:117`), state stays `needsReauth` meanwhile |
| `connecting` (startup restore pending, <= 15 s) | **No** | not in set; row subtitle "Checking…" (`:337`); `_selectSource` returns early (`:66`). Transient after B7 |
| `connecting` (interactive sign-in running, `connect()` -> `_connect` `:277-285`) | **No, and no deadline** | `_connect` has no timeout (only restore does); a hung `signIn` keeps the source `connecting` and the button hidden until the plugin returns. Page-local `_connecting` (`:47`) also blocks taps |
| `signedOut` | No (nothing to remove) | `restore` returned null or failed offline with no cache (`:221-224`). A plugin session that exists but was mis-read cannot be cleared from the UI |
| `signedOut` after failed connect with admin consent (`ForbiddenFailure`, `admin_consent_required`) | No (no account) | `_afterConnectFailure` keeps `before.connection` (`:331`), banner `calendarAdminConsent` shows (`:180-185, 241-244`). If it arrives from a restore (`:206-216`) a Google/Microsoft source becomes `needsReauth` -> **Yes** |
| `notConfigured` / `unavailable` / `denied` (Apple) | No | by design; Apple has "Manage in iOS Settings" (`:292-303`) |

**Gaps (concrete):**
- G1: no Disconnect while `connecting` from an interactive sign-in that never returns (`calendar_accounts.dart:285`, no `.timeout`; `calendars_settings_page.dart:215-216`). The user cannot leave it except by killing the app. B7 covered restore only. PRODUCT DECISION if desired: deadline on `signIn`, or allow Disconnect while `connecting`.
- G2: no deadline on `disconnect` itself: `provider.signOut` (`:354`) -> Google `PluginGoogleAuth.signOut` calls `GoogleSignIn.instance.disconnect()` then `signOut()` (`google_auth.dart:189-200`; the revoke error is swallowed, a hang is not), Microsoft `_msal.signOut()` (`microsoft_calendar_provider.dart:136-147`). The page awaits with no progress state (`_removeAccount` `:119-121`): the sheet is gone and the button stays tappable, so a slow sign-out gives no feedback and allows repeat taps (second `disconnect` increments epoch again and calls `signOut` again; no in-flight guard unlike `connect`).
- G3: active source stays on the disconnected one: `disconnect` does not change `settings.activeSource` (`:357-360`; page reads it `:166`). Root row 3 then still says "Google" while the account reads "Not connected"; Events/Home gate on `connection == connected` (`lib/features/events/providers/events_provider.dart:385-386`). V-SET-9 says "the source shows Not connected", which holds; no spec rule on falling back to another source.
- G4: Microsoft disconnect failure other than `noAccount` returns `Err` and the source stays `connected`/`needsReauth` with the toast `calendarDisconnectFailed` (`calendars_settings_page.dart:122-132`); `needsReauth` after a failed sign-out is indistinguishable from "still broken". No retry affordance beyond tapping again. Microsoft `signOut` on iOS removes the account from the MSAL cache only (no server revoke); Google revokes the grant (best effort).
- No gap: platform filtering (Google/Microsoft visible on iOS); Apple has no in-app disconnect (by spec, `calendar_accounts.dart:342-344`).
- Not verified on device (no `integration_test/`); tests: `test/features/settings/settings_v2_rules_test.dart:785-798`, `calendar_picker_account_test.dart:206-244` (fake accounts only).

**End-to-end remove flow:**
1. Tap "Disconnect Google" -> `_removeAccount(source)` (`calendars_settings_page.dart:111`).
2. `showRemoveCalendarAccountSheet` (`lib/features/settings/widgets/remove_calendar_account_sheet.dart:10-21`) -> `SheetWithActions.show(kind: destructive)`: title "Remove calendar account?", body "Events from {source} will disappear from NavigateMyDay. Nothing is deleted from your calendar.", action "Remove" (`settingsRemoveAccountTitle/Body/Confirm`, `app_en.arb:2679-2690`). Cancel, scrim, swipe or back resolves false -> return.
3. `calendarAccountsProvider.notifier.disconnect(source)` (`calendar_accounts.dart:345-364`): bump epoch (a running restore can't revive it) -> `provider.signOut` (Google: revoke + sign out `google_auth.dart:189-200`; Microsoft: MSAL `signOut` + `_clearSession`) -> on `Err` nothing changes -> `_forget(source)` = `calendarSyncRepositoryProvider.forgetSource` (`drift_calendar_sync_repository.dart:75-85`: bumps generation so in-flight refresh/write can't repopulate, `cache.clearSource` removes events and sync state) -> state `signedOut`, no account.
4. Cache clear failure: source is still `signedOut`, returns `Err(storage)`; page shows no toast because the connection is no longer connected/needsReauth (`:123-132`). Stale events may remain in drift (not shown while not connected).
5. UI after: row subtitle "Not connected" (`settingsAccountNotConnected`), button disappears, catalog reloads by itself; Events/Home stream `watchEvents` of the cache (now empty).
- Cache owner marker: connecting a different account later forgets old events (`_reconcileAccount` `:412-427`); same account keeps them (not relevant after a clean disconnect because `clearSource` ran).

**Strings:** the sheet and the button use `settingsRemoveAccount*` and `settingsDisconnectSource` (`remove_calendar_account_sheet.dart:18-20`, `calendars_settings_page.dart:287`). Of the older `calendarDisconnect*` set (`app_en.arb:1028-1046`: `calendarDisconnect`, `calendarDisconnectConfirmTitle`, `...ConfirmBody`, `calendarDisconnectFailed`) only `calendarDisconnectFailed` is used in `lib/` (`calendars_settings_page.dart:131`); the other three have no readers (dead l10n keys from the pre-v2 picker).

## 4. Unknowns (PRODUCT DECISION)
- PD-1: previews, keep / drop / replace per row; Calendars preview reads the selected source even when not connected; Appearance preview is scheme only.
- PD-2: G1/G2: deadline or in-flight state for sign-in and disconnect; whether Disconnect should be reachable while `connecting`.
- PD-3: G3: after disconnecting the active source, keep it selected or fall back to another connected source.
