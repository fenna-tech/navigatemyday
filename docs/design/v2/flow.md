# v2: finalized redesign, flow and Figma map

STATUS: all flows complete (Onboarding, Navigation, Settings, Places, Events, Groups, Start navigation, System: Loading, Banners & toasts, Confirmation sheets). Final pass done: shared components promoted, cross-flow links wired, nine starting points set, consistency sweep logged. Brief: `docs/design/v2/brief.md`.

Page `v2` (`114:2`): https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=114-2

Link bases (node ids below use `:`; in URLs use `-`):
- Frame: `https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=<id>`
- Prototype: `https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=<id>&starting-point-node-id=<id>`

Build facts: iPhone frames 393x852, Inter standing in for SF Pro, built in Earth / Light (the dark Home is Earth / Dark), every colour bound to the `Theme` variable collection (`VariableCollectionId:94:520`), Phosphor icons as `ph/<name>` components.

## Starting points (exactly nine)

| # | Name | Frame | Prototype link |
|---|---|---|---|
| 1 | 1 Onboarding | `124:618` splash (native launch screen; no in-app splash, R9) | https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=124-618&starting-point-node-id=124-618 |
| 2 | 2 Navigation | `123:71` Home | https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-71&starting-point-node-id=123-71 |
| 3 | 3 Settings | `131:807` Home copy | https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=131-807&starting-point-node-id=131-807 |
| 4 | 4 Places | `133:1779` Places list | https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-1779&starting-point-node-id=133-1779 |
| 5 | 5 Events | `132:1385` Events list | https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1385&starting-point-node-id=132-1385 |
| 6 | 6 Groups | `137:4184` Settings root copy | https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=137-4184&starting-point-node-id=137-4184 |
| 7 | 7 Start navigation | `139:5228` Home copy | https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5228&starting-point-node-id=139-5228 |
| 8 | 8 Loading | `141:5054` launch loader | https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5054&starting-point-node-id=141-5054 |
| 9 | 9 Toasts | `141:5957` "Couldn't open Maps" before | https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5957&starting-point-node-id=141-5957 |

Other toast pairs and the banner frames are reachable from their own frame (use the prototype link base with that frame id): "Place saved" `141:6017`, "Event deleted, Undo" `141:6119`, "Left group" `141:6225`, banner location off `141:5805`, banner offline `141:5713`, banner sync failed `141:5898`, Events skeleton `141:5130`, pull-to-refresh `141:5325` (also reachable from the Events list, see Events).

## Page and sections

| Section | Node | Frames |
|---|---|---|
| Top note `v2/note` | `114:3` | |
| Branding card `branding/card` | `122:118` | 4 palettes x light/dark F1 icon at 180 and 60 px |
| Components | `114:6` | see Components |
| 1 Onboarding | `114:7` | 9 |
| 2 Navigation | `114:8` | 6 |
| 3 Settings | `114:9` | 12 |
| 4 Places | `114:11` | 15 |
| 5 Events | `114:13` | 21 |
| 6 Groups | `114:15` | 20 |
| 7 Start navigation | `114:17` | 9 |
| System: Loading | `114:19` | 6 |
| System: Banners & toasts | `114:21` | 12 |
| System: Confirmation sheets | `114:23` | 7 |

## Flow 1: Onboarding (`114:7`)

| # | Frame | Node | Purpose and wiring |
|---|---|---|---|
| 1 | `onboarding/splash/default` | `124:618` | F1 Earth light icon and wordmark. In the app: the native launch screen; no 1.5 s in-app splash (R9), goes straight to Welcome |
| 2 | `onboarding/welcome/default` | `124:644` | Three feature cards, progress 1 of 5, Continue |
| 3 | `onboarding/calendar/default` | `124:699` | Apple / Google / Microsoft rows, progress 2, Back, Continue, Skip. Apple opens the overlay, Google and Microsoft go straight to Location |
| 3a | `onboarding/calendar/permission-prompt` | `124:764` | Calendar system prompt overlay. Allow Full Access to Location, Don't Allow closes |
| 4 | `onboarding/location/default` | `124:776` | Live travel time, progress 3. Allow location opens the prompt, Not now skips |
| 4a | `onboarding/location/permission-prompt` | `124:815` | Location prompt overlay |
| 5 | `onboarding/maps-mode/default` | `124:829` | Maps radio rows and travel-mode segmented control, progress 4 |
| 6 | `onboarding/theme/default` | `124:884` | Four theme cards (Earth preselected), Light/Dark/System, progress 5 |
| 7 | `onboarding/home/coach-mark` | `124:969` | Home with the one-time coach mark. Got it goes to Navigation Home `123:71` |

Back chevrons use Back. Wiring added in the final pass: none (status bar and home indicator added to the two prompt overlays).

## Flow 2: Navigation (`114:8`)

| Frame | Node | Purpose and wiring |
|---|---|---|
| `navigation/home/default` | `123:71` | Home: date + gear, pinned place pills (Home, Gym, Pharmacy, Oak Clinic, + Pin), Next stop hero, Later today, floating pill. After 5 s to idle (Smart Animate). Gear opens Settings root `132:879`; hero Directions opens `139:5250`; place pills open `139:5287` (overlays) |
| `navigation/home/idle` | `123:173` | Pill hidden. Tap goes back to Home. Same gear, Directions and pill links |
| `navigation/home/large-text` | `123:275` | Home at 1.3x text. Same links (Oak Clinic pill is off screen) |
| `navigation/home/earth-dark` | `123:377` | Home in Earth / Dark. Same links |
| `navigation/places/default` | `123:479` | Places list. "+" opens the add editor `133:1792`, the Gym row opens `133:4592`, the Gym pin opens `133:4734` (overlay) |
| `navigation/events/default` | `123:578` | Events list. "+" opens `133:3086`; rows open details (Dentist `133:5385`, US Holidays `133:5502`, Care Team Check-in and Physical Therapy reuse `133:5385`); the "Events" title (tap) or a drag opens pull-to-refresh `141:5325` |

Pill taps are transparent `tap:pill-<Places|Home|Events>` frames over each pill, dissolve 0.2 s. Pill behaviour note (also on the idle frame): never hides with VoiceOver/TalkBack on, no fade with Reduce Motion, never hides while a sheet or the keyboard is open or on pushed pages, content keeps its bottom padding.

Home-copy rule (final pass): every Home copy has `tap:gear` (48x48 over the gear), `tap:directions` over the hero button and `tap:pill-<name>` / `tap:place-pill-Home` over each visible place pill. Copies: `123:71`, `123:173`, `123:275`, `123:377`, `131:807`, `133:4387`, `133:4460`, `139:5228`, `141:5220`, `141:5713`, `141:5805`. Not wired: the coach-mark Home `124:969` and the skeleton `141:5081` (not interactive states).

## Flow 3: Settings (`114:9`)

| # | Frame | Node | Purpose and wiring |
|---|---|---|---|
| 1 | `settings/home/default` | `131:807` | Home copy. Gear pushes Settings root. Start of "3 Settings" |
| 2 | `settings/root/default` | `132:879` | Large title, 7 group rows. Rows push their subpages; Groups row pushes the Groups hub `137:4199` |
| 3 | `settings/root/large-text` | `133:2965` | Root at 1.3x text (static) |
| 4 | `settings/navigation/default` | `132:973` | Travel mode segmented, Maps app radio rows, Announce destination toggle |
| 5 | `settings/reminders/granted` | `132:1037` | Leave-by alerts toggle, Remind me chips, Notifications "Allowed". The toggle (`tap:reminders-toggle`) opens `sheets/turn-off-reminders` `141:6637` (overlay) |
| 6 | `settings/reminders/permission-denied` | `132:1109` | Same with a warning banner. Banner (Allow) goes to 5 |
| 7 | `settings/calendars/default` | `132:1749` | Source radio rows, "Choose calendars" row (pushes 8), new "Disconnect Google" text button (`tap:disconnect-google`) opens `sheets/remove-calendar-account` `141:6618` (overlay) |
| 8 | `settings/calendars/picker` | `132:1804` | Checkbox rows with colour dots |
| 9 | `settings/assisted-care/default` | `132:1864` | On state: three toggles and the Assisted group row. The toggle goes to 10 |
| 10 | `settings/assisted-care/off` | `132:1944` | Off state. The toggle goes to 9 |
| 11 | `settings/appearance/default` | `132:1986` | Four `theme-card` (Earth selected), Light/Dark/System, 24-hour toggle |
| 12 | `settings/about/default` | `132:2098` | Replay onboarding (goes to `124:618`), Privacy (no target, opens the web), Version 1.0.0 (1) |

Subpage back chevrons use Back (`tap:back` 48x48), except both Reminders frames, which go to the root explicitly. Interactive components (toggles, segmented, radio, checkbox, chips, theme cards) flip on click; selection is not exclusive.

## Flow 4: Places (`114:11`)

| # | Frame | Node | Purpose and wiring |
|---|---|---|---|
| 1 | `places/list/default` | `133:1779` | Copy of `123:479`. Start of "4 Places". "+" to the add editor, Gym row to the edit editor, Gym pin opens the Unpin sheet. Oak Clinic is pinned (matches Home) |
| 2 | `places/editor/add-empty` | `133:1792` | Place editor sheet: Name, Address, 16-icon grid, Pin to Home, Cancel / Save |
| 3 | `places/editor/add-typing` | `133:1932` | Address "700 Boy", 4 suggestions, keyboard |
| 4 | `places/editor/add-filled` | `133:2092` | Suggestion chosen, Book icon, pin off. Pin row to 5, Save to 6 |
| 5 | `places/editor/add-filled-pinned` | `133:2230` | Pin on. Pin row back to 4, Save to 7 |
| 6 | `places/editor/add-saving` | `133:2370` | Save loading. After 1.2 s to 10 |
| 7 | `places/editor/add-saving-pinned` | `133:2510` | Same, pinned. After 1.2 s to 8 |
| 8 | `places/list/saved-pinned-from-editor` | `133:4099` | Result A: Library pinned, "Place saved" toast. Home tab to 9 |
| 9 | `places/home/pinned-from-editor` | `133:4387` | Home copy: pills Pharmacy, Oak Clinic, Library visible (row scrolled), gear, Directions and pills wired. Places tab back to 8 |
| 10 | `places/list/saved-unpinned` | `133:4195` | Result B before: Library unpinned. Pin to 11 |
| 11 | `places/list/pinned-from-list` | `133:4288` | Result B after: "Pinned to Home" toast. Home tab to 12 |
| 12 | `places/home/pinned-from-list` | `133:4460` | Home copy with the Library pill. Places tab back to 11 |
| 13 | `places/editor/edit-prefilled` | `133:4592` | Edit Gym (prefilled). Cancel / Save to the list. "Delete place" (`tap:delete`) opens `sheets/delete-place` `141:6561` (overlay) |
| 14 | `places/sheet/unpin-confirm` | `133:4734` | "Unpin from Home?" overlay, now a `sheet/with-actions` instance (kind primary). Both buttons and the scrim close |
| 15 | `places/list/empty` | `133:4533` | Empty Places state. Both "+" and "Add a place" open the add editor |

## Flow 5: Events (`114:13`)

A. Create

| # | Frame | Node | Purpose and wiring |
|---|---|---|---|
| 1 | `events/list/default` | `132:1385` | Start of "5 Events". "+" to the editor; every row opens a detail (Dentist `133:5385`, US Holidays `133:5502`, Care Team Check-in and Physical Therapy reuse the Dentist detail); title tap or drag opens pull-to-refresh `141:5325` |
| 2 | `events/editor-create/empty` | `133:3086` | Create, empty. Save disabled. Title or Location to 3, Cancel to 1 |
| 3 | `events/editor-create/autocomplete` | `133:3217` | Location "Cafe V", 3 `row/suggestion` rows. Any suggestion to 4 |
| 4 | `events/editor-create/filled` | `133:3368` | All fields filled. Save to 8, Calendar to 5, Ends to 6. Cancel opens the discard frame `148:6201` |
| 5 | `events/editor-create/calendar-picker` | `133:3499` | Calendar menu. Any option back to 4 |
| 6 | `events/editor-create/date-picker` | `133:3642` | Ends picker with an invalid time. Done to 7, Cancel to 4 |
| 7 | `events/editor-create/validation-error` | `133:3831` | "Ends must be after starts". Cancel opens `148:6201`; Ends fix goes to 4 |
| 8 | `events/editor-create/saving` | `133:3966` | Save loading. After 1.2 s to 9 |
| 9 | `events/list/event-added` | `132:1400` | New row + "Event added" toast. After 3 s to 10 |
| 10 | `events/list/with-new-event` | `132:1480` | Settled list. Same row and pull links |
| 10b | `events/editor-create/discard-confirm` | `148:6201` | New (final pass). "Discard changes?" over the filled create editor. Discard goes to `132:1385`, Keep editing and scrim go to `133:3368` |

B. Detail

| # | Frame | Node | Purpose and wiring |
|---|---|---|---|
| 11 | `events/detail/default` | `133:5385` | Dentist: travel line, mode override, Directions (opens `139:5250`, overlay), Edit (to 13), Delete (to 19), Close (to 1) |
| 12 | `events/detail/read-only` | `133:5502` | US Holidays: Edit, Delete and Directions disabled with a note. Close to 1. Directions is not linked on purpose (disabled, no location, R23) |

C. Edit

| # | Frame | Node | Purpose and wiring |
|---|---|---|---|
| 13 | `events/editor-edit/prefilled` | `133:4944` | Starts to 14, Cancel and Save to 11 |
| 14 | `events/editor-edit/date-picker` | `133:5073` | Done to 15, Cancel to 13 |
| 15 | `events/editor-edit/changed` | `133:5256` | Save to 17, Cancel to 16 |
| 16 | `events/editor-edit/discard-confirm` | `133:5722` | "Discard changes?" sheet, now a `sheet/with-actions` instance (kind destructive, Cancel overridden to the text kind, spacing 16). Discard to 11, Keep editing to 15 |
| 17 | `events/detail/updated` | `133:5605` | Updated detail. Close to 18. Directions opens `139:5250` |
| 18 | `events/list/event-edited` | `132:1554` | List with the new time. Dentist row opens 17, other rows open the Dentist detail |

D. Delete

| # | Frame | Node | Purpose and wiring |
|---|---|---|---|
| 19 | `events/delete/confirm` | `133:5860` | "Delete event?" sheet, now a `sheet/with-actions` instance. Delete to 20, Cancel to 11 |
| 20 | `events/list/event-deleted` | `132:1622` | "Event deleted" toast with Undo (to `132:1385`) |

Sheets are full 393x852 frames carrying their own dimmed copy of the screen, wired with Navigate and a 0.2 s dissolve (overlay position cannot be set through the Plugin API). Local component left in the section: `events/dt-chip` `133:3078` (only the editors use it).

## Flow 6: Groups (`114:15`)

| # | Frame | Node | Purpose and wiring |
|---|---|---|---|
| 1 | `groups/settings/default` | `137:4184` | Copy of the Settings root. Start of "6 Groups". Groups row pushes the hub |
| 2 | `groups/hub/default` | `137:4199` | Family Care (Editor, 3 members), Create group, Join group. Create and Join open overlays, the row pushes the detail |
| 3 | `groups/hub/empty` | `137:4248` | Empty hub |
| 4 | `groups/hub/left-toast` | `137:4291` | Empty hub with the "Left group" toast. After 3 s to 3 |
| 5 | `groups/create/name-empty` | `138:4379` | Create sheet, field empty, Create disabled |
| 6 | `groups/create/name-filled` | `138:4449` | "Weekend Walkers" |
| 7 | `groups/create/name-creating` | `138:4519` | Loading. After 1.5 s to 8 |
| 8 | `groups/create/created` | `138:4600` | QR, code KQ7M2R, link, Share, Copy, Done (to 9) |
| 9 | `groups/detail/new` | `139:4678` | New group, you are Owner. Back to the hub; Invite opens `138:4600`; Leave opens `139:5105` (overlay) |
| 10 | `groups/join/code-empty` | `140:5765` | Code field empty. Field tap types a wrong code (to `148:6420`); Scan QR to 13; Cancel to the empty hub |
| 10b | `groups/join/code-filled-wrong` | `148:6420` | New (final pass). Wrong code XK92P9 typed, Join enabled. Join opens `code-error` |
| 11 | `groups/join/code-filled` | `140:5831` | Correct code XK92P4. Join to 14. Reached from `code-error` |
| 12 | `groups/join/code-error` | `140:5897` | "Code not found". Field tap to 11; Join to 14 |
| 13 | `groups/join/scan` | `140:5988` | Mock camera, `groups/torch`, Enter code instead, Cancel. After 6 s to 14 |
| 14 | `groups/join/joining` | `140:6025` | Loader. After 1.5 s to 15 |
| 15 | `groups/join/joined` | `140:6049` | "Joined Family Care", View group to 16 |
| 16 | `groups/detail/default` | `139:4583` | Family Care (Mom Owner, Alex Editor, You Editor). Invite opens 17, Leave opens 18 (overlays) |
| 17 | `groups/detail/invite-sheet` | `139:4836` | QR, code XK92P4, Share, Copy, Done |
| 18 | `groups/leave/confirm` | `139:4993` | "Leave Family Care?". Leave group goes to the left-toast hub |
| 19 | `groups/leave/last-owner` | `139:5105` | Only-owner variant: notice, Leave disabled. Reached from the Leave row on `groups/detail/new`; Cancel and scrim return to `139:4678` |

Create and Join sheets open as overlays over the hub; dismiss, forward and state changes use Navigate with Dissolve. Role chips and avatars use `chip/role` and `avatar/initial`. The Oak Clinic shared place reads "200 Oak Avenue, Boston" to match Places.

## Flow 7: Start navigation (`114:17`)

| # | Frame | Node | Purpose and wiring |
|---|---|---|---|
| 1 | `start-nav/home/default` | `139:5228` | Home copy, start of "7 Start navigation". Hero Directions opens 2 and every place pill opens 5 (overlays); gear opens Settings |
| 2 | `start-nav/sheet/event` | `139:5250` | "Starting directions" overlay: Dentist, Driving, ETA 18 min, Leave by 9:27, "Announcing: Heading to Dentist Appointment, at 123 Main St, Suite 400." Open in Apple Maps to 3; Cancel and scrim close. Opened from every Home copy and from Events detail Directions |
| 3 | `start-nav/handoff/event` | `139:5357` | "Opening Apple Maps…". After 1.5 s to 4; Cancel to Home |
| 4 | `start-nav/map/event` | `139:5441` | Mock map, ETA card, End to Home |
| 5 | `start-nav/sheet/place-pill` | `139:5287` | Same sheet for Gym (ETA 9 min, Leave by Now, Announce off). Open to 6. Opened from every place pill (the sheet always shows Gym) |
| 6 | `start-nav/handoff/place` | `139:5385` | After 1.5 s to 7 |
| 7 | `start-nav/map/place` | `139:5548` | Mock map for Gym, End to Home |
| 8 | `start-nav/sheet/event-google` | `139:5320` | State frame (Google Maps, Announce on). Not linked from Home |
| 9 | `start-nav/handoff/google` | `139:5413` | State frame. After 1.5 s to 4 |

Sheet Open navigates (not overlay) to the handoff, so the overlay closes.

## Flow 8: System (`114:19`, `114:21`, `114:23`)

Loading (`114:19`):

| # | Frame | Node | Purpose and wiring |
|---|---|---|---|
| 1 | `loading/launch` | `141:5054` | Start of "8 Loading". After 1.5 s to 2 |
| 2 | `loading/home/skeleton` | `141:5081` | Home skeleton. After 2 s to Home `123:71` |
| 3 | `loading/events/skeleton` | `141:5130` | Events skeleton. After 2 s to `123:578` |
| 4 | `loading/home/hero-updating` | `141:5220` | Hero in `updating`; the hero flips back after 2 s. Gear, Directions and pills wired |
| 5 | `loading/events/pull-to-refresh` | `141:5325` | Pulled list, "Updating events…". After 2 s to `123:578`. Entered from the Events lists (title tap or drag) |
| 6 | `loading/place-editor/saving` | `141:5377` | Place editor Save loading. After 1.2 s to `133:4195` |

Banners and toasts (`114:21`):

| Frame | Node | Purpose and wiring |
|---|---|---|
| `banners/components/all` | `141:5637` | Component sheet: every banner and toast variant |
| `banners/home/offline` | `141:5713` | Offline warning banner. Gear, Directions, pills wired |
| `banners/events/sync-failed` | `141:5898` | Error banner with Retry (to `123:578`) |
| `banners/home/location-off` | `141:5805` | Warning banner; Settings action pushes `132:879` |
| `toasts/maps-failed/before` | `141:5957` | Start of "9 Toasts". After 0.8 s opens `shown` `141:5984` (overlay), which closes after 3 s |
| `toasts/place-saved/before` | `141:6017` | Same pattern, `shown` `141:6066` |
| `toasts/event-deleted/before` | `141:6119` | `shown` `141:6170` (Undo closes) |
| `toasts/left-group/before` | `141:6225` | `shown` `141:6262` |

Confirmation sheets (`114:23`), all full-screen overlay frames built from `sheet/with-actions`; action, Cancel and scrim close. Status bar and home indicator were added to each in the final pass.

| # | Frame | Node | Kind | Opened from |
|---|---|---|---|---|
| 1 | `sheets/delete-event` | `141:6542` | destructive | none (Events uses its own `133:5860`) |
| 2 | `sheets/delete-place` | `141:6561` | destructive | Places edit "Delete place" |
| 3 | `sheets/unpin-place` | `141:6580` | primary | none (Places uses its own `133:4734`) |
| 4 | `sheets/leave-group` | `141:6599` | destructive | none (Groups uses its own `139:4993`) |
| 5 | `sheets/remove-calendar-account` | `141:6618` | destructive | Settings Calendars "Disconnect Google" |
| 6 | `sheets/turn-off-reminders` | `141:6637` | primary | Settings Reminders toggle |
| 7 | `sheets/discard-changes` | `141:6656` | destructive | none (Events uses `133:5722` and `148:6201`; copy mentions "this place") |

## Components (section `114:6`)

All are real components or component sets with colours bound to `Theme`, Inter, and text content exposed as properties; icons that vary use INSTANCE_SWAP.

| Name | Node | Variants / properties |
|---|---|---|
| `ph/<name>` and `ph/<name>-fill` (148 components, 74 icons) | grids `114:318` (Regular), `114:319` (Fill); e.g. `ph/house` `114:320` | 24 px, one vector bound to `color/text/primary`, constraints SCALE. Added in the final pass: `ph/flashlight` `145:6100`, `ph/flashlight-fill` `145:6102` |
| `sys/StatusBar` / `sys/HomeIndicator` | `117:14` / `117:28` | colours bound to `color/text/primary` |
| `nav/pill` | `121:105` | `selected` Places / Home / Events, `state` visible / hidden |
| `home/header` | `121:114` | prop `date`; gear 48x48 |
| `pill/place`, `pill/add-pin` | `121:139`, `121:152` | `state`, `pinned`; props `Label`, `icon` |
| `btn/pin` | `121:164` | `pinned` false / true |
| `hero/next-stop` | `121:219` | `state` default / updating / empty |
| `row/event`, `row/place`, `row/setting` | `121:236`, `121:254`, `121:272` | props as named |
| `btn` | `117:88` | `kind` primary / secondary / destructive / text x `state` default / pressed / loading / disabled |
| `toggle`, `segmented/4`, `segmented/3`, `row/radio`, `row/checkbox`, `chip`, `field` | `117:101`, `117:144`, `117:181`, `119:16`, `119:31`, `119:42`, `119:70` | interactive variants |
| `theme-card` | `124:609` | `scheme` x `selected` |
| `progress`, `nav/large-title`, `sheet/container` | `119:108`, `119:129`, `119:136` | |
| `banner`, `toast`, `skeleton` | `119:173`, `119:202`, `119:217` | `kind` info / success / warning / error (skeleton: line / pill / circle / hero / row) |
| Promoted in the final pass, group `components/Shared (final pass)` `145:6097` | | |
| `sheet/with-actions` | `141:6541` | `kind` destructive / primary; props `Title#141:0`, `Body#141:3`; nested `btn action`, `btn cancel` (label key `Label#117:0`) |
| `settings/row-toggle` | `131:798` | props `label`, `subtitle`, `Show subtitle`; badge colour and icon overridden per instance |
| `picker/icon-cell` | `132:1274` | 16 icons x `selected` |
| `row/suggestion` | `132:1319` | `state` default / pressed; props `Main#132:0`, `Secondary#132:3`. Merged from Places and Events |
| `sys/keyboard` | `132:1321` | 393x263 placeholder |
| `sheet/start-directions` | `137:4534` | `maps` Apple / Google x `announce` on / off; props `Destination`, `Address`, `Mode`, `ETA`, `Leave by`, `Announce` |
| `groups/qr-placeholder` | `138:4340` | 170 px decorative QR, constraints SCALE |
| `groups/torch` | `140:5985` | `on` false (`140:5979`) / true (`140:5982`); now built from the `ph/flashlight` icons |
| `chip/role` | `145:6119` | `role` Owner `145:6112` / Editor `145:6115` / Viewer `145:6118` (Viewer is new, not on a screen yet) |
| `avatar/initial` | `145:6126` | `size` 36 `145:6122` / 40 `145:6125`; text prop `Initial#145:0`; fill and initial colour overridden per person |
| Text style `text/section-label` | style id `S:6ffa33ea1169e90616c03fff977dc1e4559f7869,` | Inter Semi Bold 13, uppercase, 6% tracking, auto line height; colour stays on the text (`color/text/muted`). Applied to 80 plain section labels |

Still local: `events/dt-chip` `133:3078` (Events section). `events/suggestion-row` was removed after its three instances were swapped for `row/suggestion`.

## Final pass log

Promotion and swaps (each checked with a screenshot or bounds comparison):
- Moved 8 local components into Components: `sheet/with-actions`, `settings/row-toggle`, `picker/icon-cell`, `row/suggestion`, `sys/keyboard`, `sheet/start-directions`, `groups/qr-placeholder`, `groups/torch`. Existing instances stayed linked.
- `sheet/with-actions`: replaced the detached sheets in Places `133:4734` and Events `133:5722`, `133:5860` with instances. Title, body, button positions and sizes match the originals to 0.1 px. The Events sheets use Cancel overridden to the text kind and spacing 16 so they look as before.
- `row/suggestion`: the three Events suggestion rows now use the Places component (accent icon colour and 2 px text gap overridden on those instances). `events/suggestion-row` deleted.
- `groups/torch`: the local flashlight vectors were replaced by `ph/flashlight` / `ph/flashlight-fill` instances (same size and colours).
- New `chip/role` and `avatar/initial`: 31 plain frames in Groups and the left-group toast copy swapped for instances, all with identical bounds.
- New text style `text/section-label`: applied to 80 text layers; no size changed.
- Not swapped, because they are different designs: the Place editor "Pin to Home" row and the Events "All-day" row (outlined or plain rows with no icon badge) stay as local frames with a `toggle` instance, not `settings/row-toggle`.

Links wired (about 98 reactions, all destinations checked):
- Home gear to Settings root: 10 new (11 Home copies in total with the Settings one).
- Settings root Groups row to the hub `137:4199`: 1.
- Hero Directions to `139:5250` (overlay): 10 new (11 with the Start navigation Home).
- Place pills to `139:5287` (overlay): 40 new (41 with the existing Gym pill).
- Events detail Directions to `139:5250`: 2 (`133:5385`, `133:5605`). `133:5502` not linked (disabled).
- Places "Delete place" to `141:6561`: 1. Settings Reminders toggle to `141:6637`: 1. Settings Calendars Disconnect to `141:6618`: 1.
- Events create Cancel (filled and validation-error) to the new discard frame `148:6201`: 2, plus its own Discard and Keep editing: 2.
- Groups: code-empty field to `148:6420`, wrong-code Join to `code-error`, `detail/new` Invite and Leave, last-owner Cancel and scrim retargeted to `detail/new`: 6.
- Pull-to-refresh to `141:5325`: title tap on 4 Events lists (`123:578`, `132:1385`, `132:1480`, `132:1554`) and a drag reaction (Smart Animate) on the same 4 frames: 8.
- Care Team Check-in and Physical Therapy rows open the Dentist detail (stand-in): 6 on the Events section lists plus 4 on the Navigation Events frame (which also gained Dentist, US Holidays and "+": 3 more).
- Navigation Places `123:479` gained "+", the Gym row and the Gym pin (3), copied from `133:1779`; Navigation Events gained "+" (counted above).

Sweep fixes:
1. Pill selection: checked on every root frame, all match their section. No change.
2. Headers and gear: every Home copy has the header and gear; every pushed page has a large title. No change.
3. Oak Clinic pin: Home pills showed Oak Clinic pinned while the Places lists showed it unpinned and the two Places Home copies dropped the pill. Fixed: Oak Clinic row set to pinned in 8 Places list frames (`123:479`, `133:1779`, `133:4099`, `133:4195`, `133:4288`, `133:4592`, `141:6017`, `141:6066`), and Oak Clinic added to the Home copies `133:4387`, `133:4460` (row rescrolled so Library is visible; their pill taps re-placed).
4. Oak Clinic address in Groups (`120 Main Street, Boston`) now `200 Oak Avenue, Boston`, as in Places (4 frames).
5. Family Care roles: detail, hub, joined and leave frames agree (Mom Owner, Alex Editor, You Editor). The last-owner frame is a deliberate variant. No change.
6. Library place: same name, address and book icon in all frames. No change.
7. Literal colours: none outside the Branding card except the black dynamic island inside `sys/StatusBar` (device chrome) and the F1 icon artwork on the splash and launch loader (`#fff8f0`, copied from the Branding card). Two Components labels (`125:978`, `125:979`) with literal black text were bound to `color/text/primary`.
8. Status bar and home indicator: 13 overlay frames lacked them and got instances: `124:764`, `124:815`, `133:4734`, `139:5250`, `139:5287`, `139:5320`, `141:6542`, `141:6561`, `141:6580`, `141:6599`, `141:6618`, `141:6637`, `141:6656`.
9. Canvas notes that said "stub", "not wired" or "final pass" were rewritten (Settings, Places, Events, Groups); notes for the moved local components were removed.
10. Layout: the Components section grew to hold the promoted components (sections below moved down 1000 px); sections `7 Start navigation` and `System: Confirmation sheets` shrank to fit, and the latter moved down so it no longer overlaps Banners & toasts; `5 Events` widened to 9993 for the new frame.

## Designer calls

Earlier runs:
- Icons: 148 Phosphor SVGs uploaded as one sheet and split into components, ungrouped to one vector each (groups cannot carry SCALE constraints).
- `pill/place` `pinned=true` shows a pin mark (list contexts); Home pills use `pinned=false`. Home pills: Home, Gym, Pharmacy, Oak Clinic, then `+ Pin`, clipped so the fourth pill hints at scrolling.
- Pill tap areas are transparent frames over the instance (instance sub-layers are not reliable prototype sources).
- Secondary button = surface fill, `borderStrong` outline, accent label. Loading = spinner plus label; disabled = opacity 0.4. Pressed filled = `color/scrim` at 10%; row/pill/secondary/text pressed = `primarySoft`.
- Toast and banner colouring: info `primarySoft`; success and error `surface` with a status outline; warning `warningSoft`. Always icon plus text.
- Overlay prompts and sheets are full 393x852 frames with their own scrim (`color/alpha/scrim-54`), because overlay position is read-only in the Plugin API. System-alert buttons use the accent colour.
- `theme-card` added (onboarding step 6 and Settings Appearance). Coach mark is a dark bubble above the pill. Hero in Earth / Dark is the light-peach card with dark text.
- Settings: 7 rows in one stack with right-aligned values; reminders lead time as 5 chips; notification state is a status row (granted) or a warning banner (denied); account state is text in the row label; Appearance shows only theme, mode and 24-hour; large-text frame is scaled sizes, not Dynamic Type.
- Places: sheet editor drawn over a dimmed list, 4x4 icon grid of 16 icons (no preselected cell), pin from the editor and from the list both end last in the Home row, new place "Library, 700 Boylston St, Boston, MA", the Gym row and pin are the only wired rows, edit sheet has a red text "Delete place".
- Events: sheets are frames with their own dimmed screen (Navigate + dissolve); Save/Cancel as header text buttons; Save disabled until a title exists; editor order Title, Location, date card, Calendar, Travel mode, Notes; compact date/time picker approximation; read-only detail uses US Holidays with Directions disabled; calendar dots Personal blue, Work green, Family Care cyan, US Holidays slate.
- Groups: roles Owner / Editor / Viewer (from the code and spec G-R4); demo Family Care with you as Editor so the normal Leave path exists; Join drawn from the empty hub, Create from the hub with Family Care; action buttons pinned at the bottom of the hub; code shown 28 to 32 px Bold with 12% tracking; sole-owner notice has icon plus text; camera mock is flat colour.
- Start navigation: only the Gym pill had a sheet before; handoff screen is plain (no dimmed Home); mock map blocks in cream, route `accent/fill`; Announce line "Announcing: Heading to Dentist Appointment, at 123 Main St, Suite 400."; End uses the destructive button kind; Calendar disconnect sheet uses the `calendarDisconnect*` copy; discard sheet's second button is "Keep editing".
- Banners push content down (auto layout); skeleton frames are static.

Final pass:
- All place pills open the Gym sheet (`139:5287`) because only one place sheet exists; the sheet always shows Gym. Pills that are mostly off screen (Oak Clinic at 23 px visible) keep a tap area of the visible part; pills with under 20 px visible (the Home pill in the Places Home copies, the Oak Clinic pill at 1.3x text) are not wired.
- Gear, Directions and pills are wired on the large-text and dark Home frames too, so every Home copy behaves the same.
- Settings Calendars: there was no way to disconnect, so a red text button "Disconnect Google" was added below the Calendars section (cloned from the Places "Delete place" button).
- Settings Reminders: the toggle opens the confirmation sheet; the sheet's "Turn off" only closes it, so the toggle stays on in the prototype.
- Events: "create" discard sheet is its own frame (`148:6201`) because the existing discard sheet is tied to the edit flow. Rows without their own detail open the Dentist detail as a stand-in.
- Pull to refresh: title tap plus a drag reaction on the Events lists. "On drag" accepts only Smart Animate (Dissolve is rejected by the API), so the drag uses Smart Animate; the tap uses Dissolve.
- Groups: the wrong-code path is a new frame `groups/join/code-filled-wrong`, so the typed-code route always fails once (XK92P9, "Code not found") and the user corrects it (XK92P4) before joining; the direct happy path is via Scan QR. `detail/new` Invite opens the created screen (it says "Group created") and Leave opens the last-owner variant (drawn on Family Care, see uncertain items).
- The eight promoted-component names were kept as built (for example `settings/row-toggle` rather than `row/toggle`).
- `chip/role` includes a Viewer variant (same outline style as Editor) although no screen shows a Viewer.

## NEW TOKEN?

- Type scale: no text styles existed apart from the new `text/section-label`; other sizes are used directly (34 / 32 / 30 / 22 / 20 / 17 / 16 / 15 / 14 / 13 / 12). Proposal: text styles for the rest.
- Spacing and radius: no variables; literals used (radius 8, 10, 12, 14, 16, 22, 24, 28, 40; gaps 4 to 24; 16 screen margin).
- Pressed overlay: `color/scrim` at 10% as node opacity; dark mode should use `onAccent` at 12% (tokens.md section 5), not modelled per mode.
- Toast and sheet shadows: toast reuses `color/alpha/nav-shadow` (0.18); the Events sheet shadow is a literal black effect.
- Black for the status bar dynamic island is a literal.

## Open questions for Marcus

1. Events all-day toggle: spec D3 removed it, but v2 draws it (off in every editor frame; the on state with date-only chips is not drawn). Keep or remove?
2. Blank title: Save is disabled in v2 (Save stays disabled until there is a title), but the R29 spec shows an error. Which one?
3. Groups, last owner leaving: no owner-transfer screen exists. Options: add a members and role screen, or change the sheet copy to "Delete the group instead".
4. Whether Owner / Editor / Viewer roles are shown to users (v2 shows role chips and "Editor · 3 members"; the brief does not mention roles).

## Uncertain / approximated

- Inter stands in for SF Pro. Large text (1.3x) is scaled sizes, not real Dynamic Type; only Home and the Settings root have it.
- Timers (1.5 s, 1.2 s, 0.8 s, 2 s, 3 s, 5 s, 6 s) were entered in seconds through the Plugin API; confirm they read as seconds in prototype mode.
- Home has an After-delay 5 s to the idle frame. With an overlay open (Directions or a place pill sheet) it may still fire and replace the overlay; check in prototype mode.
- Navigating from an open overlay (sheet Open to the handoff, Groups dismiss and forward Navigate) should close the overlay; check in prototype mode. The toast overlays use After delay then Close; check the base frame's delay does not re-fire.
- "On press" is used for pressed states; verify the revert on release.
- The drag reaction on the Events lists (Smart Animate) may also fire on ordinary scroll-like drags and may not animate smoothly between the list and the pulled list.
- Exclusive selection (radio rows, theme cards, chips, icon cells) is not modelled; each control toggles alone. Theme cards and Light/Dark/System do not re-theme the prototype.
- Settings Reminders toggle only opens the confirmation sheet; "Turn off" closes it without flipping the toggle. The other confirmation sheets also only close on their action.
- Settings Calendars "Disconnect Google" was added by the final pass; the other accounts have no equivalent.
- The last-owner variant is drawn on Family Care (You Owner, 3 members, "Make someone else owner first") but now opens from the one-member Weekend Walkers group, so the backdrop names a different group. Question 3 decides what this screen should say.
- `groups/detail/new` Invite shows the "Group created" screen. Share and Copy have no target (system share sheet, clipboard).
- Keyboard is a placeholder; typing is simulated by tapping a field. Places and Events editors never show the keyboard except `places/editor/add-typing`.
- The place-pill sheet always shows Gym; four of the confirmation sheets (`141:6542`, `141:6580`, `141:6599`, `141:6656`) have no opener because the flows use their own local sheets. The discard sheet copy says "place".
- Frames not reachable from any link by design (state frames): the two large-text frames, the dark Home, Reminders permission-denied, Places empty, the Google start-nav sheet, skeletons, hero-updating, saving, banners, and the toast "before" frames other than the ninth start.
- Pill blur and Reduce Transparency are not drawn; skeletons are static (no shimmer); Phosphor glyphs stand in for the Apple, Google and Microsoft marks.
- Overlay position and background options are read-only in the Plugin API; overlays rely on Figma's defaults for full-size frames.
- Dark-mode checks: only the dark Home was inspected visually; component sets are in Earth Light.
- `figma.currentPage.flowStartingPoints` holds exactly the nine entries above. Cloning a frame copies its starting point, so re-check the list after any future clone.

## Decision log

- Decided in the brief: floating pill Places | Home | Events, F1 logo, four themes, Settings via the Home gear, Groups from Settings.
- Open (Marcus): the four questions above.

## R0-4 changes (2026-11-16)
The v2 page was updated against `spec.md` §13: 31 FIGMA CHANGE items, the accessibility vetoes, and the component asks. Three canvas-designer agents worked in parallel, followed by a component pass. Their per-agent notes, with every new frame and component id, are kept as:
- `r04-a.md`: Components, System and Start navigation. Covers the hero ETA states and `scrim-20` chip, persistent toast, 48 dp hit areas, `progress` total=6, `row/radio` logo slot, `row/checkbox` read-only, `nav/pill`/`pill/place` 1.3× and the AC hero; also removal of the mock map, the new confirmation sheets, and the F1 SVG export.
- `r04-b.md`: Onboarding, Settings and Groups. Covers the Notifications step, "n of 6", calendar sign-in states, default calendar, Always show navigation, delete-group for owners, role-limited detail, and scan-to-prefill join.
- `r04-c.md`: Navigation, Places, Events and Assisted Care. Removes the all-day row and Notes, adds the read-only calendar on edit, native-picker placeholders, Places search and shared section, the pick-a-place sheet, the read-only Home detail, and a new Assisted Care section.

**Prototype starting points:** 1 Onboarding … 9 Toasts, plus **10 Assisted Care** (`156:11487`).

**Branding:** SVG masters are in `assets/branding/` (`f1-icon-light.svg`, `f1-icon-dark.svg`, `f1-mark.svg`).

**Not checked:** none of this was clicked through in prototype mode.
