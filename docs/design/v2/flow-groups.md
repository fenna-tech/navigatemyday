# v2: workflow 6 Groups, flow notes

Run: v2 batch B, agent "Groups". Section `6 Groups` (`114:15`, widened to 9800x1160): https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=114-15

Prototype (starting point "6 Groups", Settings root copy): https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=137-4184&starting-point-node-id=137-4184

Frame link base: `https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=<id>` (use `-` for `:`). Merge this file into `flow.md` in the PM's final pass. Not committed (parallel run).

Sources: `docs/design/v2/brief.md` (Groups), `docs/design/groups/spec.md` (roles Owner/Editor/Viewer, invite URL `https://fenna.tech/join/<CODE>`, code input 4 to 12 letters and digits, create/join/leave rules G-R8 to G-R13, G-R29, G-R34, G-R37), `lib/l10n/app_en.arb` (`qrScan*`, `invite*`, `groupsFailure*` strings).

## Frames (storyboard order, left to right, four labelled clusters)

### Entry and hub
| # | Frame | Node | Purpose |
|---|---|---|---|
| 1 | `groups/settings/default` | `137:4184` | Copy of Settings root (`132:879`). The Groups row pushes the hub. Flow starting point "6 Groups" |
| 2 | `groups/hub/default` | `137:4199` | List of your groups (Family Care, Editor, 3 members), Create group (primary) and Join group (secondary) pinned at the bottom |
| 3 | `groups/hub/empty` | `137:4248` | Empty hub: illustration, "No shared groups yet", Create and Join |
| 4 | `groups/hub/left-toast` | `137:4291` | Empty hub with the "Left group" `toast` (info). After 3 s dissolves to the empty hub |

### Create group
| # | Frame | Node | Purpose |
|---|---|---|---|
| 5 | `groups/create/name-empty` | `138:4379` | Overlay sheet over the hub: `field` empty (placeholder), Create disabled |
| 6 | `groups/create/name-filled` | `138:4449` | Field filled ("Weekend Walkers"), Create enabled |
| 7 | `groups/create/name-creating` | `138:4519` | Create button in loading state, Cancel disabled. After 1.5 s goes to Created |
| 8 | `groups/create/created` | `138:4600` | "Group created": decorative QR, code KQ7M2R, link, Share invite, Copy link, Done |
| 9 | `groups/detail/new` | `139:4678` | Detail of the new group (you are Owner, 1 member), empty shared places and events |

### Join group
| # | Frame | Node | Purpose |
|---|---|---|---|
| 10 | `groups/join/code-empty` | `140:5765` | Overlay sheet over the empty hub: invite code `field` empty, Join disabled, Scan QR code, Cancel |
| 11 | `groups/join/code-filled` | `140:5831` | Code XK92P4 entered, Join enabled |
| 12 | `groups/join/code-error` | `140:5897` | Field error state, helper "Code not found" (icon + text) |
| 13 | `groups/join/scan` | `140:5988` | Mock camera: scan box, `groups/torch` flashlight toggle, "Enter code instead", Cancel. After 6 s a code is "found" and Joining starts |
| 14 | `groups/join/joining` | `140:6025` | Loader ("Joining group", "Checking your invite code."). After 1.5 s goes to Joined |
| 15 | `groups/join/joined` | `140:6049` | "Joined Family Care", "You're an Editor. 3 members.", View group |

### Group detail and leave
| # | Frame | Node | Purpose |
|---|---|---|---|
| 16 | `groups/detail/default` | `139:4583` | Family Care (you are Editor): Members with role chips, "Invite members" row, Shared places, Shared events, Leave group row |
| 17 | `groups/detail/invite-sheet` | `139:4836` | Overlay: QR, code XK92P4, link, Share invite, Copy link, Done |
| 18 | `groups/leave/confirm` | `139:4993` | Overlay: "Leave Family Care?", "You'll lose access to shared places and events.", Leave group (destructive), Cancel |
| 19 | `groups/leave/last-owner` | `139:5105` | Variant over a detail where you are the only Owner: "Make someone else owner first" notice, Leave group disabled, Cancel |

Local components, to the right of the frames: `groups/qr-placeholder` `138:4340`, `groups/torch` set `140:5985` (variants `on=false` `140:5979`, `on=true` `140:5982`).

## Wiring

- Settings copy: Groups row (instance) pushes the hub (Push left 0.3 s). Other rows keep the links cloned from the Settings root and lead into the Settings section.
- Hub (default, empty, left-toast): back chevron `tap:back` pushes the Settings copy (Push right). Create opens `name-empty`, Join opens `code-empty`, both as Overlay (Dissolve 0.2 s). The Family Care row (default hub only) pushes the detail.
- Create sheets: tap the field in `name-empty` goes to `name-filled` (simulates typing). Create in `name-filled` goes to `name-creating`, which auto-advances to `created`. Cancel and the scrim area (`tap:dismiss`) go to the default hub. `created`: Done goes to `groups/detail/new`. Share invite and Copy link have no target (system share sheet and clipboard).
- Detail: back goes to the default hub (Push right, explicit, so it works after either Create or Join). "Invite members" opens the invite sheet, Leave group opens the confirm sheet (Overlay). Sheet buttons Done, Cancel and the scrim return to the detail. Confirm "Leave group" goes to `hub/left-toast`.
- `hub/left-toast` after 3 s dissolves to `hub/empty`. Back from `hub/empty` goes to Settings, so there is no loop.
- Join sheets: field tap in `code-empty` goes to `code-filled`, in `code-error` back to `code-filled`. Join (filled or error) goes to `joining` then `joined`. Scan QR code goes to `scan`. Cancel and scrim go to the empty hub. Scan: Cancel goes to the empty hub, "Enter code instead" goes to `code-empty`, the torch toggles on click (component Change to), 6 s later it goes to `joining`. `joined`: View group goes to `groups/detail/default`.
- Dismiss, forward and state changes use Navigate with Dissolve (explicit destinations, so they behave the same whether a frame was reached as an overlay or as a screen). Only the opening of sheets uses Overlay.

## Cross-link stubs

- Settings Groups row now has a target (this section). The original `132:879` Groups row in the Settings section still has none; the PM should wire it to `137:4199` (hub default) in the final pass, or point it at this copy.
- Settings root value "1 group" matches the hub (Family Care only). If a second group is created, the value would read "2 groups" (not drawn).
- No target: shared place and shared event rows (Places and Events screens), Share invite (system share sheet), Copy link, member rows.
- Group detail has no link yet to Places or Events for the group's items. The Events "shared" badge or filter is not designed.

## Designer calls

- Roles follow the code: Owner / Editor / Viewer (spec G-R4, G-R31). The brief and work order say "admin". The last-admin variant therefore reads "Make someone else owner first". If Marcus wants "admin", change the labels in `groups/leave/last-owner` and the role chips.
- Demo data: Family Care, you are Editor (the fixture has you as owner; Editor was chosen so the normal Leave path exists), members Mom (Owner), Alex (Editor), You (Editor), one shared place (Oak Clinic) and two events (Cardiology Checkup 10:00 to 11:30, Pharmacy Pickup 1:00 to 1:30 PM), from `FakeGroupsRepository`.
- Storyboard order: the Join flow is drawn from the empty hub (so "Joined Family Care" is coherent), the Create flow from the hub with Family Care, Leave ends on the empty hub. Every sheet frame carries its own copy of the hub or detail behind the scrim, so tapping Join from the default hub shows the empty hub behind the sheet (backdrop mismatch). Same for Create from the empty hub.
- Hub design: action buttons pinned at the bottom (thumb reach) instead of the "+" in the bar; `nav/large-title` instance with the action hidden. Group row: initial avatar, name, "Role · N members" (never "1 members": "1 member" is used on the new group), caret.
- The old hub's "Join as viewer" switch is not shown. The joiner's role is Editor by default (G-R11); a viewer option is a product question.
- Create sheet copy is new: "Give your group a name. You will get an invite code next." Join: "Enter the invite code from the group's invite screen." Created: "Group created" and "<name> is ready. Invite people with this code." Joining/joined: "Joining group", "Checking your invite code.", "Joined Family Care", "You're an Editor. 3 members." Notice: "Make someone else owner first" (warning icon + text, not colour alone).
- Invite code shown as 28 to 32 px Bold with 12% tracking, uppercase; example codes avoid I, O, 0, 1 (G-R35). Invite URL line `fenna.tech/join/<CODE>` per G-R29.
- Detail fits one 393x852 screen without scrolling: members card, places card, events card, leave card. "Rotate join code" is Owner only (G-R30) and appears in none of the drawn sheets (the invite sheet is the Editor view). Day sheet is gone (spec decision).
- Sole-owner leave: for the one-member new group, Leave is drawn on `groups/detail/new` but not wired.
- Camera mock: dark `color/text/primary` background with `color/alpha/on-fill-20` tint, scan box outline `color/on-accent` (4 px, radius 28), status bar and home indicator recoloured to `on-accent`. Torch off = 20% cream fill and ring, on = solid cream with filled icon.
- Sheets are built from `sheet/container` detached (so extra content fits), not edited in Components. Overlay frames are full 393x852 with their own scrim (`color/alpha/scrim-54`), like the onboarding prompts.
- Large-text frame: not built for Groups in this run.
- Section widened from 3000 to 9800 wide (height 1160 unchanged); frames start at y 180 with cluster labels at y 110 and small notes at y 1050.

## SHARED?

- `groups/qr-placeholder` (`138:4340`): 170 px decorative QR (finder squares plus pseudo-random modules, constraints SCALE). Likely reused by Assisted Care or share flows. The real QR comes from `qr_flutter`.
- `groups/torch` (`140:5985`): flashlight toggle (on/off). Needs two Phosphor icons that are not in the Components set: `flashlight` and `flashlight-fill`, imported from `@phosphor-icons/core` as local vectors inside this component. Suggest adding `ph/flashlight`, `ph/flashlight-fill` to Components.
- Sheet with content: `sheet/container` has only title and body text, so every sheet with fields or buttons needs a detach. Suggest a sheet component with a content slot, or a variant with an actions area.
- Section label (13 px Semi Bold, uppercase, 6% tracking, muted) is plain text again (also suggested in Settings).
- Role chip (Owner filled with `accent/soft`, Editor/Viewer outlined) and the avatar-initial circle are plain frames in the detail. Candidate components `chip/role` and `avatar/initial`.
- `settings/row-toggle` was not needed here.

## NEW TOKEN?

- None new. Used `color/alpha/on-fill-20` for the camera tint and torch-off fill, `color/alpha/scrim-54` for sheet scrims, `color/status/warning-soft` for the owner notice, `color/badge/*` for avatars and item badges. Spacing and radius are literals (sheet radius 28, cards 14, pills 100).

## QUESTION

- Owner transfer: nothing in the app lets an owner promote another member (spec Q11 and "Owner transfer, member role change" are out of scope). The last-owner sheet tells people to "make someone else owner first" but there is no screen for it. Decide: add a members/role screen, or change the copy to "Delete the group instead" for a sole owner.
- Are the Editor and Viewer roles shown to users? The spec maps them to `canEdit`; the brief's Groups text does not mention roles.

## Uncertain / approximated

- Inter stands in for SF Pro. The QR is decorative and not scannable.
- The camera "feed" is flat colour; no flashlight or camera permission-denied states are drawn (strings `qrScanPermissionDenied*` exist).
- Prototype timings (1.5 s creating, 1.5 s joining, 3 s toast, 6 s scan) are entered in seconds; confirm they read as seconds in prototype mode, like the earlier runs.
- Overlays open as Overlay with Dissolve; the frames are full screen so overlay position settings do not matter. Dismiss uses Navigate to the base frame; confirm in prototype mode that navigating from an open overlay closes it.
- `groups/join/code-error` and `groups/leave/last-owner` are canvas variants: nothing links into them. Typing is simulated by tapping the field (empty to filled); there is no keyboard mock.
- Text fields use the existing `field` component with its own empty-to-focused Change to underneath the `tap:field` hotspot; the hotspot wins, so the focused state is never shown.
- A "Flow 1" starting point appeared on the page during the batch (`141:5054`, not mine); "6 Groups" is `137:4184`.
- Pill/toast/button pressed states are as in Components.

## Decision log

None open. Decided in the brief: Groups reached from Settings, hub with Create and Join, create (name, created, invite), join (code or QR, joined), detail with members, shared places and events, leave with confirmation sheet and toast.
