# v2: workflow 4 Places, flow and Figma map

Section `4 Places` (`114:11`) on page `v2`. Brief: `docs/design/v2/brief.md`. Merge into `flow.md` in the final pass. Run: v2 batch A, agent "Places".

Link base: `https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=<id>` (use `-` for `:` in URLs).

Section: https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=114-11

Prototype (flow starting point "4 Places", Places list): https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-1779&starting-point-node-id=133-1779

## Storyboard (frames, left to right in the section)

| # | Frame | Node | Purpose and wiring |
|---|---|---|---|
| 1 | `places/list/default` | `133:1779` | Duplicate of `navigation/places/default` (`123:479`). Start. "+" goes to the add editor; the Gym row opens the prefilled editor; the Gym pin opens the Unpin sheet (overlay); Home and Events tabs keep the Navigation targets |
| 2 | `places/editor/add-empty` | `133:1792` | Place editor sheet over the dimmed list: Name, Address, Icon grid (16), Pin to Home, Cancel / Save. Tapping Name or Address goes to Typing; Cancel returns to the list |
| 3 | `places/editor/add-typing` | `133:1932` | Address focused with "700 Boy", autocomplete list of 4 suggestions and the keyboard. Tapping the first suggestion goes to Filled |
| 4 | `places/editor/add-filled` | `133:2092` | Suggestion selected (address filled), icon Book selected (picker cells are interactive), Pin to Home off. Tapping the pin row goes to 5; Save goes to 6 |
| 5 | `places/editor/add-filled-pinned` | `133:2230` | Same with Pin to Home on. Tapping the pin row goes back to 4; Save goes to 7 |
| 6 | `places/editor/add-saving` | `133:2370` | Save button in loading state, Cancel disabled. After 1.2 s goes to frame 10 (unpinned result) |
| 7 | `places/editor/add-saving-pinned` | `133:2510` | Same, pinned. After 1.2 s goes to frame 8 |
| 8 | `places/list/saved-pinned-from-editor` | `133:4099` | Result A: list with the new "Library" row pinned, "Place saved" toast. Home tab goes to frame 9 |
| 9 | `places/home/pinned-from-editor` | `133:4387` | Home copy of `123:71`: Library appears as the last pill before "+ Pin". Places tab goes back to 8 |
| 10 | `places/list/saved-unpinned` | `133:4195` | Result B, before: "Library" row with the unpinned pin button, "Place saved" toast. Tapping its pin goes to 11 |
| 11 | `places/list/pinned-from-list` | `133:4288` | Result B, after: pin filled, "Pinned to Home" toast. Home tab goes to 12 |
| 12 | `places/home/pinned-from-list` | `133:4460` | Home copy with the Library pill (pinned from the list). Places tab goes back to 11 |
| 13 | `places/editor/edit-prefilled` | `133:4592` | Edit Gym: editor prefilled (name, address, barbell icon selected, pin on), Cancel / Save (both return to list), Delete place |
| 14 | `places/sheet/unpin-confirm` | `133:4734` | "Unpin from Home?" sheet (overlay on the list): Unpin (primary) and Cancel. Both and the scrim close the overlay |
| 15 | `places/list/empty` | `133:4533` | Empty Places: icon badge, "No places yet", body, "Add a place" button. Both "+" and the button open the add editor. Not reachable from the main flow (a state frame) |

Local components (below the frames, left, and right of the row): `picker/icon-cell` `132:1274`, `row/suggestion` `132:1319`, `sys/keyboard` `132:1321`.

## Designer calls

- Single-row section, widened to 7500 px (height 1200) so it does not touch neighbouring sections. Captions above each group.
- The Place editor is a sheet drawn over a dimmed copy of the list, in each editor frame (not an overlay frame), so each editor state is its own frame with Navigate. The sheet is a detached copy of `sheet/container` plus extra content (the component has no action slot).
- Save and Cancel sit side by side at the bottom. Save has no validation or error state drawn (name required, address failure); Cancel is the secondary button.
- The icon picker is a 4x4 grid of the 16 place icons: house, briefcase, graduation-cap, barbell, coffee, first-aid, shopping-cart, tree, airplane, fork-knife, heart, star, church, book-open, baby, dog. No cell is preselected on a new place; the stored default for "no icon" is the map-pin (not in the grid). Selected = Fill icon, `accent/soft` fill, 2 px `accent/text` border. Cells are 84x52 (above 48 min).
- Pin from the editor and pin from the list both end with the new pill last in the Home row ("pin order"). The two Home copies look the same on purpose; they differ in the path that leads to them.
- Oak Clinic is not pinned in the list (`123:479`) but is a pill on `navigation/home/default`. In my Home copies I dropped the Oak Clinic pill to match the list. The pinned row is shown scrolled 100 px so the new pill is fully visible; the row is a plain clipped frame, not a real scroll.
- New place data: "Library", "700 Boylston St, Boston, MA", book icon.
- Pin from list uses the new row (frame 10); the Oak Clinic row (shared place) is not wired. The Gym row opens the editor and Gym's pin opens the Unpin sheet; the other rows share the same behaviour but are not wired.
- Unpin sheet is an overlay frame at full size with its own scrim (as the onboarding prompts). Unpin only closes the overlay; the resulting list (Gym pin outline) is not drawn.
- Toast "Place saved" has no Undo. "Pinned to Home" is new copy.
- Edit sheet has a text-style "Delete place" button in the error colour.

## Cross-link stubs

- Cross-link: Start navigation (final pass): the Library pill on both Home copies (`pill/place (cross-link: Start navigation)`) and the hero Directions button have no target.
- Delete place (frame 13) has no target; it opens the "delete place" confirmation sheet from System: Confirmation sheets (later run).
- The gear on the Home copies has no target (Settings, other run).

## SHARED? (built locally, not added to Components)

- `picker/icon-cell` (`132:1274`): 32 variants (16 icons x selected false/true); click toggles selection; exclusive selection is not modelled. Reuse for a future icon picker.
- `row/suggestion` (`132:1319`): address autocomplete row, props `Main`, `Secondary`, `state` default/pressed. The Events editor will likely need the same.
- `sys/keyboard` (`132:1321`): simplified keyboard placeholder, 393 wide, 263 tall.
- `sheet/container` has no slot for actions; a detached copy was used. A `sheet/with-actions` variant would help.

## NEW TOKEN?

- None. Colours are bound to `Theme` variables (`color/alpha/scrim-54` for scrims). Literal sizes only (radius 14, grid gaps 6/8, cell 84x52).

## Uncertain / approximated

- The keyboard is a placeholder (no shift, delete, emoji keys).
- After delay of 1.2 s on the saving frames is entered in seconds; check in prototype mode.
- Prototype: tap frames (`tap:*`) lie over buttons and rows (instance sub-layers are not reliable sources). The pin button in the list inside the instance has its own Change-to but the tap frame above it takes the click.
- Picker cells toggle on their own (several can be selected in the prototype).
- Overlay position is Figma's default (centre) for a full-size frame.
- Flow starting point "4 Places" set on `133:1779`. Cloned Home frames had inherited the "2 Navigation" starting point; those two extra entries were removed.
- Dark mode and large text are not drawn for these frames.
