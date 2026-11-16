# v2: workflow 7 Start navigation and System screens, flow notes

Run: v2 batch B, agent "Start navigation + system screens". Sections on page `v2`: `7 Start navigation` (`114:17`), `System: Loading` (`114:19`), `System: Banners & toasts` (`114:21`), `System: Confirmation sheets` (`114:23`). Brief: `docs/design/v2/brief.md`. Merge into `flow.md` in the PM's final pass.

Link base: `https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=<id>` (use `-` for `:` in URLs). Prototype base: `https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=<id>&starting-point-node-id=<id>`.

Sections: [7 Start navigation](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=114-17), [Loading](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=114-19), [Banners & toasts](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=114-21), [Confirmation sheets](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=114-23).

## Prototype links

- Flow starting point "7 Start navigation" (Home copy): https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5228&starting-point-node-id=139-5228
- Loading (no flow starting point added; start at the launch frame): https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5054&starting-point-node-id=141-5054
- Events skeleton: https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5130&starting-point-node-id=141-5130
- Toast "Couldn't open Maps": https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5957&starting-point-node-id=141-5957
- Toast "Place saved": https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6017&starting-point-node-id=141-6017
- Toast "Event deleted · Undo": https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6119&starting-point-node-id=141-6119
- Toast "Left group": https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6225&starting-point-node-id=141-6225
- Banner in context, location off (Settings action pushes Settings root): https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5805&starting-point-node-id=141-5805

The confirmation sheets are overlay frames with no opener inside this run, so they only click through once another flow opens them (see cross-link stubs).

## 7 Start navigation (`114:17`)

Local component: `sheet/start-directions` `137:4534` (4 variants: `maps` Apple / Google x `announce` on / off; text props `Destination`, `Address`, `Mode`, `ETA`, `Leave by`, `Announce`; the nested button label is "Open in Apple Maps" or "Open in Google Maps" per variant).

| # | Frame | Node | Purpose and wiring |
|---|---|---|---|
| 1 | `start-nav/home/default` | `139:5228` | Copy of Home `123:71`, starting point "7 Start navigation". Idle auto-link removed. Tap on hero Directions opens frame 2 (overlay); tap on the Gym pill opens frame 5 (overlay). Places and Events pills keep the Navigation targets |
| 2 | `start-nav/sheet/event` | `139:5250` | "Starting directions" sheet over a scrim (overlay): Dentist Appointment, 123 Main St, Suite 400; Mode Driving, ETA 18 min, Leave by 9:27; "Announcing: Heading to Dentist Appointment, at 123 Main St, Suite 400." (Announce on); primary "Open in Apple Maps" goes to 3; Cancel and scrim close |
| 3 | `start-nav/handoff/event` | `139:5357` | "Opening Apple Maps…", progress bar. After delay 1.5 s goes to 4 (dissolve 0.3 s); Cancel returns to Home |
| 4 | `start-nav/map/event` | `139:5441` | Mock map: soft grid of blocks, park, water, route in `accent/fill`, destination pin, current-location dot, "Maps app (mock)" chip, bottom card (Arrive 9:45 AM, ETA 18 min, Distance 6.4 mi, End). End goes to Home |
| 5 | `start-nav/sheet/place-pill` | `139:5287` | Place-pill entry: the same sheet for Gym (88 Fitness Way, Boston; ETA 9 min; Leave by "Now"), Announce off. Open goes to 6 |
| 6 | `start-nav/handoff/place` | `139:5385` | "Opening Apple Maps…", "Heading to Gym". After delay 1.5 s goes to 7 |
| 7 | `start-nav/map/place` | `139:5548` | Mock map for Gym (Arrive 9:09 AM, 9 min, 2.1 mi). End goes to Home |
| 8 | `start-nav/sheet/event-google` | `139:5320` | State frame: Google Maps variant, Announce on. "Open in Google Maps" goes to 9. Not reachable from Home |
| 9 | `start-nav/handoff/google` | `139:5413` | State frame: "Opening Google Maps…". After delay 1.5 s goes to the event map (4) |

## System: Loading (`114:19`)

| # | Frame | Node | Purpose and wiring |
|---|---|---|---|
| 1 | `loading/launch` | `141:5054` | Launch loader: F1 Earth light icon (cloned from the splash frame), progress bar, "Loading your day…". After 1.5 s goes to 2 |
| 2 | `loading/home/skeleton` | `141:5081` | Home skeleton from the `skeleton` component (header lines, gear circle, four pills, hero, section label, two rows) with the real floating pill. After 2 s goes to Home `123:71` |
| 3 | `loading/events/skeleton` | `141:5130` | Events list skeleton (copy of the Events frame with the list replaced by skeletons). After 2 s goes to Events `123:578` |
| 4 | `loading/home/hero-updating` | `141:5220` | Home copy with the hero in `updating` ("Updating travel time…"). The hero's own After delay (2 s) flips it back to default |
| 5 | `loading/events/pull-to-refresh` | `141:5325` | Events copy with the list pulled down 72 px and an indicator ("Updating events…"). After 2 s goes to Events `123:578` |
| 6 | `loading/place-editor/saving` | `141:5377` | Copy of `places/editor/add-saving` (`133:2370`): Save button in the loading state, Cancel disabled. Keeps the copied After 1.2 s to the Places result `133:4195` |

## System: Banners & toasts (`114:21`)

Row 1 (banners):

| Frame | Node | Purpose and wiring |
|---|---|---|
| `banners/components/all` | `141:5637` | Component sheet: every `banner` variant (info, success, warning, error) and every `toast` variant, plus a toast with an action |
| `banners/home/offline` | `141:5713` | Home with an offline warning banner ("You're offline", no action) between the header and the pills |
| `banners/events/sync-failed` | `141:5898` | Events with an error banner "Calendar sync failed" and Retry. Retry goes to Events `123:578` |
| `banners/home/location-off` | `141:5805` | Home with a warning banner "Location is off" and a Settings action. Settings pushes Settings root `132:879` |

Row 2 (toasts, each a pair: `before` opens the `shown` frame as an overlay after 0.8 s, `shown` closes itself after 3 s; the `shown` frame is a full-screen copy of the screen with the toast, so the toast "appears" over the base):

| Toast | Before | Shown |
|---|---|---|
| "Couldn't open Maps" (error, Try again) over the handoff | `toasts/maps-failed/before` `141:5957` | `toasts/maps-failed/shown` `141:5984` |
| "Place saved" (success) | `toasts/place-saved/before` `141:6017` (Places list) | `toasts/place-saved/shown` `141:6066` (copy of `133:4195`, with the new Library row) |
| "Event deleted · Undo" (info) | `toasts/event-deleted/before` `141:6119` (copy of `132:1385`) | `toasts/event-deleted/shown` `141:6170` (copy of `132:1622`; Undo closes the overlay) |
| "Left group" (info) | `toasts/left-group/before` `141:6225` (copy of `137:4199`) | `toasts/left-group/shown` `141:6262` (copy of `137:4291`) |

## System: Confirmation sheets (`114:23`)

Local component: `sheet/with-actions` `141:6541` (`kind` destructive / primary; text props `Title`, `Body`; nested buttons `btn action` and `btn cancel`, set their labels with `setProperties({'Label#117:0': ...})` on the nested instance). Each frame is a full-screen overlay (393x852, scrim fill, sheet at the bottom); action, Cancel and scrim close the overlay.

| # | Frame | Node | Kind | Copy |
|---|---|---|---|---|
| 1 | `sheets/delete-event` | `141:6542` | destructive | "Delete event?" / `This removes "Dentist Appointment" from your calendar.` / Delete event, Cancel |
| 2 | `sheets/delete-place` | `141:6561` | destructive | "Delete Gym?" / "It will be removed from Places and unpinned from Home." / Delete place, Cancel |
| 3 | `sheets/unpin-place` | `141:6580` | primary | "Unpin from Home?" / "Gym stays in Places. It just won't show on your Home screen." / Unpin, Cancel |
| 4 | `sheets/leave-group` | `141:6599` | destructive | "Leave Family Care?" / "You'll stop seeing its shared places and events." / Leave group, Cancel |
| 5 | `sheets/remove-calendar-account` | `141:6618` | destructive | "Disconnect Google?" / "Its events will be removed from NavigateMyDay. Your calendar isn't changed." / Disconnect, Cancel |
| 6 | `sheets/turn-off-reminders` | `141:6637` | primary | "Turn off leave-by alerts?" / "You won't get a reminder before it's time to leave." / Turn off, Cancel |
| 7 | `sheets/discard-changes` | `141:6656` | destructive | "Discard changes?" / "Your edits to this place won't be saved." / Discard, Keep editing |

## Designer calls

- Overlay sheets and toast frames are full-size 393x852 frames (scrim fill for sheets), as in Places and onboarding, because overlay position is read-only in the Plugin API.
- Sheet and handoff wiring: the sheet's Open button navigates (not overlay) to the handoff, which closes the sheet.
- Place-pill entry: only the Gym pill is wired. Home, Pharmacy and Oak Clinic would open the same sheet with their own data. The place sheet uses Announce off and "Leave by: Now" so the two variants both appear in the flow. Place name and address come from the Places list ("88 Fitness Way, Boston"), ETA 9 min is invented.
- Announce line: "Announcing: Heading to Dentist Appointment, at 123 Main St, Suite 400." follows the arb pattern `announceDestinationNamed` ("Heading to {name}, at {address}.") with the event title as the name (the work order sample said "Dentist"). The "Announcing:" prefix is new copy.
- Handoff: plain screen (accent badge with navigation arrow, title, destination, static progress bar, Cancel). It does not show the dimmed Home behind it.
- Mock map: blocks as cream rounded squares on the `background` colour, `badge/green` park and `badge/blue-light` water at node opacity, route as a 7 px `accent/fill` vector with a `surface` casing, `badge/blue` location dot. A status scrim keeps the status bar legible. The "Maps app (mock)" label is a chip; the brief's "Opens in Apple Maps / Google Maps per the setting" is carried by the handoff title and the Open button instead.
- Map card: End uses the destructive button kind. Arrival 9:45 AM and 6.4 mi are demo numbers (now = 9:00, leave by 9:27, ETA 18 min).
- Calendar account sheet: copy follows the existing `calendarDisconnect*` strings ("Disconnect Google?") instead of "Remove account"; the frame keeps the brief's name `remove-calendar-account`. Body shortened.
- Discard sheet: the secondary button says "Keep editing" instead of "Cancel" to avoid Cancel / Discard ambiguity.
- Unpin and "turn off reminders" use the primary button (reversible); deletes, leave and disconnect use destructive.
- Banners in context: offline has no action; error and location banners keep their action. Banners push the content down (auto layout), so the last Later today row slides under the floating pill, as it would when scrolling.
- Banner/toast copy: banner "You're offline" / "Showing saved events and places." (arb `eventsOffline` is "Offline · Showing saved events", shortened to the banner pattern); "Calendar sync failed" / "Couldn't update your events."; "Location is off" / "Turn it on for live travel time."; toast "Couldn't open Maps" with action "Try again" (arb `mapsOpenFailed` is the long form).
- Toast overlays: the `shown` frames are copies of the Places, Events and Groups frames that already carry the toast (built by those runs), with taps removed, so the toast shows over the same screen as in those flows. Where the earlier run used the info kind for "Event deleted" and "Left group", the copy keeps it.
- Skeleton frames use the `skeleton` row kind, which has a leading circle, also for Events rows (event rows have no leading icon). Static, no shimmer.
- Home copies in Loading and Banners keep their component interactions (pressed states, hero Change to).

## Cross-link stubs (final pass)

- Events detail Directions (`events/detail/default` `133:5385`, `events/detail/read-only` `133:5502`, `events/detail/updated` `133:5605`): the Directions button has no target. Wire it as an overlay to `start-nav/sheet/event` `139:5250` (the sheet content is the Dentist event).
- Places / Home place pills on the other Home copies (`4 Places`, `3 Settings`, Navigation): wire pills as overlay to `start-nav/sheet/place-pill` `139:5287` if wanted.
- Home Directions on the Navigation Home `123:71` and other Home copies: overlay to `139:5250`.
- Confirmation sheets to open as overlays from: delete event (Events detail Delete, `events/delete/confirm` `133:5860` is Events' own version), delete place (Places edit "Delete place" `tap:delete` in `133:4592`), unpin place (Places pin tap currently opens Places' own `133:4734`; both exist), leave group (Groups leave confirm `139:4993` is Groups' own version), disconnect (Settings Calendars), turn off reminders (Settings Reminders toggle off), discard changes (Places and Events editors Cancel when changed; Events has `events/editor-edit/discard-confirm` `133:5722`). The final pass decides whether to replace those local sheets with `sheet/with-actions` instances.
- The mock map and the handoff could be the target of event detail Directions (via the sheet), nothing else needed.
- Pull-to-refresh frame (`141:5325`) has no entry: the Events list has no trigger for it.

## SHARED? (built locally, not added to Components)

- `sheet/with-actions` `141:6541`: confirmation sheet with action, Cancel, destructive / primary kinds. Expected by Places (`133:4734` unpin) and Events (`133:5722`, `133:5860`) which each built a detached sheet.
- `sheet/start-directions` `137:4534`: starting-directions sheet (4 variants).
- A mock-map frame builder (blocks, route, pin, card) could become `map/mock` if more map views are needed.
- Overlay toast pattern (before frame opens a `shown` overlay after 0.8 s, which closes after 3 s) could be documented for all flows.

## NEW TOKEN?

- None. All colours bound to `Theme` variables. Node opacity (park 0.3, water 0.45, halo 0.2, status scrim 0.92) is set on the node, because opacity set on a variable-bound paint was not rendered.
- Literal sizes only: radius 8, 12, 14, 28; map block 66 with 14 gaps.

## Uncertain / approximated

- After delay values (1.5 s, 2 s, 0.8 s, 3 s) are entered in seconds through the Plugin API; confirm in prototype mode.
- Navigating from an overlay (sheet Open to the handoff) should close the overlay; check in prototype mode.
- Toast overlays use "After delay then Close". Check that the base frame's After delay does not re-fire after the overlay closes (it should not).
- Overlay position is Figma's default for a full-size frame; backgrounds are drawn in the frames.
- The auto-created "Flow 1" starting points on frames with an After delay were removed, so only "7 Start navigation" is mine on the page list. The Loading flow and toast flows start through the prototype links above.
- Retry on the sync-failed banner jumps to the plain Events list (stands for a successful retry); the banner tap area is a 77x76 frame over the action.
- Inter stands in for SF Pro. Dark mode and large text are not drawn for these frames.
- The component sets `sheet/start-directions` and `sheet/with-actions` have a transparent background in their set frame; the surface fill sits on each variant.
- Event "ETA 18 min" and Leave by 9:27 on the sheet are static text, not tied to the hero.

## Decision log

None open.
