# Places: behaviour spec (extracted from live code, M6)

Source: `lib/features/places/**` (`models/place.dart`, `places_page.dart`, `widgets/place_row_card.dart`, `widgets/place_editor_sheet.dart`), its callers (`lib/app/app_shell.dart`, `lib/features/events/**`, `lib/features/assisted_care/assisted_care_home_page.dart`), and `test/features/places/places_page_test.dart`. Extracted 2026-11-15, branch `feature/places-migration`. Describes **today's** behaviour, then the M6 target. Rules marked `KNOWN BUG` or `PRODUCT DECISION` are not safe to build until resolved.

Abbreviations: `pl` = `lib/features/places/models/place.dart`, `pg` = `places_page.dart`, `row` = `widgets/place_row_card.dart`, `ed` = `widgets/place_editor_sheet.dart`, `shell` = `lib/app/app_shell.dart`, `evs` = `lib/features/events/widgets/event_editor_sheet.dart`, `ac` = `lib/features/assisted_care/assisted_care_home_page.dart`, `pt` = `test/features/places/places_page_test.dart`, `gm` = `lib/data/groups/models/group_models.dart`.

Conventions (project conventions): Riverpod 2 + codegen; freezed + json_serializable; repositories and interfaces in `lib/data/<domain>/` returning `Result<T, AppFailure>` (`lib/data/result.dart`, `lib/data/groups/app_failure.dart`); dio in `lib/data/http/`; fakes in `lib/data/fakes/` backed by `test/fixtures/`, wired only for `APP_FLAVOR=demo` and tests; tokens in `lib/theme/` (`docs/design/theme/spec.md`); strings in `lib/l10n/app_en.arb`; `intl` for dates; UTC storage. Generated provider files must not import Flutter widgets (`build.yaml`).

Decisions made before extraction (the task notes) are marked `DECIDED (M6 brief)`:
1. "Go" opens Apple Maps (iOS) / Google Maps (Android) with the place address and the default travel mode, through the M4 launcher (`lib/data/maps/`).
2. Saved places persist on device with `drift`; sample places only in the demo profile.
3. Place groups are the real Groups (`GroupPlace`, M3 repository); hidden when the user has no groups; hard-coded group strings removed.
4. Address autocomplete uses Google Places API (New) (Autocomplete + Place Details) through dio, keys `GOOGLE_PLACES_API_KEY_IOS` / `_ANDROID`, interface + fake for demo and tests; the build runs.

## 1. Summary and public surface

Places is tab 2 of `AppShell` (`shell:97-98`, bottom bar `shell:138-144`): header "Places" with a "+" button, a search field, four filter chips, and sections PINNED / MY PLACES / SHARED · <GROUP>. A row tap opens `PlaceEditorSheet`; "Go" is a SnackBar stub. All state is one in-memory `ChangeNotifier`, `PlacesController`, created in `AppShell.initState`, disposed, and passed by constructor to `PlacesPage`, `EventsPage` and `AssistedCareHomePage`. Nothing is persisted. The controller seeds four sample places in every build. Groups are two hard-coded strings unrelated to the real Groups feature (the Events editor hard-codes a third, "Family Care"; the Groups demo sample is "Family Care" too; `docs/design/groups/spec.md` G-R36).

| Symbol | Where | Used by |
|---|---|---|
| `PlaceCategory` {home, clinic, fitness, work, other} | `pl:4` | `row:20-33` icon, `ac:56-73` icon, `evs:789` |
| `PlaceFilter` {all, pinned, privateOnly, groups} + English `label` | `pl:7-25` | `pg:95-98,266-319` |
| `SavedPlace` (`id`, `name`, `address`, `isPinned`, `siriPhrase?`, `groupName?`, `category`; `isShared` = non-empty `groupName`) | `pl:28-93` | all below, plus `test/features/{events,home,places}` |
| `PlacesController` (`places`/`allPlaces`, `searchQuery`, `filter`, `pinnedPlaces`, `myPlaces`, `groupedPlaces`, `availableGroups`, `addPlace`, `updatePlace`, `deletePlace`, `moveToGroup`, `suggestAddresses`) | `pl:96-342` | `PlacesPage`, `PlaceEditorSheet`, `EventsPage` -> `EventDetailSheet` -> `EventEditorSheet`, `AssistedCareHomePage` |
| `PlacesPage(controller:)` | `pg:10-13` | `shell:98` |
| `PlaceRowCard(place:, onGo:, onTap:)` + static `iconForCategory` | `row:8-33` | `PlacesPage` (3 call sites) |
| `PlaceEditorSheet.show(context, controller:, existingPlace:)` | `ed:18-32` | `pg:26-32` |

Places is **not** in Groups' detail Places tab: that tab lists `GroupPlace` rows from `GroupsState.places[groupId]` with its own stub "Go" (`group_detail_page.dart`, Groups G-R21). The two lists share data (shared places) but not code.

Data available per place today: name, address (free text), pin flag, optional voice phrase, group name, category. **Not** available: coordinates, Google place id, phone, notes, opening hours, created/updated times, who created a shared place, per-place travel mode.

## 2. Behaviour rules

Status legend: `DECIDED (M6 brief)` = the decisions above; `DECIDED (current code)` = today's behaviour kept; `KNOWN BUG`; `PRODUCT DECISION` (each has a recommendation, see section 9). "Target" in a row describes the M6 behaviour; "Today" the legacy behaviour.

### 2.1 Sections, order, empty state

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| P-R1 | The list has up to three kinds of sections, in this order: **PINNED** (private places with `isPinned`), **MY PLACES** (private, not pinned), then one **SHARED · <GROUP NAME>** section per group that has at least one matching place | A section with no matching places is not rendered (no header). Shared places are never pinned (P-R23), so PINNED never holds a shared place | DECIDED (current code) |
| P-R2 | Within a section places sort by name, case-insensitive (`toLowerCase`, no locale collation). Shared sections sort by group name, case-insensitive | `List.sort` is not stable, so two places with the same name (ignoring case) have no defined order today (Events R3 has the same gap). Target: tiebreak by `createdAt` ascending, then `id`. Two groups with the same name are two sections (keyed by group id), tiebreak group id. Names that differ only in accents/case use plain code-unit order after lower-casing (`Éclair` after `Zoo`) | DECIDED (current code);recommendation accepted (Q1) |
| P-R3 | Section headers are the uppercase of the section name: `PINNED`, `MY PLACES`, `SHARED · <group name>` where the whole string is uppercased in the widget. Stored l10n text is sentence case (`Pinned`, `My places`, `Shared · {group}`) | The group name is user data and is uppercased too (`Family group` -> `FAMILY GROUP`). A long group name wraps, never truncates | DECIDED (current code); l10n per section 7 |
| P-R4 | The empty state replaces all sections when the three lists are all empty after search and filter: icon `map_pin_slash`, title `No places found`, body `Try a different filter or add a new place.` | Same copy whether the user has zero places, or has places but search/filter hide them. The header, search field and chips stay visible | DECIDED (current code);recommendation accepted (Q2) |
| P-R5 | The page scrolls as one `ListView` (header, search, chips, sections): padding 16 h / 12 v, section header top 16 / bottom 8 / start 4, 10 between rows | No pull-to-refresh, no pagination, no virtualization (`ListView(children:)`): fine for tens of places | DECIDED (current code) |
| P-R6 | State survives tab switches: `AppShell` keeps the page in an `IndexedStack`, so search text, filter and scroll position persist while the app runs. They are **not** persisted across launches | Search query lives in the controller; the filter in `pl:136`. Target: both stay UI state (a Riverpod notifier or local state), not stored in drift | DECIDED (current code) |

### 2.2 Search and filters

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| P-R7 | Search is live on every keystroke (no debounce, no submit). The query is trimmed and lower-cased; an empty query matches everything. A place matches when the query is a **substring** of its name, address, voice phrase, or group name | Substring, not prefix or token. No diacritic folding. A shared place matches on its group's name (target: the real group name from `GroupsState.groups`). A place with no group or phrase simply does not match on those fields | DECIDED (current code) |
| P-R8 | Filters: **All** (everything), **Pinned** (`isPinned`), **Private** (not shared), **Groups** (shared). Default All. Exactly one is active | Pinned therefore never shows shared places. The chip row scrolls horizontally with bouncing physics. Selected chip: filled `primaryFill`, bold; unselected: surface with border | DECIDED (current code) |
| P-R9 | Search and filter combine with AND, and both apply to every section | Searching while on `Groups` only searches shared places | DECIDED (current code) |
| P-R10 | The search field shows a clear button (x) only when it contains text; tapping it empties the field and the query | The field text is mirrored from the controller in `didUpdateWidget`; the clear button shows only because the controller's `notifyListeners` rebuilds the page on each keystroke. Target: keep the same visible behaviour with local state | DECIDED (current code) |
| P-R11 | The **Groups** chip is shown only when the user belongs to at least one group (`GroupsState.groups` not empty). With no groups there are no shared sections, no "Move to shared group" action, and no group strings anywhere on Places | Today the chip always shows and `availableGroups` is two hard-coded names. If the selected filter is Groups and the last group disappears (leave, delete, revoke via sync), the filter falls back to All | DECIDED (M6 brief);recommendation accepted (Q3) |

### 2.3 Row, "Go", and navigation

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| P-R12 | A row shows: category icon (16 pt, `primary`), name (1 line, ellipsis, 15 pt semibold), address (1 line, ellipsis, 13 pt muted), an optional voice-phrase pill (`mic` icon + the phrase in straight quotes, `"Take me to Gym"`, 12 pt), and a trailing "Go" pill. Icons: home `house`, clinic `heart`, fitness `flame`, work `briefcase`, other `map_pin_ellipse` | The phrase pill shows only for a non-empty phrase. Shared places have no category or phrase (`GroupPlace` has neither), so they render with the `other` icon and no pill (P-R41). The icon is decorative (not the only cue: the name is) | DECIDED (current code) |
| P-R13 | Tapping the row (anywhere except "Go") opens the editor for that place; tapping "Go" does not open the editor | Tapping a shared place opens the same editor (P-R35, P-R36) | DECIDED (current code) |
| P-R14 | "Go" opens directions to the place's address with the **default travel mode** (`SettingsController.defaultTravelMode`, default driving), through `MapsLauncher.openDirections(address:, mode:)` (`lib/data/maps/maps_launcher.dart`, `mapsLauncherProvider`): Apple Maps on iOS, Google Maps elsewhere; origin omitted (current location); auto-start follows the Settings switch (S-R48/S-R49, B11) (`docs/integrations/maps.md`). URL forms and platform behaviour are owned by `maps.md` / Home H-R23..H-R25 | Today: a floating SnackBar `Starting directions to <name>...` for 2 s, nothing opens. Places has no per-place mode override. The address text (not coordinates) is what is sent (Q10) | DECIDED (M6 brief) |
| P-R15 | If the launcher returns `false` (or the call fails) a floating SnackBar shows the shared failure copy `Couldn't open Maps. Try again or check that a maps app is installed.` and nothing else happens: no crash, no retry. Styling as Home H-R26 (2 s, floating, `foreground` background, `primaryForeground` text, radius token) | The SnackBar is shown on the page's `ScaffoldMessenger` (the page context, not a closed sheet's). Tapping "Go" again replaces the current SnackBar (`hideCurrentSnackBar`, `pg:16`) | DECIDED (M6 brief; copy reused from Home H-R26, key in section 7) |
| P-R16 | "Go" is disabled/hidden for a place whose address is blank after trim | Only possible for legacy rows or when P-R20 is not adopted. Today a blank address is stored as the literal `Custom address` (P-R20, KNOWN BUG), which "Go" would then search for | DECIDED (Q4) |
| P-R17 | The header "+" opens the editor in "Add place" mode | The "+" is a 44 pt circle with a white icon today (token and tap-target items in section 7) | DECIDED (current code) |

### 2.4 Editor sheet (add / edit)

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| P-R18 | The editor is a modal bottom sheet (`showModalBottomSheet`, scroll-controlled, transparent route background, top radius 20, height at most 88 % of the screen, bottom padding follows the keyboard inset; `ed:18-32,246-265`). Header: Cancel (muted), title `Add place` or `Edit place`, Save (bold, `primary`). Cancel and the pull-down/back dismiss discard every edit, with no confirmation | An existing place opens prefilled (name, address, pin, phrase). There is no draft restore | DECIDED (current code) |
| P-R19 | **Name is required.** On Save the name is trimmed; if empty, the sheet stays open and shows `Place name is required` with an error icon under the field. The error clears as soon as the user types a non-blank value | Whitespace-only counts as empty. Target adds a maximum of **120 characters** (the server's place-name limit for shared places, the server API place `name` 1-120): enforce on input (a `maxLength`) so a place can later be moved to a group | DECIDED (current code);recommendation accepted (Q5) |
| P-R20 | **Address handling on Save**: the address is trimmed. New place with a blank address is saved with the literal `Custom address`; editing a place and blanking the address silently keeps the old address | KNOWN BUG: the literal is user-visible, is searchable, is what "Go" sends to Maps, and is offered in Events' Saved places tab. Target: address required for private places too (1-400 characters, the shared-place server limit), error `Address is required` | KNOWN BUG;recommendation accepted (Q4) |
| P-R21 | The voice phrase field (mic icon, hint `Take me to ...`) is optional; trimmed; empty saves as `null` (`ed:118,125-126,134`; field `ed:585-622`) | The phrase is a **stored label only**: no Siri / App Intents / shortcut exists (`SettingsController.siriIntegrationEnabled` has no consumer;. It is searchable (P-R7) and shown on the row. No uniqueness check across places | DECIDED (current code);recommendation accepted (Q6) |
| P-R22 | The category is **not editable** in the editor: a new place is always `other`; an edit keeps the stored category | Only the samples carry categories (Home `home`, Gym `fitness`, Oak Clinic `clinic`), so for a real user every place shows the generic map-pin icon. Adding a picker or deriving from name is a design/product change | DECIDED (Q7) |
| P-R23 | "Pin to top" switch (default off for new places). Pinned places go to the PINNED section. A shared place cannot be pinned: the switch is disabled with the note `Shared group places cannot be pinned`; the model also forces `isPinned = false` when a place gets a group | Because shared places are not stored locally in the target (P-R39), the "force unpinned on move" is satisfied by deleting the private copy. No cap on the number of pinned places | DECIDED (current code) |
| P-R24 | Save on a new place creates it (new id, `isPinned` from the switch, no group) and closes the sheet; Save on an existing place updates name, address, pin and phrase in place (same id) and closes the sheet. The list updates immediately and re-sorts | `updatePlace` ignores an id that no longer exists (no error). Target ids: UUID v4 (today `place-<microseconds>`, `pl:272`) | DECIDED (current code) |
| P-R25 | **Delete place** is shown for an existing place. It deletes immediately and closes the sheet; **no confirmation and no undo** | For a shared place the delete removes it for every member of the group (P-R36). No bulk delete or swipe actions (the storyboard's swipe/menu actions do not exist) | DECIDED (current code);recommendation accepted (Q8) |
| P-R26 | The editor never blocks on duplicates: two places may share a name or an address | | DECIDED (current code) |

### 2.5 Address autocomplete

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| P-R27 | Suggestions appear below the address field after the trimmed text has **at least 2 characters**; fewer shows nothing. At most **4** suggestions are shown | The same 2-char / 4-result limits apply in the Events editor's Search tab (Events R41). Target: the 4-cap is a display cap over the provider's results | DECIDED (current code) |
| P-R28 | Visibility: suggestions are computed on focus and on every text change; they hide 150 ms after the address field loses focus (so a tap on a suggestion still registers) and when one is chosen | While the keyboard is open the sheet bottom padding shrinks the list area; the suggestion list is inside the scrolling form | DECIDED (current code) |
| P-R29 | Choosing a suggestion fills the address field with that suggestion's full text, hides the list and unfocuses the field | Today the pool is 12 hard-coded Boston-area addresses plus the saved places' own addresses, matched by substring, de-duplicated case-insensitively, saved addresses first. That is scaffolding (section 6), not a rule | DECIDED (current code) |
| P-R30 | Target source: `AddressSearch` (section 5) backed by **Google Places API (New)**: Autocomplete for the text, then Place Details for the chosen suggestion (formatted address, lat/lng, place id), via dio in `lib/data/http/` (a separate dio instance from the NMD one: no `X-Device-Id`, no group token, no idempotency key). Keys `GOOGLE_PLACES_API_KEY_IOS` / `GOOGLE_PLACES_API_KEY_ANDROID` (by platform) from `env/<name>.json` through `AppEnv`; the key is sent as a header, never in a URL or log | The unused `GOOGLE_MAPS_API_KEY` that once sat in `AppEnv` was removed in M15; it was never the same key (the owner named a new key). With no key configured (the platform key empty) the provider returns `NoAddressSearch`: no suggestions, manual entry only, no error shown. Endpoint shapes are in section 5 and must be verified by the build against current Google docs before build | DECIDED (M6 brief) |
| P-R31 | Requests are debounced (**300 ms** after the last keystroke), only the latest request counts (cancel the previous with a dio `CancelToken`; ignore out-of-order answers), and one autocomplete **session token** (UUID v4) is shared by the autocomplete calls and the one Place Details call that ends the session; a new token starts after a choice or when the sheet closes | Places API (New) bills per session when the token is used; omitting it bills each keystroke. The sheet disposing cancels in-flight calls (no `setState` after dispose; today `mounted` is checked, `ed:84`) | DECIDED (M6 brief: Autocomplete + Details); debounce value is the build's default, change only by team |
| P-R32 | On choosing a suggestion the address text is set immediately from the suggestion; Place Details is then fetched in the background to capture `lat`, `lng`, `googlePlaceId` and the **formatted address**, which replaces the text only if the user has not edited the field since the choice. If the user edits the address text after a choice, the captured `lat`/`lng`/`googlePlaceId` are discarded (they no longer describe the text) | A Details failure (offline, timeout, 4xx) keeps the chosen text with no coordinates and shows nothing blocking. Free text that was never chosen is saved with `lat = lng = googlePlaceId = null` | DECIDED (Q9) |
| P-R33 | Autocomplete failure (offline, timeout, 401/403 bad key, quota 429, 5xx, parse error) shows no suggestions and an inline, non-blocking muted line under the address field (`Couldn't load address suggestions. You can still type an address.`). Saving is never blocked by a suggestion failure. The failure is an `AppFailure` mapped in the repository; raw Google error text is never shown | An empty result list (no matches) shows nothing, no message | DECIDED (copy and inline line, Q9) |
| P-R34 | Stored coordinates are kept for later features (ETA, Maps by coordinate); in M6 "Go" and Events still use the address text (P-R14). A shared place's coordinates come from the server's geocode, not from this device (`GroupPlace.lat/lng`, `gm:232-235`) | | DECIDED (M6 brief: Details returns lat/lng); Maps by coordinate is Q10 |
| P-R59 | **Nearby first.** When the device position is known (location permission granted, services on, a fix within the usual timeout; read once when the Places or Events editor opens, never prompting), Autocomplete gets `locationBias` (a 50 km circle around it) and `origin` (the same point), the field mask adds `distanceMeters`, and suggestions are shown nearest first. Ties and entries without a distance keep Google's order, after those with one | No position (permission declined, location off, no fix yet, demo without the fake): no bias, no origin, Google's order, exactly as before. A bias, never a restriction: places farther away can still be found. An out-of-range position is ignored. Code: `searchOriginFrom`, `GooglePlacesAddressSearch.suggest(near:)`, `sortByDistance` | DECIDED (Marcus, 2026-12-16, MAR-159; replaces the "no location bias" part of Q9) |
| P-R60 | **Events: a picked suggestion becomes a findable address.** Choosing a provider suggestion in the Events editor sets the suggestion text at once, then fetches Place Details (same session token, Essentials fields) and, unless the user has typed or picked again since, replaces the text with `resolvedLocationText`: the formatted address, led by the suggestion's main text when that is a business or landmark name (`Pizza Pizza, 1150 Dundas St, London, ON N5W 3A7, Canada`); a street address is the formatted address alone | A Details failure keeps the suggestion text and shows nothing. Saved-place chips and saved-address suggestions are used as they are (no Details call). Events still store no coordinates or place id; the calendar keeps the text. Why: the suggestion text has no street number, so Maps could not find businesses picked this way | DECIDED (Marcus, 2026-12-16, MAR-159) |
| P-R61 | **Go by place id on Google Maps.** A private place chosen from suggestions hands its `googlePlaceId` to `MapsLauncher.openDirections` (Go, the Starting directions sheet, Siri place URLs). The Google Maps URL adds `destination_place_id`, so Google Maps opens that exact place; the address text stays as `destination` (Google's fallback). Apple Maps, the Android `geo:` fallback and the CarPlay `comgooglemaps://` URL get the address text only | Typed places and shared places have no Google place id and go by address as before. Coordinates are not sent to Apple Maps: they come from Google Places, whose terms don't allow using them with another map | DECIDED (Marcus, 2026-12-16, MAR-159; answers Q10 for Google Maps) |

### 2.6 Shared groups (real Groups)

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| P-R35 | Shared places = `GroupPlace` rows from `GroupsState.places[groupId]` for every group in `GroupsState.groups` (via `groupsNotifierProvider`, `lib/features/groups/providers/`; repository `lib/data/groups/groups_repository.dart`). They are **not** stored in drift and not copied locally. A shared place row is `{id, groupId, groupName, name, address, lat?, lng?}` | Shared places exist only after a Groups sync (group data is in memory only, G-R54): before the first sync, offline at cold start, or after a revoke, they are absent. Places shows private places immediately and adds shared sections when the state has them. A group removed by leave/delete/revoke removes its section (tombstones, `GroupsNotifier` draft `removeGroup`) | DECIDED (M6 brief) |
| P-R36 | Shared place permissions follow the group role (`GroupRole.canEdit`, `gm:25`): **owner and editor** can edit name/address and delete (server: "editor or owner", the server API:54-56`); **viewer** sees the row and can use "Go", but the editor opens read-only: fields disabled, no Save, no Delete, no Move | Today every user can edit and delete every shared place (no role concept, `pl:285-303`). A 403 from the server (role changed since the last sync) maps to `ForbiddenFailure` and shows `You don't have permission to change this place.`; the editor stays open | DECIDED (M6 brief: real Groups);recommendation accepted (Q11) |
| P-R37 | Editing a shared place changes only `name` and `address`, through `GroupsNotifier.updatePlace(groupId, placeId, name:, address:)` (`PATCH /groups/:id/places/:placeId`); the server re-geocodes. Delete uses `GroupsNotifier.deletePlace(groupId, placeId)`. The sheet shows a spinner/disabled Save while the call runs; on `Err` it stays open with the mapped message, on `Ok` it closes. Server limits: name 1-120, address 1-400 (the server API, `as:480-481`) | The "Pin to top" switch and the voice phrase field are not shown for a shared place (it has neither; there is no local overlay table). Today the switch is shown disabled with the note `Shared group places cannot be pinned`; that note is dropped when the switch is dropped | DECIDED (Q12: hide pin and phrase for shared places) |
| P-R38 | **Move to shared group** is shown only for an existing, private place when the user belongs to at least one group where `role.canEdit`. It opens a chooser sheet (title `Move to shared group`, Cancel, one 48 pt row per eligible group with a people icon, the group name, and a chevron; `ed:141-237`). Choosing a group uploads the place and removes the private copy: `GroupsNotifier.createPlace(groupId, id: <the place's UUID>, name:, address:)` and, only on `Ok`, `PlacesRepository.delete(id)`; then both sheets close | Today `moveToGroup` is **local only**: it sets `groupName` and `isPinned = false` on the same row, nothing is uploaded, contradicting the storyboard (the original Gemini storyboard said "uploads to group and deletes local private copy"; that document is in git history, summary in. Code wins: the target implements the storyboard. Reusing the place id as the client id makes a retry idempotent (the server replays by id/key; `docs/integrations/nmd-backend.md` section 2, row 12). If the upload succeeds and the local delete fails, the place would show twice until the next launch: retry the delete, and de-duplicate by id when merging lists | DECIDED (M6 brief: shared places = `GroupPlace`); what is lost on move and confirmation are DECIDEDs (Q12, Q13) |
| P-R39 | Phrase, pin and category exist only on private places. Moving to a group drops them (the server has no such fields). A moved place can never come back as a private place (no "make private" action exists, today or in M6) | Today the group link is a nullable `groupName` string on the same row; target: no group column in drift (section 4) | DECIDED (M6 brief) |
| P-R40 | Unsaved editor changes when the user picks "Move to shared group": the chooser closes the editor without saving, so a name or address typed in the same session is lost | KNOWN BUG (data loss). Target: the move uses the form's current name and address (what the user sees), and the private copy is deleted | KNOWN BUG;recommendation accepted (Q13) |
| P-R41 | A shared place has no category and no phrase: its icon is `other` (P-R12) and it never shows a phrase pill | | DECIDED (M6 brief) |
| P-R42 | Group names are never hard-coded on Places. The strings `Family group` and `Care Team` are removed; the demo samples take their group from `buildSampleGroups` (`lib/data/fakes/sample_groups.dart`, group `Family Care`, place `Oak Clinic`) | Events' editor still hard-codes a "Family Care" destination (`calendar_event.dart`, Events R40), outside M6 | DECIDED (M6 brief) |
| P-R43 | Shared-place sync: Places does not trigger a sync itself in M6 beyond what Groups does (G-R41: hub open, pull-to-refresh, after create/join). While `GroupsState.isSyncing && !hasSyncedOnce` no shared section is shown and nothing else changes; a `syncFailure` shows no banner on Places | the owner decided Groups sync triggers in M3; a Places-open or pull-to-refresh trigger is not decided | DECIDED (Q14) |

### 2.7 Persistence, loading and errors (drift)

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| P-R44 | Private saved places are stored on the device in a `drift` SQLite database (table `saved_places`, section 4), behind `PlacesRepository` (section 5). The database survives restarts, app updates and (platform backup rules permitting) reinstalls; it is **not** synced to any server or cloud in M6 | Uninstall removes it. Android auto-backup and iOS iCloud backup of the database file are platform defaults: no explicit decision (Q15). No encryption (addresses are personal data; `flutter_secure_storage` stays for tokens only) | DECIDED (M6 brief);recommendation accepted (Q15) |
| P-R45 | The page reads places from a stream (`PlacesRepository.watchAll`) so any write updates every consumer (Places, Events' Saved places tab, Assisted Care) without a manual refresh | The first emission is asynchronous: P-R46 | DECIDED (M6 brief) |
| P-R46 | Loading: until the first emission the page shows the header, search and chips with a short skeleton/progress placeholder in place of the sections; it never shows the "No places found" empty state while loading. Events' and Assisted Care's views of the places treat loading as an empty list (no spinner) | Typically < 100 ms on device; the state must exist so the empty state does not flash | DECIDED (Q16: skeleton vs nothing) |
| P-R47 | A failed write (`StorageFailure`) keeps the sheet open, re-enables Save, and shows the message inline in the sheet (a SnackBar would sit behind the modal; team 2026-11-15): `Couldn't save this place. Try again.` (delete: `Couldn't delete this place. Try again.`). Row-menu pin/delete failures (no sheet open) use a SnackBar. A failed read shows an inline error with a Retry button in place of the sections, plus `Couldn't load your places.` | The message never includes the raw exception (`AppFailure.debugMessage` is log-only). A corrupt database / migration failure is the same read failure; recovery (reset) is not offered in M6 | DECIDED (copy, Q16) |
| P-R48 | Ids are UUID v4 strings generated on the device (`lib/data/http/uuid_v4.dart`). `createdAt` and `updatedAt` are stored as UTC instants and set by the repository from `clockProvider`, never by the UI | Samples keep readable ids (`place-home`, ...) in fakes only | DECIDED (Dates hard rule) |
| P-R49 | A place that exists in drift and also appears as a `GroupPlace` with the same id (interrupted move, P-R38) is shown once, as the shared one | | DECIDED (follows P-R38) |

### 2.8 Events coupling (what Events must keep working)

Today Events consumes `PlacesController` in two places (`evs:365-367` suggestions, `evs:750-808` Saved places tab); `EventsPage` and `EventDetailSheet` only forward it. The location field has two tabs, **Search** and **Saved places**. Events R41 pins: the saved place fills the location and is selected; search suggests from 2 characters.

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| P-R50 | **Saved places tab** lists every saved place, private and shared, as a wrapped chip row: icon (`house_fill` for category `home`, else `map_pin_ellipse`), name; a chip is selected (primary soft fill, primary border) when the location text, trimmed, equals the place's address, trimmed; tapping a chip sets the location text to that place's **address** | Today order is insertion order of the list, not sorted; blank-address places still render a chip that would clear the field. Events must keep the same behaviour for the data it gets; ordering and blank addresses are a DECIDED (Q17) | DECIDED (current code); order/blank: DECIDED (Q17) |
| P-R51 | Events reads places through a provider, not a constructor-passed controller: `savedPlacesProvider` (name proposed) exposes `List<PlaceEntry>` (private + shared, section 4), `[]` while loading or on error. `EventsPage`, `EventDetailSheet`, `EventEditorSheet` lose their `placesController` parameter | Constructor call sites to change: `shell:97`, `events_page.dart`, `event_detail_sheet.dart`, `evs:19-23`. Tests that build `PlacesController()` must override the provider instead: `test/features/events/events_page_test.dart`, `events_rules_test.dart`, `event_utc_storage_test.dart`, `test/features/home/home_rules_test.dart`. Those tests rely on the **default sample places** (Home `742 Evergreen Ter`, Gym, Oak Clinic `450 Oak Ave`, `Address: 742 Evergreen Ter`): the fixture must provide the same four places and the same addresses, or the Events tests are re-pointed in the same change | DECIDED (M6 brief: samples move to fakes); test rewiring is part of the migration |
| P-R52 | **Search tab suggestions** (Events R41: 2-character minimum, at most 4, saved-place addresses first then others, de-duplicated case-insensitively) are produced by the same `AddressSearch` as the Places editor, not by `suggestAddresses`. Saved-place address matches (synchronous, local) are listed first, then provider suggestions, de-duplicated, capped at 4 | Today `suggestAddresses` is called inside `build` on every rebuild and the Boston pool is the "other" source. With the real provider the Events editor needs the same debounce, cancel and session handling as P-R31; choosing a suggestion in Events sets the location text (no coordinates stored on an event, Events has no such field); since MAR-159 the text is then replaced by the full address (P-R60) | DECIDED (Q18) |
| P-R53 | `PlacesController.suggestAddresses`, `availableGroups`, `addPlace`, `updatePlace`, `deletePlace`, `moveToGroup` and the sample list are deleted with the controller; Events must not depend on any of them after M6 | | DECIDED (M6 brief) |

### 2.9 Assisted Care coupling

Assisted Care shows "Quick places" from `PlacesController.places`: places that are shared **or** pinned, first 4, else the first 4 of all, as a 2-column grid of `_CarePlaceCard`s whose tap shows the SnackBar `Starting directions to <name>...`. Icons use the category and name heuristics (`ac:56-73`: category home or name contains `home` -> `house_fill`; clinic -> `bandage_fill`; fitness or `gym` -> `bolt_fill`; work -> `briefcase_fill`; else `map_pin_ellipse`). Assisted Care's own migration is M8; whether Quick places should be `assistedGroupId` shared places is an open question (not decided).

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| P-R54 | M6 makes the **minimal rewire**: `AssistedCareHomePage` reads `savedPlacesProvider` instead of `placesController` (constructor parameter removed, `shell:80,88`), keeps the selection rule (shared or pinned, first 4, else first 4 of all) and the icon logic, and now sees deterministic order (pinned/private A-Z, then shared, same as the Places page order) instead of insertion order | `test/features/assisted_care/assisted_care_home_test.dart` builds `PlacesController`-dependent pages (it also depends on Home's stops, Home spec H-R36): re-point with the places provider override | DECIDED (Q19) Superseded by M8: see assisted-care spec AC-R17..R21, AC-R25 |
| P-R55 | The Assisted Care place card tap stays a SnackBar stub in M6; it moves to `MapsLauncher` with the rest of Assisted Care in M8 | The stub text is a hard-coded English string outside M6 | DECIDED (Q19) Superseded by M8: see assisted-care spec AC-R17..R21, AC-R25 |

### 2.10 Profiles and sample data

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| P-R56 | Outside the demo profile the saved-places store starts **empty** and `AddressSearch` is the real Google client (or `NoAddressSearch` without a key, P-R30). The four sample places and the Boston address pool exist only as `FakePlacesRepository` / `FakeAddressSearch` in `lib/data/fakes/` (demo profile and tests) backed by `test/fixtures/places_fixtures.dart` | Today every build, including TestFlight, seeds Home / Gym / Oak Clinic / Downtown Pharmacy. Beta testers lose those samples on update: they were never persisted | DECIDED (M6 brief) |
| P-R57 | The demo profile seeds the same private samples and relies on `buildSampleGroups` for the shared "Oak Clinic" (group "Family Care") so Places and Groups agree | The sample `Oak Clinic` was `Family group` / `450 Oak Ave`; the Groups sample is `100 Medical Center Way`. Events tests depend on `450 Oak Ave` (P-R51), so the Events fixture keeps it, or the tests change | DECIDED (M6 brief);recommendation accepted (Q20) |
| P-R58 | `AppShell` stops creating and disposing a `PlacesController` and no longer imports `place.dart`; `PlacesPage` takes no controller | | DECIDED (M6 brief) |

## 3. Behaviour today vs target (summary of KNOWN BUGs and mismatches)

| # | Today | Target | Rule |
|---|---|---|---|
| 1 | Four sample places in every build; in memory only | Empty by default; drift persistence; samples in demo/tests only | P-R44, P-R56 |
| 2 | "Go" shows `Starting directions to <name>...` and opens nothing | Platform Maps via the shared launcher, default mode, failure SnackBar | P-R14, P-R15 |
| 3 | Groups are two hard-coded names; the Groups chip always shows | Real groups; hidden with none | P-R11, P-R35, P-R42 |
| 4 | "Move to shared group" only relabels the local row; unsaved edits are dropped | Uploads to the group, deletes the private copy; uses current form values | P-R38, P-R40 |
| 5 | Anyone can edit or delete shared places | Role gated (owner/editor); viewers read-only | P-R36 |
| 6 | Blank address saves as `Custom address` | Address required | P-R20 |
| 7 | Address suggestions come from 12 fixed Boston addresses | Google Places (New) autocomplete + details; coordinates and place id captured | P-R27..P-R34 |
| 8 | Same copy for "no places" and "no matches" | Separate "no places yet" state (recommended) | P-R4 |
| 9 | No loading or error state | Loading placeholder, read/write failures | P-R46, P-R47 |
| 10 | Delete is immediate, no confirmation | Confirmation (recommended) | P-R25 |
| 11 | Same-name places have undefined order | Deterministic tiebreak | P-R2 |
| 12 | Ids are `place-<microseconds>`; no timestamps | UUID v4; UTC `createdAt`/`updatedAt` | P-R48 |
| 13 | Events and Assisted Care take `PlacesController` by constructor | Read a provider | P-R51, P-R54 |
| 14 | Strings, colours, sizes, spacing are literals | l10n keys and tokens (section 7) | section 7 |

## 4. Data model

### 4.1 Current `SavedPlace`

| Field | Type | Notes |
|---|---|---|
| `id` | `String` | `place-<microseconds since epoch>` for new places; `place-home`, `place-gym`, `place-clinic`, `place-pharmacy` for samples |
| `name` | `String` | Required, trimmed, non-empty in the editor; no length limit |
| `address` | `String` | Free text; blank saved as `Custom address` (P-R20) |
| `isPinned` | `bool` | Default false; forced false when shared |
| `siriPhrase` | `String?` | Display/search label only; empty saved as null |
| `groupName` | `String?` | Display name used as the group key; `isShared` = non-empty |
| `category` | `PlaceCategory` | Default `other`; not editable in the UI |

Hand-written `copyWith` (with `clearSiriPhrase`/`clearGroupName` flags), `==`, `hashCode`, `toString`. No JSON, no coordinates, no timestamps.

### 4.2 Proposed freezed models (`lib/data/places/models/`)

```dart
enum PlaceCategory { home, clinic, fitness, work, other }   // moves to lib/data/places/models/

@freezed
abstract class SavedPlace with _$SavedPlace {           // PRIVATE, drift-backed
  const factory SavedPlace({
    required String id,                  // UUID v4
    required String name,                // trimmed, 1..120
    required String address,             // trimmed, 1..400 (P-R20, Q4)
    double? lat,                         // from Place Details; null for typed text
    double? lng,
    String? googlePlaceId,               // Places API (New) place id; null for typed text
    @Default(PlaceCategory.other) PlaceCategory category,
    @Default(false) bool isPinned,
    String? siriPhrase,                  // trimmed, null when empty (P-R21)
    required DateTime createdAt,         // UTC
    required DateTime updatedAt,         // UTC
  }) = _SavedPlace;
}

@freezed
sealed class PlaceEntry with _$PlaceEntry {              // READ MODEL for Places, Events, Assisted Care
  const factory PlaceEntry.private(SavedPlace place) = PrivatePlaceEntry;
  const factory PlaceEntry.shared({
    required GroupPlace place,           // lib/data/groups/models/group_models.dart
    required String groupName,           // from SharedGroup.name
    required GroupRole role,             // gates edit/delete/move (P-R36)
  }) = SharedPlaceEntry;
}
```

`PlaceEntry` exposes `id`, `name`, `address`, `isShared`, `isPinned` (false for shared), `category` (`other` for shared), `siriPhrase` (null for shared), `groupId`/`groupName`. Search, filter, sectioning and sort (P-R1..P-R9) are pure functions over `List<PlaceEntry>` in `lib/features/places/places_selection.dart` (no widgets), so they are unit-testable. `PlaceFilter` keeps its four values, with the label moved to l10n.

### 4.3 Proposed drift table `saved_places` (`lib/data/places/database/`)

| Column | Drift type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | `text` | no | none | Primary key; UUID v4 string |
| `name` | `text` | no | none | `CHECK length(trim(name)) BETWEEN 1 AND 120` |
| `address` | `text` | no | none | `CHECK length(trim(address)) BETWEEN 1 AND 400` (if Q4 is adopted; else allow empty) |
| `lat` | `real` | yes | null | WGS84 degrees |
| `lng` | `real` | yes | null | WGS84 degrees |
| `google_place_id` | `text` | yes | null | |
| `category` | `text` | no | `'other'` | Stored as the enum `name` (`textEnum<PlaceCategory>`); unknown values read as `other` |
| `is_pinned` | `boolean` | no | `false` | |
| `siri_phrase` | `text` | yes | null | |
| `created_at` | `dateTime` | no | none | Stored UTC; `store_date_time_values_as_text` off (epoch seconds) is the build's choice, but values are UTC either way |
| `updated_at` | `dateTime` | no | none | UTC |

- **No manual order column** and no `sort_order`: order is derived (P-R2). **No group column**: shared places are `GroupPlace` rows owned by the Groups feature (P-R35, P-R39). **No soft delete**.
- Indexes: none needed (tens of rows). Schema version 1; `schemaVersion` and a migration test from day one (the model will gain fields).
- Database file: one app database (`drift_flutter` `driftDatabase(name: ...)`), provided through a Riverpod provider; in-memory (`NativeDatabase.memory()`) for tests.
- `PlaceCategory` is a closed enum in code; adding a category later needs no migration (text column), removing one must keep reading old rows as `other`.

## 5. Repository interface (proposal for the build)

Files: `lib/data/places/places_repository.dart`, `lib/data/places/drift_places_repository.dart`, `lib/data/places/address_search.dart`, `lib/data/places/google_address_search.dart`, `lib/data/places/places_providers.dart`; fakes `lib/data/fakes/fake_places_repository.dart`, `lib/data/fakes/fake_address_search.dart`, `lib/data/fakes/sample_places.dart`. Every method returns `Result<T, AppFailure>` and never throws (drift and dio exceptions are mapped inside; storage errors are `AppFailure.storage`, `lib/data/groups/app_failure.dart`).

```dart
abstract interface class PlacesRepository {
  /// Emits the full private list (unsorted) now and after every write.
  /// A read error is emitted as Err and the stream stays open.
  Stream<Result<List<SavedPlace>, AppFailure>> watchAll();

  Future<Result<List<SavedPlace>, AppFailure>> getAll();
  Future<Result<SavedPlace?, AppFailure>> getById(String id);

  /// Generates the id (unless [id] is given, for the move flow P-R38) and the
  /// UTC createdAt/updatedAt. Name and address are trimmed and validated
  /// (1..120 / 1..400); a violation returns `AppFailure.badRequest`
  /// so the UI can show field errors so the UI shows field errors.
  Future<Result<SavedPlace, AppFailure>> create({
    String? id,
    required String name,
    required String address,
    double? lat,
    double? lng,
    String? googlePlaceId,
    PlaceCategory category = PlaceCategory.other,
    bool isPinned = false,
    String? siriPhrase,
  });

  /// Replaces the editable fields of [place.id]; bumps updatedAt. A missing id
  /// is AppFailure.notFound.
  Future<Result<SavedPlace, AppFailure>> update(SavedPlace place);

  /// Idempotent: deleting a missing id is Ok.
  Future<Result<void, AppFailure>> delete(String id);
}
```

Cross-repository orchestration (move to group, P-R38; merge with `GroupsState`) lives in a Riverpod notifier in `lib/features/places/providers/` (`PlacesNotifier`), not in either repository: it calls `groupsNotifierProvider` (`createPlace`, `updatePlace`, `deletePlace`, which already return `AppFailure?`) and `PlacesRepository.delete`.

```dart
class AddressSuggestion {                   // freezed
  final String placeId;                     // Google place id
  final String primaryText;                 // e.g. "742 Evergreen Ter"
  final String? secondaryText;              // e.g. "Boston, MA, USA"
  final String fullText;                    // what fills the address field (P-R29)
}

class AddressDetails {                      // freezed
  final String placeId;
  final String formattedAddress;
  final double lat;
  final double lng;
}

/// One autocomplete session: a UUID v4 token shared by the suggest calls and
/// the single details call that ends it (P-R31).
abstract interface class AddressSearch {
  String newSessionToken();

  Future<Result<List<AddressSuggestion>, AppFailure>> suggest(
    String query, {
    required String sessionToken,
    String? languageCode,            // from the app locale (Q9)
    CancelToken? cancelToken,        // dio CancelToken; a cancelled call returns Err(unknown) quietly
  });

  Future<Result<AddressDetails, AppFailure>> details(
    String placeId, {
    required String sessionToken,
    String? languageCode,
    CancelToken? cancelToken,
  });
}
```

Google wire shape to verify before build (Places API (New); `docs/integrations/google.md` currently has no Places section, so the build adds one):

- Autocomplete: `POST https://places.googleapis.com/v1/places:autocomplete`, body `{"input": <text>, "sessionToken": <uuid>, "languageCode": <optional>}`, header `X-Goog-Api-Key`; response `suggestions[].placePrediction` with `placeId`, `text.text`, `structuredFormat.mainText.text` / `secondaryText.text`. Response skips `queryPrediction` entries.
- Details: `GET https://places.googleapis.com/v1/places/{placeId}?sessionToken=<uuid>`, headers `X-Goog-Api-Key` and `X-Goog-FieldMask: id,formattedAddress,location` (request only these fields, to stay on the cheapest SKU).
- Error mapping: no key -> `NoAddressSearch`; 400 -> `badRequest`; 401/403 (key restricted or Places API (New) not enabled) -> `forbidden` (shown as the generic suggestion failure, P-R33; logged for the developer); 429 -> `server` (quota); timeouts/offline -> `timeout`/`offline`. 10 s timeouts; no retries on typing (each keystroke supersedes the last); no auto-retry of details (the user can retry by choosing again).
- Key restriction (the owner creates it): with iOS bundle ID / Android package + SHA-1 restriction, Google requires the REST call to carry `X-Ios-Bundle-Identifier` (iOS) or `X-Android-Package` and `X-Android-Cert` (Android; the signing certificate SHA-1, which differs between debug and the release keystore, `android/key.properties`). That needs platform info at runtime. the build checks this; see Q21. Never log the key (`Authorization`-style redaction applies to `X-Goog-Api-Key` too), never put it in a URL.

Providers (`places_providers.dart`, hand-written where a Flutter-importing dependency is involved, as `mapsLauncherProvider` is): `placesRepositoryProvider` (drift in dev/prod, fake in demo/tests), `addressSearchProvider` (Google, `NoAddressSearch` without a key, fake in demo/tests), `savedPlacesProvider` (watches `placesRepositoryProvider.watchAll()` and `groupsNotifierProvider`, returns `List<PlaceEntry>`, `[]` on loading/error for Events/Assisted Care), and a `PlacesNotifier` with the page state (loading / error / data) and the mutations.

## 6. Fixtures and fakes needed (scaffolding)

Classified as **scaffolding** (sample data or stubbed behaviour; none of it is a product rule):

| What | Where | Goes to |
|---|---|---|
| 4 sample places: Home `742 Evergreen Ter` (pinned, home); Gym `200 Fitness Way, Boston` (fitness, phrase `Take me to Gym`); Oak Clinic `450 Oak Ave` (clinic, phrase `Clinic`, group `Family group`); Downtown Pharmacy `115 Tremont St, Boston` (other) | `pl:97-132` | `lib/data/fakes/sample_places.dart` (3 private; Oak Clinic becomes the shared place from `buildSampleGroups`, Q20), and `test/fixtures/places_fixtures.dart` |
| Address pool (12 Boston-area addresses) and `suggestAddresses` substring logic | `pl:139-152,316-341` | `FakeAddressSearch` (+ fixture), demo and tests only; the fake returns deterministic `AddressSuggestion`s and `AddressDetails` with fixed coordinates, and can be told to fail |
| Hard-coded groups `['Family group', 'Care Team']` | `pl:155` | Deleted; tests use `FakeGroupsRepository` / `buildSampleGroups` |
| Go SnackBar `Starting directions to <name>...` | `pg:15-24` | Deleted (real hand-off). Assisted Care's copy of the stub stays until M8 (P-R55) |
| In-memory `PlacesController` mutations | `pl:262-313` | Replaced by `FakePlacesRepository` (stateful, in memory, same `Result` contract; can be told to fail writes) |

Needed in `test/fixtures/places_fixtures.dart` (use `FixedClock` for `createdAt`):
- Sections: private pinned (two names differing only by case, to pin P-R2), private unpinned, three shared places in two groups (one group name appearing as an exact duplicate to test id keying), a place with null phrase/category defaults, a blank-address legacy row.
- Search: match by name, address, phrase, group name; no match; query with surrounding spaces and upper case; filter x search combinations; Groups filter with no groups (chip hidden) and the fallback to All.
- Roles: group role owner, editor, viewer (editor/delete/move visibility, 403 mapping).
- Editor: empty name error and its clearing; whitespace name; over-long name; blank address (Q4 both ways); phrase trimmed to null; pin switch on a shared place; delete (and its confirmation if Q8 is adopted); Cancel discards.
- Move: success; upload fails (private copy kept, message); upload succeeds and local delete fails (shown once, P-R49).
- Autocomplete: 1 char (none), 2 chars (results), more than 4 results (capped), debounce (a fake clock/`fakeAsync`), stale answer ignored, cancel on dispose, details failure keeps the text, edit-after-choose clears coordinates, offline, 403, no key.
- Go: a `FakeMapsLauncher` (`lib/data/fakes/fake_maps_launcher.dart`) returning true/false; assert address and the mode from `SettingsController.defaultTravelMode`.
- Events: Saved places tab with a private and a shared place; overriding `savedPlacesProvider`; Search tab with saved-address-first ordering (Q18).
- Drift: repository tests on an in-memory database (create/update/delete/watch order, constraints, UTC round trip, schema migration stub).

Existing tests to re-point or delete: `test/features/places/places_page_test.dart` (all of it: it builds `PlacesController()`, depends on the 4 sample places and `SHARED · FAMILY GROUP`, `Starting directions to Home...`, and uses English literals, so it needs `AppLocalizations.localizationsDelegates` once strings move to `.arb`, carried from M5); `test/features/events/{events_page_test,events_rules_test,event_utc_storage_test}.dart` and `test/features/home/home_rules_test.dart` (P-R51 lists the lines); `test/features/assisted_care/assisted_care_home_test.dart` (P-R54).

What `pt` pins today (to carry as rule tests): row renders name, address, category icon, "Go"; Go does not trigger the row tap; phrase pill with quotes and the `mic` icon; sections PINNED / MY PLACES / SHARED; search by name hides others; no match shows the empty state; "Go" feedback; Pinned and Groups chips; add flow with the missing-name error then success; edit sheet with Move and Delete, delete removes the row. Not pinned: P-R2 tiebreak, P-R9, P-R19 clearing, P-R23, P-R27..P-R33, P-R38, all of 2.7.

## 7. Token and l10n questions (hard-coded literals; M6 adopts tokens and strings)

Mapping per `docs/design/theme/spec.md` (spacing 9 tokens, radius 6, text slots; ties round up). Colours are palette roles (`lib/theme/app_palette.dart`). Per the theme rule, migrated widgets use no `Color(0x...)`, `Colors.*` (except as noted), literal `EdgeInsets` or radius, and `EdgeInsetsDirectional`.

### 7.1 Tokens

| Literal | Where | Becomes |
|---|---|---|
| Page padding `h16 v12` | `pg:51` | `AppSpacing.lg` / `md` (`EdgeInsetsDirectional`) |
| Title `28 bold ls -0.5` | `pg:60-65` | `textTheme.headlineLarge` (w800) |
| "+" button 44 circle, icon `Colors.white` 22 | `pg:67-85` | 48 dp (`AppSizes.minTapTarget`), fill `palette.primaryFill`, icon `palette.onAccent` (KNOWN BUG: 44 is below the 48 dp rule) |
| Search bar height 44, radius 12, border 1, icon 18, text 15 | `pg:217-244` | height `minHeight` 48; radius `AppRadius.md`; stroke `AppStroke.hairline`; text `titleSmall` w400 |
| Search clear button 44 | `pg:247-259` | 48 dp (KNOWN BUG) |
| Chip row height 44, chip height 36, h-padding 16, radius 18, text 14 w500/w600, border 1 | `pg:276-312` | chip tap target 48 dp (36 visual + padding), radius `AppRadius.pill`, text `labelLarge` (selected) / `bodyMedium` w500 (KNOWN BUG: 44 high) |
| Section header `12 w700 ls 0.8`, padding top 16 bottom 8 start 4 | `pg:165-174` | `textTheme.labelSmall`; `AppSpacing.lg/sm/xs` (top 16 -> `xxl` 24 per "between groups", decided at build) |
| Empty state card padding 24/36, radius 20, icon circle 56, icon 26, title 17 w700, body 14 h1.35 | `pg:328-374` | `AppSpacing.xxl`/`xxxl`, `AppRadius.xl`, `titleLarge`, `bodyMedium`; `palette.primarySoft`/`primary` |
| Row padding 14, radius 16, gap 12, gap 4/6, name 15 w600, address 13, phrase 12 w500 | `row:42-153` | padding `lg` (16), radius `AppRadius.lg`, `titleSmall` w600, `labelMedium` (w400), `bodySmall` w500; gaps `sm`/`xs` |
| Phrase pill fill `primarySoft.withValues(alpha: 0.5)`, radius 6, padding 8/3 | `row:98-100` | a literal alpha is a question: use `palette.primarySoft` unmodified, or add a role (Q22) |
| "Go" pill min 48x44, padding h14, radius 22, `primarySoft` / `primarySoftForeground`, 14 bold | `row:131-154` | min 48x48 (KNOWN BUG: 44), radius `AppRadius.pill`, `labelLarge` |
| Editor sheet: top radius 20, handle 36x4 (radius 2), `maxHeight 0.88`, background `palette.background`, `Colors.transparent` route background | `ed:23-27,260-279` | `AppRadius.xl`, handle -> `AppRadius.pill`; 0.88 and the handle size stay literal sizes; `Colors.transparent` allowed for the route; keep as is |
| Editor header buttons 44, title 17 w600, Save 16 bold | `ed:288-320` | 48 dp (KNOWN BUG), `titleLarge`/`labelLarge` |
| Form cards radius 14 border 1, padding `14/4`, label column width 90, row gaps 16, divider | `ed:333-455,528-582` | `AppRadius.lg`, padding `lg`/`xs`; the 90 dp label width is a size: switch to a stacked label on large text scale (a fixed 90 truncates at 200 % and in German; KNOWN BUG against theme R4) |
| Error row icon 14, text 12 `error` | `ed:394-407` | `bodySmall`, `palette.error` |
| Suggestion rows min 44, padding 14/10, radius 14, icon 16 `location_solid`, text 14 | `ed:476-520` | min 48; `AppRadius.lg`; `bodyMedium` |
| "Move to shared group" / "Delete place" buttons: height 48, radius 14, border `error.withValues(alpha: 0.3)` | `ed:625-679` | `minHeight` 48 (not fixed `height`), `AppRadius.lg`; the 0.3 alpha is a question (use `palette.border` or an error-border role, Q22) |
| Group chooser rows min 48, icon 20, text 16 w500, sheet padding `16,16,16,32`, radius 20 | `ed:148-234` | `AppSizes.minTapTarget`, `AppSpacing.lg/xxxl`, `AppRadius.xl`, `titleMedium` |
| Text fields 15 / hint 15 muted | `ed:360-380,432-448,604-618` | `titleSmall` w400, `palette.mutedForeground` |

Non-colour cues: the selected chip is also bold (not colour alone); the error row has an icon plus text; a disabled "Pin to top" has explanatory text. Keep them.

### 7.2 l10n keys (`lib/l10n/app_en.arb`, lowerCamelCase, prefix `places...` / `placeEditor...`; shared copy `common...` / `maps...`)

| Text (today) | Key | Notes |
|---|---|---|
| `Places` | `placesTitle` | also the bottom-bar label (`shell:139`, key `navPlaces` if the shell migrates) |
| (none; icon-only button) | `placesAddTooltip` = `Add place` | semantic label for "+" |
| `Search saved places` | `placesSearchHint` | |
| (none; icon-only) | `placesSearchClear` = `Clear search` | semantic label |
| `All` / `Pinned` / `Private` / `Groups` | `placesFilterAll`, `placesFilterPinned`, `placesFilterPrivate`, `placesFilterGroups` | replaces `PlaceFilter.label` |
| `PINNED` | `placesSectionPinned` = `Pinned` | widget uppercases |
| `MY PLACES` | `placesSectionMine` = `My places` | widget uppercases |
| `SHARED · {GROUP}` | `placesSectionShared` = `Shared · {group}` | placeholder `group`; widget uppercases the whole formatted string |
| `No places found` | `placesEmptyTitle` | |
| `Try a different filter or add a new place.` | `placesEmptyBody` | |
| (new, Q2) | `placesNoneTitle` = `No saved places yet`, `placesNoneBody` = `Add the places you go to often, then tap Go for directions.` | recommended |
| (new) | `placesLoadFailed` = `Couldn't load your places.`, `placesRetry` = `Retry` | P-R47 |
| `Go` | `placesGo` | |
| (none) | `placesGoSemantics` = `Directions to {name}` | semantic label for the Go pill |
| `"{phrase}"` | `placesPhraseBadge` = `"{phrase}"` | placeholder `phrase`; the straight quotes are part of the translatable text |
| `Couldn't open Maps. Try again or check that a maps app is installed.` | `mapsOpenFailed` | shared with Home/Events later (arb key `mapsOpenFailed`, `lib/l10n/app_en.arb`) |
| `Add place` / `Edit place` | `placeEditorTitleAdd`, `placeEditorTitleEdit` | |
| `Cancel` / `Save` | `commonCancel`, `commonSave` | shared |
| `Place name` / `Required` | `placeEditorNameLabel`, `placeEditorNameHint` | |
| `Place name is required` | `placeEditorNameRequired` | |
| `Address` / `Address or landmark` | `placeEditorAddressLabel`, `placeEditorAddressHint` | |
| (new, Q4) `Address is required` | `placeEditorAddressRequired` | |
| `Custom address` | removed | KNOWN BUG literal (P-R20) |
| (new, P-R33) | `placeEditorSuggestionsFailed` = `Couldn't load address suggestions. You can still type an address.` | |
| `Pin to top` | `placeEditorPinTitle` | |
| `Shared group places cannot be pinned` | `placeEditorPinSharedNote` | dropped if Q12 hides the row |
| `Take me to ...` | `placeEditorPhraseHint` | |
| `Move to shared group` | `placeEditorMoveAction`, `placeEditorMoveTitle` | button and chooser title |
| `Delete place` | `placeEditorDeleteAction` | |
| (new, Q8) | `placeEditorDeleteTitle` = `Delete this place?`, `placeEditorDeleteBody` / `placeEditorDeleteSharedBody` = `...`, `commonDelete` | confirmation dialog |
| (new, Q13) | `placeEditorMoveConfirmBody` = `Move to {group}? Everyone in {group} will see this place. Pin and voice phrase aren't shared.` | |
| (new, P-R36/P-R47) | `placesForbidden` = `You don't have permission to change this place.`, `placesSaveFailed`, `placesDeleteFailed`, `placesMoveFailed` | friendly copy per `AppFailure` kind; the UI never shows `debugMessage` |
| (new, Q11) | `placeEditorReadOnlyTitle` = `Place details`, `commonClose` | viewer read-only |
| Semantics (a11y pass) | `placesPinnedSemantics`, `placesSharedSemantics` | the design pass to confirm |

Section headers and the phrase badge must not concatenate fragments; use ICU placeholders so translators can reorder (`docs/design/theme/spec.md` section 5: +40 % text, RTL).

## 8. Out of scope

- Real Siri / App Intents / Shortcuts / "Take me to <place>" voice (`NavigateToPlaceIntent`, listed under "Planned, not built" in: the phrase stays a label (P-R21).
- Cloud sync or backup of private places; export/import; sharing a private place by link.
- Editing a shared place's coordinates, category, or pin; "make private" for a shared place; multi-select or bulk actions; swipe/menu actions (the research doc's Pin / Move / Edit / Delete swipe menu).
- Maps by coordinate, multi-stop routes, ETA from places. (Location permission, nearby-first suggestions and Google Maps by place id were added later: P-R59, P-R61.)
- Assisted Care's own migration and its Quick places source decision (M8); Groups' detail Places tab "Go" (Groups G-R21, open); Events' hard-coded "Family Care" group destination (Events R40).
- Settings' unused Maps app picker (M7), onboarding changes.
- Adding or restricting the Google key (the owner); Google sign-in/Calendar (unrelated scopes).
- Tablet/landscape layout (no size classes exist; theme spec section 5 only constrains width to 640 dp).

## 9. Open questions (for the owner, with the recommendation)

| # | Question | Recommendation | Rule |
|---|---|---|---|
| Q1 | Order for places with the same name | Tiebreak by `createdAt`, then `id` | P-R2 |
| Q2 | Distinct empty state when the user has no places at all | Yes: `No saved places yet` + `Add the places you go to often, then tap Go for directions.` for zero places; keep `No places found` for filters/search | P-R4 |
| Q3 | Groups filter selected when the last group disappears | Reset to All silently | P-R11 |
| Q4 | Address required for private places; handling of the literal `Custom address` and of legacy blank rows | Require 1-400 characters with an inline `Address is required` error (same rule on edit); drop the literal; hide "Go" and the Events chip for any legacy blank-address row. Alternative: allow a name-only place and hide "Go" for it | P-R16, P-R20 |
| Q5 | Name and address maximum lengths | Name 120, address 400 (the server's shared-place limits), enforced on input so a place can always be moved to a group | P-R19, P-R20 |
| Q6 | Keep the voice phrase field though no Siri integration exists | Keep it (stored label, searchable), no behaviour, no marketing copy implying Siri works; revisit when App Intents exist. Alternative: hide the field until then | P-R21 |
| Q7 | Category: picker, auto-derive, or none | None in M6: keep the column and icons (samples only); a picker is a design pass. Real users see the generic pin icon | P-R22 |
| Q8 | Confirm before deleting a place | Yes, a confirmation dialog for every delete; shared places use stronger copy (`This removes it for everyone in <group>`). No undo in M6 | P-R25 |
| Q9 | Autocomplete details: language/region bias, what fills the field after Details, inline failure line, discarding coordinates on edit | `languageCode` = app locale; no location or region bias (the app has no location access); keep the suggestion text, replace with the formatted address only if unedited; show the inline failure line; discard coordinates/place id on edit | P-R32, P-R33 |
| Q10 | Go by address text or by coordinates/place id | Address text in M6 (the launcher and `maps.md` are address-only); coordinates are stored for later | P-R14, P-R34 |
| Q11 | What a viewer sees on a shared place | The editor opens read-only (`Place details`, disabled fields, Close and Go only) | P-R36 |
| Q12 | Pin/phrase for shared places; what is lost on move | Hide both for shared places (no local overlay); moving drops pin, phrase and category (warned in the confirmation, Q13) | P-R37, P-R38, P-R39 |
| Q13 | Move to group: confirmation, and which values are used | Confirmation dialog naming the group and what is lost; upload the form's **current** name and address; keep the private copy if the upload fails; show the mapped error | P-R38, P-R40 |
| Q14 | When shared places refresh on Places | Pull-to-refresh on Places runs the same Groups sync as the hub (G-R41), plus one sync the first time the tab is shown after launch; no banner | P-R43 |
| Q15 | Platform backup of the places database (Android auto-backup, iOS iCloud) | Allow platform default backup (user data worth restoring); mention in the privacy copy. Alternative: exclude (addresses are sensitive) | P-R44 |
| Q16 | Loading and error presentation, copy | Skeleton (two placeholder rows) under 300 ms-tolerant timing; inline retry card for read errors; SnackBars for write errors; copy as in section 7 | P-R46, P-R47 |
| Q17 | Events' Saved places tab: order and blank-address places | Pinned first, then A-Z (same as Places); hide places with a blank address | P-R50 |
| Q18 | Events' Search tab uses the Places autocomplete | Yes (one search behaviour in the app): saved-place address matches first, then Google suggestions, capped at 4, 2-char minimum kept (Events R41) | P-R52 |
| Q19 | Assisted Care in M6 | Minimal rewire only (read `savedPlacesProvider`, same selection and icons, deterministic order); its tap stays a SnackBar stub until M8, like Home's rewire (H-R36) | P-R54, P-R55 |
| Q20 | Demo sample Oak Clinic address (`450 Oak Ave` in Places/Events tests vs `100 Medical Center Way` in the Groups sample) | Keep both: Events/Places fixtures keep `450 Oak Ave` as a private sample; the demo shared Oak Clinic stays `100 Medical Center Way`. Rename the private sample to avoid two "Oak Clinic" rows (e.g. `Pharmacy` stays; drop the private Oak Clinic from the demo, keep it in the Events fixtures) | P-R57 |
| Q21 | Google key restriction mechanism | App restrictions need request headers (`X-Ios-Bundle-Identifier`; `X-Android-Package` + `X-Android-Cert`); implement them (needs the SHA-1 of the signing cert at runtime: debug and release differ, `android/key.properties`) and also restrict the key to Places API (New) with a daily quota cap. the build must confirm both platforms. If app restrictions are not practical, restrict by API and quota only and say so, since mobile keys are extractable () | P-R30 |
| Q22 | Literal alphas (`primarySoft` 0.5, `error` 0.3) | Replace with existing roles: `palette.primarySoft` unmodified for the phrase pill; `palette.border` (or a new `errorBorder` role if the delete button must read as destructive) | section 7.1 |
| Q23 | Privacy: typed addresses are sent to Google while the user types | Document in the privacy policy and store privacy labels; no in-app consent screen; a user who does not want it can type the address and ignore suggestions only if the field is not sent until chosen (not the case: it is sent per keystroke after 2 chars). the owner to confirm this is acceptable | P-R30 |

## Decisions log

Pending (2026-11-15): Q1-Q23 await the owner. The four M6 brief decisions above are recorded as `DECIDED (M6 brief)`.

- 2026-11-15 (the owner): every recommendation in section 9 (Q1–Q23) is ACCEPTED, so all rules above are DECIDED. Highlights: Q4 address required (1–400), `Custom address` removed, Go hidden on legacy blank rows; Q12/Q13 move = confirm, upload to the group, delete the private copy on success (pin, phrase and category dropped), keep it on failure; Q23 typed addresses are sent to Google while typing (debounced, ≥2 chars) — the owner updates the privacy policy and store labels before release.
- 2026-11-15 (the owner, after the build findings):
  - Two Google Places keys, one per platform: `GOOGLE_PLACES_API_KEY_IOS` (iOS bundle restriction) and `GOOGLE_PLACES_API_KEY_ANDROID` (Android package + SHA-1); the app picks by platform. Replaces the single key named in earlier rows.
  - Add `package_info_plus` to read the Android signing-cert SHA-1 (`buildSignature`) and send `X-Android-Cert`.
  - Coordinates: keep `lat`/`lng` but refresh within 30 days (Google terms). Store `coordinatesFetchedAt` (UTC); places with Google coordinates older than 30 days are refreshed through Place Details by `googlePlaceId` (at app start / when Places loads, in the background, at most once per place per day); if the refresh fails or the place id is gone, clear `lat`/`lng`/`coordinatesFetchedAt` (keep address and place id). `googlePlaceId` is kept indefinitely. Coordinates not from Google (none today) are not subject to expiry.
  - Google attribution is shown with autocomplete suggestions (UI slice).
  - Android SHA-1 (revised): `package_info_plus` returns SHA-256, so it is not added. The Android app returns its signing-cert SHA-1 over a method channel from `MainActivity.kt` (platform file change, approved); the build checks it.
- 2026-12-16 (Marcus, MAR-159): suggestions are biased towards and sorted by the user's position when it is known (P-R59); the Events editor swaps a picked suggestion for its full address (P-R60); Google Maps opens a saved place by its place id (P-R61).
