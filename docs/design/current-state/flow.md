# Current State: Figma reproduction of the app today

STATUS: complete. 24 frames built and the prototype is wired with two flow starting points. Dark mode not done (optional).

Baseline before the redesign. Reproduced from code on `main` at 99b8b38 (2026-11-16). Not a design proposal.

- Figma file: https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay
- Page "Current State": node `70:2` (https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=70-2)
- Existing pages (`0:1`, `36:2`) and their components/variables are untouched.
- Frames: 393x852 (iPhone 15/16), light mode, with status bar and home indicator. 24 screen frames (Settings has an extra full-height copy).

## Prototype

| Flow | Start frame | Node | Prototype link |
|---|---|---|---|
| Next Up | `NextUp/main` | `78:92` | https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=78-92&starting-point-node-id=78-92 |
| Onboarding | `Onboarding/1 Welcome` | `77:131` | https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=77-131&starting-point-node-id=77-131 |

Both are registered as flow starting points on the page (`Next Up`, `Onboarding step 1`). 92 NAVIGATE interactions (instant, no transition; sheets are separate frames over a dimmed copy of the parent):

- Tab bars (Next Up, Next Up empty, Assisted Care with tab bar, Events list and empty, Places list, Settings main and full height) switch Next Up / Events / Places / Settings. A tab pointing at its own frame has no link.
- Next Up: hero and Later cards open the stop detail sheet; scrim or "Start directions" closes it. Empty state buttons go to Events and Places. Assisted Care gear opens Settings.
- Events: each row opens the detail sheet; Edit opens the editor; Close, scrim go back to the list; editor Cancel and scrim go back to detail, Save to the list.
- Places: each row opens the place editor; Cancel, Save and scrim return to the list.
- Settings (both main frames): Remind me, Calendar source, Shared groups, Appearance and Permission recovery preview rows open their frames; Replay onboarding goes to Onboarding step 1. Calendar picker and Appearance back chevrons return to Settings; Remind me options, Cancel and scrim, and the recovery sheet buttons and scrim return to Settings.
- Groups: hub back returns to Settings; the group row opens group detail; Members opens the invite sheet; invite close and scrim, and detail back, go back.
- Onboarding: Continue chains steps 1 to 4, Finish setup goes to Next Up; back chevrons go to the previous step; "Join a shared group" goes to the Groups hub.

## "Now" and demo data

- "Now" is Mon 2026-11-16, 9:00 AM (my choice; the demo seeds events relative to now). Status bar shows 9:00.
- Stops/events from `lib/data/fakes/sample_events.dart`: Dentist Appointment 9:45 - 10:30 AM (123 Main St, Suite 400), Care Team Check-in 11:00 - 11:30 AM (Oak Clinic, group event), Physical Therapy 1:00 - 2:00 PM (123 Main St, Boston). ETA 18 min driving (`FixedEtaEstimator`). US Holidays (all day, read-only) shown under Tomorrow to show day grouping and the read-only badge.
- Demo-flavor settings (`FakeSettingsRepository.demo`, `lib/data/fakes/fake_settings_repository.dart:29-45`): iOS, 12-hour time, Google is the active source (primary Primary, extra Family), onboarding done, assisted group = Family Care. Defaults from `AppSettings` (`lib/data/settings/models/app_settings.dart`): travel mode Driving, Apple Maps, leave-by alerts ON with 10 min lead, announce destination off, Assisted Care off, theme System, page bar off.
- Places from `sample_places.dart` (Home pinned, Gym with phrase, Downtown Pharmacy) plus the group place Oak Clinic from `sample_groups.dart`.

## Frames

Sections on the page, one row per feature. Links: `https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=<id with - instead of :>`.

| Row | Frame | Node | Purpose | Built from |
|---|---|---|---|---|
| Onboarding | Onboarding/1 Welcome | 77:131 | Welcome, 3 feature cards | `lib/features/onboarding/onboarding_flow.dart` |
| Onboarding | Onboarding/2 Calendar | 77:208 | Pick Apple/Google/Outlook (Apple selected) | same |
| Onboarding | Onboarding/3 Permissions | 77:283 | Location and leave-by alert toggles | same |
| Onboarding | Onboarding/4 Maps & mode | 77:363 | Maps app, travel mode, Assisted Care toggle | same |
| Next Up | NextUp/main | 78:92 | Hero next stop + Later today | `lib/features/home/home_page.dart`, `widgets/next_stop_hero_card.dart`, `widgets/later_today_stop_card.dart`, `lib/app/app_shell.dart` |
| Next Up | NextUp/stop detail sheet | 78:165 | Stop detail bottom sheet over dimmed main | `home_page.dart:74-172` |
| Next Up | NextUp/empty | 78:283 | "You're all clear for today" | `home_page.dart:296-388` |
| Assisted Care | AssistedCare/home (with tab bar) | 78:339 | Assisted Care home, `showPageBar` on | `lib/features/assisted_care/assisted_care_home_page.dart` |
| Assisted Care | AssistedCare/home (no tab bar) | 78:417 | Same, `showPageBar` off | same, `app_shell.dart:105-107` |
| Events | Events/list | 79:256 | Events grouped by day | `lib/features/events/events_page.dart`, `widgets/event_row_card.dart` |
| Events | Events/permission empty (Apple, not determined) | 79:346 | Calendar permission empty state | `widgets/permission_empty_state.dart` |
| Events | Events/event detail sheet | 79:400 | Detail sheet over dimmed list | `widgets/event_detail_sheet.dart` |
| Events | Events/event editor sheet | 79:559 | "Edit event" sheet over detail | `widgets/event_editor_sheet.dart` |
| Places | Places/list | 81:414 | Search, filters, sections, rows | `lib/features/places/places_page.dart`, `widgets/place_row_card.dart` |
| Places | Places/place editor sheet | 81:541 | "Edit place" sheet (Gym) | `widgets/place_editor_sheet.dart` |
| Settings | Settings/main | 82:501 | Settings, top of page | `lib/features/settings/settings_page.dart` |
| Settings | Settings/main (full height) | 82:668 | Same, full height | same |
| Settings | Settings/calendar picker (Google) | 82:835 | Source tabs, account, calendars | `calendar_picker_page.dart` |
| Settings | Settings/appearance | 82:909 | Theme + display | `appearance_page.dart` |
| Settings | Settings/remind me picker | 82:948 | Action sheet over dimmed Settings | `settings_page.dart:131-155` |
| Settings | Settings/notifications recovery sheet | 82:1141 | Recovery sheet (notifications kind) | `widgets/permission_recovery_sheet.dart` |
| Groups | Groups/hub | 83:741 | Shared groups + join card | `lib/features/groups/groups_hub_page.dart` |
| Groups | Groups/detail (events tab) | 83:810 | Group events | `group_detail_page.dart` |
| Groups | Groups/invite members sheet | 83:871 | Invite tab with QR and code | `widgets/group_invite_members_sheet.dart` |

Shared pieces live in the page's `Components` section (`70:3`): 69 `icon/*` components (vector glyphs traced from the exact `CupertinoIcons.ttf`, cupertino_icons 1.0.9), `StatusBar` (72:5), `HomeIndicator` (72:19), `TabBar` variant set (72:93). Tokens come from `lib/theme/app_palette.dart` (light), `app_spacing.dart`, `app_radius.dart`, `app_stroke.dart`, `app_theme.dart`; copy from `lib/l10n/app_en.arb`. Colors are plain fills (no Figma variables created, per the work order).

## Dev/demo-only controls included

The baseline is the demo build, so these are shown (they are hidden in prod): "Preview .writeOnly recovery" on onboarding step 2 (`onboarding_flow.dart`, `_showDebug`), "Permission recovery preview" row in Settings, "Grant Full Access (Preview)" button in the recovery sheet. Layers carry "(dev/demo only)" in their names where distinct.

## Appearance strings in the arb that the screen does not use

`lib/l10n/app_en.arb` defines `appearanceSectionContrastDensity`, `appearanceContrastLabel/Standard/High`, `appearanceDensityLabel/Comfortable/Compact`, `appearanceEmphasizePlacesTitle/Subtitle`, `appearanceSectionAppIcon`, `appearanceIconStandard/Monochrome/Founders`. `appearance_page.dart` only renders Theme and Display (24-hour time, Show page bar), so the frame has only those.

## Possible bugs seen while reproducing

1. Button labels render in the dark foreground colour instead of the intended colour. `Text(style: textTheme.X)` carries the theme text colour (`palette.foreground`, applied in `lib/theme/app_theme.dart` via `.apply(bodyColor, displayColor)`), which overrides the button's `foregroundColor`. Cases:
   - `lib/features/onboarding/onboarding_flow.dart:598`: `_PrimaryButton` label (Continue / Finish setup) is dark on `primaryFill` blue (intended white).
   - `lib/features/settings/widgets/permission_recovery_sheet.dart:248`: "Open iOS Settings" label dark on blue.
   - `lib/features/settings/widgets/permission_recovery_sheet.dart:272-275`: "Grant Full Access (Preview)" label dark (intended `primary`).
   - `lib/features/places/widgets/place_editor_sheet.dart:902` via `_HeaderButton` (calls at `:625` and `:652`): Cancel and Save both dark (intended mutedForeground and primary).
   I rendered these literally. Not verified on a device: confirm there.
2. Appearance page lacks the Contrast, Density, Emphasize places and App icon rows that the arb strings and onboarding copy imply (see above).
3. Events empty list copy ("No events scheduled", "Your upcoming appointments for the next 30 days...") and many Events/Groups labels are hard-coded English, not arb keys (`events_page.dart:265-274`, `event_row_card.dart:49,69`, `event_detail_sheet.dart:194-545`, `groups_hub_page.dart`, `group_detail_page.dart`).
4. Permission recovery step titles already contain "1.", "2.", "3." and the numbered badge repeats the number (`permission_recovery_sheet.dart` `_StepItem`).

## Uncertain (guesses and approximations)

- Font: Flutter on iOS uses SF Pro. SF Pro is listed in Figma but its text could not be measured in the plugin runtime (text collapsed to zero size), so Inter is used everywhere (slightly wider). Weights: 400 Regular, 500 Medium, 600 Semi Bold, 700 Bold, 800 Extra Bold. Letter-spacing is applied only where the code sets it. Tabular figures are not applied.
- Monospace (join code field and invite code): `fontFamily: 'monospace'` is rendered with Roboto Mono.
- Icons are the real CupertinoIcons glyphs; horizontal centring and vertical offset inside the box are approximate.
- Status bar glyphs (signal, wifi, battery) are simplified shapes; Dynamic Island, status bar (59 px) and home indicator (34 px) are not part of the app.
- Shadows: hero card shadow is primary at 25%, offset 0,4, blur 16; switch thumb and segmented thumb shadows are approximations of Cupertino. Hero gradient is `primaryFill` to 92% alpha, top-left to bottom-right.
- Cupertino switch off-track colour `#E9E9EA` and sliding segmented control background (`#E8E9EC` or border at 50%) are approximations of the system colours.
- Scrim is black at 54% (Flutter default barrier). The status bar is drawn above the scrim.
- iOS action sheet (Remind me picker) is approximated: fill `#F7F7F7` (the real one is translucent blur), title `#8A8A8E`, Cancel `#007AFF`. Option text uses the code's `titleSmall` (15) not the Cupertino default 20.
- Sheet heights hug content; the real sheets are capped (place editor 88%) and scroll.
- The QR code in the invite sheet is a decorative placeholder, not scannable.
- Events permission empty state shows the Apple "not determined" variant (title + Allow) although the demo source is Google; Google/Microsoft would show "Connect <provider>".
- US Holidays is shown under Tomorrow although `google_holidays` is not one of the demo's chosen calendars (included to show grouping and the Read-only badge).
- Assisted Care places show only "Oak Clinic" (the assisted group's shared place); the demo group has one place.
- Account label on the Calendar picker is "alex@fenna.tech" (from the sample calendars; the fake auth account label was not opened).
- Group role line "Owner · 3 members" and member count come from `sample_groups.dart`.
- Appearance and Calendar picker AppBar: surface fill with a 1 px bottom border; Groups hub/detail AppBars have no border (elevation 0).

## Not reproduced

- Dark mode (optional; not done).
- Screens/dialogs outside the list: travel mode, maps app and assisted group action sheets, create-group dialog, delete/leave confirmations, QR scan sheet, new-event/new-place editors, snackbars, offline notice, loading skeletons, error states, the "no results" and "no places" variants, Groups hub empty/sync-banner states, Group detail Places tab and Members tab of the invite sheet, Calendar picker Apple/Microsoft states, permission recovery for calendar kind and Android steps.
- Interactions inside sheets (scrolling, keyboard, typed input), pull-to-refresh, animations and transitions.
- Landscape and text-scale variants.

## Open work

- Optional dark-mode frames (Next Up, Events, Settings) were not built.
- Mid-run the Figma seat was briefly downgraded to View, so the work order was completed in two sessions; nothing was lost.

## Decision log

None. This is a reproduction; no decisions were taken.
