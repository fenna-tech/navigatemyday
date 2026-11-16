# v2: workflow 5 Events, flow notes (batch A)

Section `5 Events` (`114:13`, resized to 9520 x 1160, single storyboard row): https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=114-13

Prototype (starting point "5 Events", `events/list/default`): https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1385&starting-point-node-id=132-1385

Base link: `https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=<id>` (ids below use `:`; in URLs use `-`). All frames are 393 x 852, Earth / Light, colours bound to `Theme`, Inter. Read-only sources: `docs/design/v2/brief.md`, `docs/design/events/spec.md`, `docs/design/redesign/tokens.md`.

This file is merged into `docs/design/v2/flow.md` by the PM. Frame order below is left to right on the canvas.

## Frames

### A. Create an event
| # | Frame | Node | Purpose and wiring |
|---|---|---|---|
| 1 | `events/list/default` | `132:1385` | Copy of Navigation > Events. Flow start "5 Events". "+" opens the editor; rows Dentist Appointment and US Holidays open their detail. Pill taps keep their Navigation links (Home, Places) |
| 2 | `events/editor-create/empty` | `133:3086` | Create mode, empty. Title and Location placeholders, default times 10:00 to 10:45 AM (next whole hour + 45 min, R27), calendar Personal, Drive. Save disabled. Tap Title or Location goes to 3; Cancel and the scrim strip go back to 1 |
| 3 | `events/editor-create/autocomplete` | `133:3217` | Title typed, Location focused with "Cafe V" and three suggestions. Any suggestion goes to 4 |
| 4 | `events/editor-create/filled` | `133:3368` | All fields filled (Lunch with Maya, Cafe Verde, 12:00 to 1:00 PM, Personal, Walk, notes). Save goes to 8; Calendar field goes to 5; Ends row goes to 6 |
| 5 | `events/editor-create/calendar-picker` | `133:3499` | Calendar menu with colour dots (Personal, Work, Family Care group). Any option or the field goes back to 4 |
| 6 | `events/editor-create/date-picker` | `133:3642` | Ends picker open (compact date strip and time wheel) with 11:30 AM, which is before the start, so the error shows. Done goes to 7; Cancel goes to 4 |
| 7 | `events/editor-create/validation-error` | `133:3831` | Error state: Ends chips outlined in error colour, warning icon plus "Ends must be after starts", Save disabled. Tapping Ends fixes it (jumps to 4) |
| 8 | `events/editor-create/saving` | `133:3966` | Save in loading state ("Saving" with spinner). After delay 1.2 s goes to 9 |
| 9 | `events/list/event-added` | `132:1400` | List with the new row (Lunch with Maya) and the success toast "Event added". After delay 3 s goes to 10 |
| 10 | `events/list/with-new-event` | `132:1480` | Settled list with the new row. "+" opens the editor, Dentist row opens detail |

### B. Event detail
| # | Frame | Node | Purpose and wiring |
|---|---|---|---|
| 11 | `events/detail/default` | `133:5385` | Dentist Appointment: time, location, calendar dot, travel-time line "18 min driving / Leave by 9:27 AM", travel mode override (interactive segmented), Directions, Edit, Delete. Close and scrim go to 1; Edit goes to 13; Delete goes to 19; Directions has no target (stub) |
| 12 | `events/detail/read-only` | `133:5502` | US Holidays (read-only calendar). Edit, Delete and Directions disabled, with a note explaining why. Close goes to 1 |

### C. Edit an event
| # | Frame | Node | Purpose and wiring |
|---|---|---|---|
| 13 | `events/editor-edit/prefilled` | `133:4944` | Edit mode prefilled (9:45 to 10:30 AM). Starts row goes to 14; Cancel (no changes) and Save go back to 11 |
| 14 | `events/editor-edit/date-picker` | `133:5073` | Starts picker open, 10:15 AM selected; the end moves with it (10:45 AM). Done goes to 15; Cancel goes to 13 |
| 15 | `events/editor-edit/changed` | `133:5256` | Editor with the new time. Save goes to 17; Cancel with unsaved edits goes to 16 |
| 16 | `events/editor-edit/discard-confirm` | `133:5722` | "Discard changes?" confirmation sheet (sheet only). Discard changes goes to 11 (unchanged); Keep editing and the scrim go to 15 |
| 17 | `events/detail/updated` | `133:5605` | Updated detail (10:15 to 10:45 AM, Leave by 9:57 AM) over the updated list. Close and scrim go to 18 |
| 18 | `events/list/event-edited` | `132:1554` | List showing the new time. "+" opens the editor, Dentist row opens 17 |

### D. Delete an event
| # | Frame | Node | Purpose and wiring |
|---|---|---|---|
| 19 | `events/delete/confirm` | `133:5860` | "Delete event?" confirmation sheet (sheet only) over the detail. Delete event goes to 20; Cancel and scrim go to 11 |
| 20 | `events/list/event-deleted` | `132:1622` | List without the Dentist row and the toast "Event deleted" with Undo. Undo goes to 1 (list restored) |

Local components (bottom left of the section, `SHARED?`): `events/dt-chip` `133:3078`, `events/suggestion-row` `133:3080`.

## Cross-link stubs
- `events/detail/default` Directions (tap frame `tap:directions (cross-link: Start navigation, final pass)`) has no target. Final pass: Start navigation hand-off sheet (workflow 7).
- Pill taps on `events/list/default` keep the Navigation links (Home and Places frames in section 2).

## Designer calls
- Sheets are full 393 x 852 frames that carry their own dimmed copy of the screen below, wired with Navigate and a 0.2 s dissolve, not Figma overlays. Overlay position and background cannot be set through the Plugin API, and stacked overlays would stack scrims. A native sheet slides up; the prototype only dissolves.
- Save and Cancel sit in the sheet header as text buttons (`btn` kind text, 88 x 48), Save has default, disabled and loading states. Save stays disabled until there is a title (spec R29 shows an error on blank title instead; this is the cleaner pattern, confirm).
- Editor layout order: Title, Location, date card (All-day toggle, Starts, Ends), Calendar, Travel mode (segmented), Notes. The All-day toggle is drawn off in every frame; the on state (date-only chips) is not drawn.
- Date and time picker is a compact panel: a 7-day date strip plus a three-column time wheel, docked at the bottom of the editor. It is an approximation of the native iOS pickers.
- Detail layout: title and close X, time, location, calendar, travel-time card (accent soft), travel mode segmented with a caption, then Directions (primary) and Edit and Delete side by side. "Reset to default" (only when an override exists, R24) is not drawn.
- Read-only detail uses the US Holidays row from the list. Directions is disabled because the event has no location (R23: no ETA without a location). The note reads "This event is on a read-only calendar, so it can't be edited or deleted here."
- Undo returns to `events/list/default` rather than a duplicate frame; it is the list with the row restored. The toast frames auto-advance with After delay.
- Calendar dot colours: Personal = `color/badge/blue`, Work = `color/badge/green`, Family Care (group) = `color/badge/cyan`, US Holidays = `color/badge/slate`.
- Notes input is a local 80 px frame (the `field` component cannot grow taller).

## Uncertain or approximated
- Spec D3 (2026-11-15) said there is no All-day toggle in the editor for M2. This work order asks for one, so it is drawn; confirm it is in scope.
- Typing is not modelled: on the empty editor, tapping Title or Location jumps to the next state. The keyboard is not drawn.
- Create-flow Cancel from a filled editor goes straight to the list; in the build it should also ask "Discard changes?" (same sheet).
- Rows Care Team Check-in and Physical Therapy are not wired (only the two detail variants exist).
- "On click" is used for taps; After delay values (1.2 s saving, 3 s toast) are entered in seconds. Check in prototype mode that they read as seconds.
- Tap frames (`tap:*`, transparent, at least 48 x 48) sit over the real controls, as in the Navigation section.
- Backdrop dimming reuses `color/alpha/scrim-54`; the stacked sheets (discard, delete) use a second scrim at 70% so the first sheet stays readable.
- Inter stands in for SF Pro. No large-text frames were built for Events.

## SHARED? (candidates for the Components section)
- `events/dt-chip`: date or time chip for editor rows (default, active, error are overrides today).
- `events/suggestion-row`: location autocomplete row (icon, name, address); also fits the Places editor.
- Editor sheet shell, detail sheet shell and confirmation sheet shell are built locally because `sheet/container` only holds a text body. A slot-style `sheet/container` (grabber plus free content) would replace all three.
- Compact date/time picker panel (date strip plus time wheel).
- `NEW TOKEN?`: none; the toast reuses existing variables and the sheet shadow uses a literal black 14 to 18% effect.

## Decision log
None open.
