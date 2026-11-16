# Redesign navigation: research (D1-2)

Design pass 1 (`ui-researcher`). Source: Mobbin (claude.ai connector), iOS only, 18 searches (15 screen searches, 3 flow searches), searched 2026-11-16. No result carried an `ai_usage_notice`.

## 1. Scope

- **Feature:** `redesign` (D1 storyboard).
- **Domain subject:** iOS navigation for a personal "my day" app: next stop with live travel time, events, saved places, settings, shared groups.
- **Today:** a 4-tab bottom bar docked to the edge (Next Up, Events, Places, Settings). See `docs/design/current-state/flow.md`.
- **Constraint (decided by Marcus):** the new navigation is either a **floating bar** (a detached pill or capsule) or **no bar**.
- **Questions:** (1) How do floating bars behave (pill, hide on scroll, paired with a primary action)? (2) Which no-bar models work: hub, swipe pages, top switcher, menu sheet or palette, single "today" feed? (3) How do apps without tabs reach settings and secondary areas? (4) What accessibility risks does each model carry?
- **Limits:** Mobbin shows static screens. It does not show VoiceOver behaviour, hit-target sizes, or Dynamic Type. The accessibility notes below are drawn from what the screens show, plus standard iOS behaviour where the screens can't show it, and are marked as such.

## 2. Pattern families and references

### A. Floating tab bars (pill or capsule)

| App | Screen / flow | What it shows | Why it matters |
|---|---|---|---|
| Waymo | [My trip tab](https://mobbin.com/screens/209d586d-c74b-476b-883f-50b5d26c6a78?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Full-width pill inset from the edges, 4 icon+label tabs (My trip, My car, Help, Account), selected tab on a tinted pill | Closest domain match: a trip-first app whose first tab is the live trip, with account and settings as the last tab |
| Todoist | [Upcoming](https://mobbin.com/screens/7e96cc10-7c91-4c3d-adf3-ef64e3231467?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 4-tab capsule (Inbox, Today, Upcoming, Browse) plus a separate round red "+" button floating above it on the right | Planner app: shows a floating bar and a floating primary action as two separate objects |
| Structured | [Timeline](https://mobbin.com/screens/79c1499b-7d1f-443c-89ef-55791669fbbc?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Capsule with Inbox, Timeline, AI, Settings, and a "+" circle beside it; the timeline scrolls under the bar | Day planner that puts **Settings as a tab inside the pill**; content shows through the bar's translucent area |
| Craft | [Calendar](https://mobbin.com/screens/0f0cd1e1-8144-4fb3-b3d9-a103f35e0474?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Icon-only 4-tab capsule plus a separate "+" circle; the header has a view menu (Daily Notes, Tasks, Events) | An icon-only pill paired with a header menu that filters what the page shows |
| timespent | [Today](https://mobbin.com/screens/e5253b17-555d-4cd8-9c88-64c941afb92a?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Outlined capsule; the active tab grows into a black pill with a label ("My Day"), the others stay icon-only | A compact bar that labels only the current section; "My Day" is the same concept as Next Up |
| Substack | [Search](https://mobbin.com/screens/0c597a30-e954-42e9-bb09-7a17a704b238?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 4 icon tabs in a pill, with Search as a separate circle to the right | The iOS 26 "Liquid Glass" layout: the main tabs in one group and a single action set apart |
| Ladder | [Quick-add menu open](https://mobbin.com/screens/17448409-4b64-4816-8a9a-198a6ef26425?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | The pill sits beside a round action button; tapping the button blurs the screen and opens a column of labelled actions above it | Shows how the floating action can open a short list of choices (here: Water, Quick Cals, Barcode…) |
| X | [Home flow (scroll)](https://mobbin.com/flows/30dbb401-0d43-4ab5-8976-b8f6b292d814?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Across 9 screens the bottom bar goes away while scrolling down; the compose button stays | Hide-on-scroll behaviour, with the primary action left in place (the bar is docked here, but the behaviour carries over) |

Also seen: [Fresha](https://mobbin.com/screens/4896d295-e23e-4adc-8b6c-75767d1058a1?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Quizlet](https://mobbin.com/screens/8b473941-73b2-47fc-9a46-b231145620d6?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) (3-tab pill narrower than the screen), [Shop](https://mobbin.com/screens/d3158271-a0e5-4672-bea0-44ef4aebcb1c?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) (icon-only short pill), [Reddit](https://mobbin.com/screens/1be9aa41-f5bb-42ae-b26e-059b1530b800?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) and [IMDb](https://mobbin.com/screens/3eb1c515-77be-419f-82e4-fb8c32b38a95?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) (3-tab glass pills over imagery), [Shopify](https://mobbin.com/screens/f5cb9109-4b0e-4f6c-8eb9-62513dc81f29?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) (search circle + pill + avatar circle), [Polarsteps](https://mobbin.com/screens/b74a0d0d-8660-4856-b17a-d13b715b1e63?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) (a 2-option floating "Plan / Track" switch under a map sheet).

**Fit for this app:**
- Works: 3–4 destinations fit; Waymo and Structured show trip-first and planner apps doing this. A separate floating circle (Todoist, Structured, Substack) gives a natural spot for one primary action.
- Works: content can scroll under the pill (Structured, Reddit), so the Next Up hero keeps more of the screen than with a docked bar.
- Doesn't: with Settings as a tab (Structured, Waymo "Account"), a rarely used area takes a quarter of the bar. Groups has no slot without a fifth tab.
- Doesn't: icon-only pills (Craft, Shop, timespent) rely on icons alone for Events and Places, which look alike (calendar or pin).

**Accessibility (from screens):** the labelled pills (Waymo, Todoist, Fresha) show both icon and text; the icon-only ones (Craft, Shop, timespent) do not. A bar that hides on scroll (X) takes navigation off screen. *Standard iOS behaviour, not shown:* a system `UITabBar` exposes "Tab, 2 of 4" to VoiceOver; a custom pill has to provide the same tab traits and selected state itself.

### B. No bar: home hub that launches sections

| App | Screen | What it shows | Why it matters |
|---|---|---|---|
| FocusFlight | [Home](https://mobbin.com/screens/ca9a01ed-ad2f-4876-94c8-5494021c73d8?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Greeting + location, one big primary button ("Start Journey"), then a stack of three large rows: History, Trends, Settings | A primary action at the top with secondary areas, Settings included, as large rows at the bottom of the same screen |
| Turo | [Home](https://mobbin.com/screens/1a99526c-5176-4381-8351-f1a5b319e6ae?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Card with search and three shortcut tiles (Favorites, Trips, Inbox); below it, trip cards with start and end times | Trip cards and section shortcuts on one screen, with no tab bar |
| Transit | [Profile hub](https://mobbin.com/screens/5f1b7103-2b8a-4507-a0da-9e8006e148bf?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 2×2 grid of big tiles ("Public transit", "On the sidewalk", "Two wheels", "Four wheels"), then Favourites | A tile grid as a hub for categories in a transit app |
| Canopi | [Trip space](https://mobbin.com/screens/e4bce6de-7ae6-40d5-ab9e-998c4a82560b?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | 3×2 grid of preview tiles (Notes, Tasks, Location, Date…), with "Invite" bottom-left and "+" bottom-right | Each tile previews its content; "Invite" is how shared spaces are joined |
| Microsoft Outlook | [Widgets](https://mobbin.com/screens/c605eef8-c28d-4942-a987-ff2e87b78fcd?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Live widgets: day agenda, a "Now" card with the current meeting, action buttons | Widget-style cards that show live data, not just labels (a home-screen widget, not in-app) |
| TIDE | [Profile hub](https://mobbin.com/screens/9f324e4b-f1d3-4708-ae9d-d5553a6d9d53?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Card stack (stats, Favorites, Recents, history) with mail and settings icons in the top-left header | Settings reached by a header icon above a hub of cards |

**Fit:** the Next Up hero becomes the top card and Events, Places and Groups become tiles that show live previews (next event, pinned place, group count). FocusFlight shows Settings living in the hub itself. Risk: every section change goes through home (hub and spoke), so moving from Events to Places takes two steps.

**Accessibility (from screens):** big tiles with text labels (FocusFlight, Transit) are large targets and easy to discover. Tile grids that are mostly images (Canopi) need explicit labels. Hub-and-spoke gives a simple, linear VoiceOver order.

### C. No bar: swipeable horizontal pages with a page indicator

| App | Screen | What it shows | Why it matters |
|---|---|---|---|
| Weather (Apple) | [City page](https://mobbin.com/screens/3f737f9f-363b-47a5-b4ab-a8afbf237c4e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Full-screen page; a floating bottom row: map circle (left), page dots in a capsule (centre), list circle (right) | The reference for "pages + floating controls": no tab bar, dots show position, the list button opens an overview |
| Weather (Apple) | [Locations list](https://mobbin.com/screens/bcc14120-8d50-49e4-b276-cd6f0a420e82?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | The overview the list button opens: a card for each page, a search field at the bottom, a "…" menu at the top | Every page can be reached from one list, so swiping is not the only way |
| Lumy | [Main](https://mobbin.com/screens/14d8bf9f-bc95-47c7-854a-ea2653871cb8?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Same layout: left circle, centre capsule (the current city), right settings circle | Third-party copy of the Weather layout, with settings on the right circle |
| Transit | [Line detail](https://mobbin.com/screens/ce89dd67-b358-4669-bfa3-fc490d71dbfa?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Two dots at the top over a departures list; a close "×" and a floating action bottom-right | Page dots in a transit context (swiping between directions) |
| (Not Boring) Weather | [Main](https://mobbin.com/screens/4ebbd7eb-0fdb-4367-8b48-0ea8da43ff46?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | A "Swipe for the 24-hour forecast" hint over the main view; one round button top-right | The gesture had to be taught with an on-screen hint |

**Fit:** pages map cleanly onto Next Up → Events → Places (3 dots), with Settings and Groups on the side circles (Weather and Lumy). Risk: section names are hidden (dots have no labels), and horizontal swipes clash with swipe-to-delete or swipe actions on event and place rows.

**Accessibility (from screens):** the (Not Boring) Weather hint shows the gesture is hard to discover. Apple Weather pairs swiping with a visible list button, so there's a fallback. *Standard iOS, not shown:* a `UIPageControl` is adjustable for VoiceOver (swipe up or down to change page); a custom dot row has to provide this itself.

### D. No bar: top segmented control or header switcher

| App | Screen | What it shows | Why it matters |
|---|---|---|---|
| Perplexity | [Image results](https://mobbin.com/flows/028316a1-3b48-405b-9503-f52f5ef92f42?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Icon-only segmented pill at the top centre, with back and "…" circles on each side | Section switching moved to the top, centred, between two circular buttons |
| 5 Minute Journal | [Suggestions](https://mobbin.com/screens/6cb67000-af47-46f2-b30e-82bab57e2c9d?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Text segments (Recommended, Recent) in a pill next to a close circle | A text-labelled header switcher |
| pillowtalk | [Entry](https://mobbin.com/screens/4d6af83a-ad0a-41a5-949e-db480f4eacfe?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Two-segment pill (transcript, analysis) at the top centre | A minimal 2-way switch |
| Shopify | [Title menu](https://mobbin.com/screens/f5cb9109-4b0e-4f6c-8eb9-62513dc81f29?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | The large title "Customers ⌃" opens a menu: Customers, Segments, Companies | The title itself is the section switcher |
| Craft | [Calendar view menu](https://mobbin.com/screens/0f0cd1e1-8144-4fb3-b3d9-a103f35e0474?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Header "…" menu with actions (New Task, Jump To Day) and checkable views (Daily Notes, Tasks, Events) | A menu that mixes actions with view switching |
| Cleo AI | [Spend](https://mobbin.com/screens/f4b0ba0d-240b-4718-8902-233e19f7e598?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Pill chips under the title (Overview, Budget, Debt), plus bell and profile circles top right | Chip-style top switcher with notifications and profile in the header (the app also has a docked bar) |

**Fit:** a 3-segment header (Next Up, Events, Places) with a profile/gear circle for Settings and Groups. Matches Apple's guidance that segmented controls switch *views of related content*. Risk: Next Up, Events and Places are separate areas, not views of one thing; segment labels must stay short and the control sits at the hard-to-reach top of the screen.

**Accessibility (from screens):** text segments (5 Minute Journal, pillowtalk) are clear; icon-only segments (Perplexity) are not. The title-menu pattern (Shopify) hides the other sections until the title is tapped. *Standard iOS:* `UISegmentedControl` reads "Events, 2 of 3, selected" to VoiceOver.

### E. No bar: menu sheet or command palette from a button or avatar

| App | Screen / flow | What it shows | Why it matters |
|---|---|---|---|
| Apple Maps | [Profile flow](https://mobbin.com/flows/cdaa7e79-febe-4681-9a71-7f15b05bce83?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Avatar ("AS") in the search sheet opens a card sheet: Places, Reports, Offline Maps, Ratings & Photos, Preferences | The closest domain match: a maps app with no tab bar; saved places and preferences live behind the avatar |
| Apple Maps | [Search sheet](https://mobbin.com/screens/428c328c-408a-4016-a366-89809c93510b?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Bottom sheet with search + avatar, a Places row (Home, Work, Add), Recents, Guides | Places shown inline on the main surface as circles |
| Netflix | [Profile menu](https://mobbin.com/screens/ba178521-79ef-4350-b6f0-784e19964059?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Hamburger opens a bottom sheet: Manage Profiles, App Settings, Account, Help, Sign Out | Settings and account grouped into one bottom sheet |
| Insight Timer | [Side menu](https://mobbin.com/screens/a2e848cf-ff49-4c55-bffb-b5b25072ebfb?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Avatar drawer: Membership, Check-in, Journal, Notifications, Messages, Friends, **Groups**, then Settings at the bottom | Groups and Settings both live in an avatar drawer |
| Craft | [Quick Open](https://mobbin.com/screens/bafd6326-3a72-414a-9935-9b8658881ab4?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | A search palette at the top with the keyboard open and a documents list | A type-to-jump command palette |
| Obsidian | [Command palette](https://mobbin.com/screens/8675388e-3370-4420-8c5f-9f24aba5126e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | A searchable list of commands | Power-user palette; the commands are app actions, not sections |

Also seen: [Base side menu](https://mobbin.com/screens/fcf4b73d-d178-4907-8dd5-2b7e200e2682?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) (Invite Friends, Theme, Settings), [Tesla Robotaxi](https://mobbin.com/screens/35a2461c-9e47-4667-a5e4-3110822f1c85?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) and [Citi Bike](https://mobbin.com/screens/e44a844e-2c98-48d0-a541-a8ddcc79caf2?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) (hamburger in the header of a map-first home, no tabs).

**Fit:** a strong way to reach the secondary areas (Settings, Groups, Places) while keeping one main screen. Apple Maps keeps Places in its avatar sheet *and* shows them inline. A command palette is overkill for 5 destinations and its type-first input works poorly while walking or driving.

**Accessibility (from screens):** labelled rows with icons (Apple Maps, Netflix) are clear once the sheet is open; the trigger (an avatar or hamburger) is small and top-corner, which hurts discoverability and one-hand reach. Apple Maps puts its avatar in a bottom sheet, which is within reach.

### F. No bar: single scrolling "today" feed with header navigation

| App | Screen | What it shows | Why it matters |
|---|---|---|---|
| Trainline | [Live journey](https://mobbin.com/screens/3f461882-3465-4e26-ac90-6b9283d06671?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Headline "Arrives in 1 h 11 min", a progress bar, a times card, "Upcoming connection", and two bottom buttons (Live info, Tickets) | The live-time headline is the screen's core, like Next Up; navigation is reduced to two actions |
| Joi | [Today](https://mobbin.com/screens/362e5a69-9886-49b8-be3e-a260377a8681?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Big date + "You have nothing left today", a sheet with a week strip and the day's items, and three small floating circles (settings, +, calendar) | A day-first feed with no tabs, just floating circular buttons |
| Amie | [Today](https://mobbin.com/screens/7314f0f2-23dd-47d0-938f-ead2b2505b1b?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | The day's timeline on top, Event/Todo buttons, then lists (Personal, Family, House) in one scroll | Calendar and lists on one surface; shared lists ("Family") sit inline |
| Google Calendar | [Schedule](https://mobbin.com/screens/a20ab86f-4f68-4e06-bc43-6db1c9d15e15?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | A day-grouped schedule; the header holds hamburger, month, search, today and avatar; floating "+" | Everything else lives in the header and the hamburger; there is no bottom bar |
| Apple Maps | [Search sheet](https://mobbin.com/screens/428c328c-408a-4016-a366-89809c93510b?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | One sheet: search, Places, Recents, Guides, "Share My Location" | Sections stacked in one scroll, each with a "›" to its full list |
| American Airlines | [Ready to Fly](https://mobbin.com/screens/8ba381ea-aa57-440b-a872-0111e31b6a0a?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | The trip headline then stacked task cards | Trip-first stacked cards |

**Fit:** the closest match to how the app is used (look at the next stop; maybe check later events). Next Up hero → "Later today" → Places shortcuts → Groups, each section with a "See all ›" header (Apple Maps style). Settings and Groups go to a header or floating circle (Joi, Google Calendar). Risk: the feed grows long; full Events and Places views still need their own pushed screens.

**Accessibility (from screens):** section headers with "›" (Apple Maps) work as clear entry points and VoiceOver headings. Joi's three small unlabelled circles are hard to identify. One vertical scroll is the simplest model for one-handed use and VoiceOver order.

### G. How apps without tabs reach settings and secondary areas

| Mechanism | Examples |
|---|---|
| Avatar → sheet with saved items and preferences | [Apple Maps](https://mobbin.com/flows/cdaa7e79-febe-4681-9a71-7f15b05bce83?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| Hamburger or avatar → side drawer with Groups and Settings | [Insight Timer](https://mobbin.com/screens/a2e848cf-ff49-4c55-bffb-b5b25072ebfb?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Base](https://mobbin.com/screens/fcf4b73d-d178-4907-8dd5-2b7e200e2682?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Google Calendar](https://mobbin.com/screens/a20ab86f-4f68-4e06-bc43-6db1c9d15e15?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| Hamburger → bottom sheet menu | [Netflix](https://mobbin.com/screens/ba178521-79ef-4350-b6f0-784e19964059?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| Header gear or icon circle | [TIDE](https://mobbin.com/screens/9f324e4b-f1d3-4708-ae9d-d5553a6d9d53?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Cleo AI](https://mobbin.com/screens/f4b0ba0d-240b-4718-8902-233e19f7e598?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| Floating bottom circle | [Lumy](https://mobbin.com/screens/14d8bf9f-bc95-47c7-854a-ea2653871cb8?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) (settings), [Joi](https://mobbin.com/screens/362e5a69-9886-49b8-be3e-a260377a8681?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| A row in the home hub | [FocusFlight](https://mobbin.com/screens/ca9a01ed-ad2f-4876-94c8-5494021c73d8?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |
| Shared spaces via an "Invite" button or an inline list | [Canopi](https://mobbin.com/screens/e4bce6de-7ae6-40d5-ab9e-998c4a82560b?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Amie](https://mobbin.com/screens/7314f0f2-23dd-47d0-938f-ead2b2505b1b?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) |

## 3. Comparison

| Model | Discoverability | One-hand reach | Fit for this app | Risks |
|---|---|---|---|---|
| A. Floating pill bar (+ separate action circle) | High with labels; medium if icon-only | Good (bottom) | High: 3–4 destinations, Next Up gets more of the screen | Settings or Groups waste a slot or get no slot; a custom pill must rebuild tab semantics; hiding on scroll hides navigation |
| B. Home hub (cards and tiles) | High: everything visible on home | Medium: tiles below the hero are mid-screen; top tiles are far | Medium-high: the hero card works; tiles can preview live data | Hub-and-spoke adds a step between sections; home gets crowded |
| C. Swipe pages + dots | Low: dots have no labels; gesture must be taught | Good: swipe anywhere, controls at the bottom | Medium: 3 pages map well | Clashes with row swipe actions; no section names; dots are tiny targets |
| D. Top segmented / title switcher | Medium-high with text; low for a title menu | Poor (top of screen) | Medium: the sections are not views of one thing | Hard to reach; labels must be short; nested segments inside Events would conflict |
| E. Menu sheet / palette from avatar | Low for the trigger, high once open | Poor if top corner, good if in a bottom sheet (Apple Maps) | High for secondary areas, low as the only navigation | Hides primary sections; a palette needs typing |
| F. Single "today" feed + header/floating buttons | High for today's content; medium for full lists | Good: vertical scroll; header buttons are far unless floating | High: matches the "look at next stop" use | Long feed; full Events and Places need pushed screens; small header icons |

## 4. Notable departures

- **Active-tab-only labels** ([timespent](https://mobbin.com/screens/e5253b17-555d-4cd8-9c88-64c941afb92a?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)): saves width but hides other section names; riskier for discoverability.
- **Weather-style trio of floating controls** ([Apple Weather](https://mobbin.com/screens/3f737f9f-363b-47a5-b4ab-a8afbf237c4e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)): two circles and a capsule with no tabs at all; a Weather-native pattern that iOS users know.
- **Action circle expands into a labelled list** ([Ladder](https://mobbin.com/screens/17448409-4b64-4816-8a9a-198a6ef26425?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)): could hold "Add event / Add place / Join group".
- **Primary action as one big button** ([FocusFlight](https://mobbin.com/screens/ca9a01ed-ad2f-4876-94c8-5494021c73d8?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)): equivalent to "Start directions" on the hero.

## 5. Gaps

- No Mobbin examples of the same app shown with and without a bar, so there is no direct comparison.
- No VoiceOver, Dynamic Type or hit-target evidence: Mobbin is static screenshots. The a11y pass (5) must check this.
- The swipe-pages search mostly returned onboarding carousels; Apple Weather and Lumy are the only strong main-navigation examples.
- No example of hide-on-scroll for a *floating* pill (X's bar is docked).
- Few examples of a shared-group switcher in a personal planner (Amie's inline lists and Canopi's Invite are the nearest).

## 6. Recommended 3 options for canvas-designer to prototype

### Option 1 (floating bar): labelled 3-tab pill + separate action circle

- **References:** [Todoist](https://mobbin.com/screens/7e96cc10-7c91-4c3d-adf3-ef64e3231467?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Structured](https://mobbin.com/screens/79c1499b-7d1f-443c-89ef-55791669fbbc?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Waymo](https://mobbin.com/screens/209d586d-c74b-476b-883f-50b5d26c6a78?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Substack](https://mobbin.com/screens/0c597a30-e954-42e9-bb09-7a17a704b238?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Apple Maps profile](https://mobbin.com/flows/cdaa7e79-febe-4681-9a71-7f15b05bce83?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp).
- **Key behaviours:**
  - A pill inset from the side and bottom edges with 3 icon+label tabs: Next Up, Events, Places. Content scrolls under it.
  - Settings and Groups leave the bar and sit behind an avatar/gear circle in the header that opens an Apple Maps-style sheet (Groups, Settings, Calendar source…).
  - An optional separate circle beside the pill for the main action (e.g. "+" for a new event or place); Ladder-style expansion if it holds more than one action.
  - The pill stays visible (no hide on scroll) to keep navigation on screen.
- **PRODUCT DECISION:** Settings as a 4th tab inside the pill (Structured, Waymo) vs. behind a header avatar sheet (Apple Maps). And what the action circle does, if it exists at all.

### Option 2 (no bar): single "today" feed with sections and a floating controls row

- **References:** [Trainline](https://mobbin.com/screens/3f461882-3465-4e26-ac90-6b9283d06671?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Apple Maps sheet](https://mobbin.com/screens/428c328c-408a-4016-a366-89809c93510b?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Joi](https://mobbin.com/screens/362e5a69-9886-49b8-be3e-a260377a8681?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Amie](https://mobbin.com/screens/7314f0f2-23dd-47d0-938f-ead2b2505b1b?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Google Calendar](https://mobbin.com/screens/a20ab86f-4f68-4e06-bc43-6db1c9d15e15?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp).
- **Key behaviours:**
  - One vertical scroll: Next Up hero with live travel time at the top ("Leave in 8 min"), then Later today, then a Places row (Home/Work circles as in Apple Maps), then Groups.
  - Each section has a heading with "See all ›", which pushes the full Events or Places screen (standard back navigation).
  - Settings through a profile/gear button; it opens a sheet like Apple Maps' profile card. A small floating row at the bottom (Joi, Weather) can hold the primary action and Settings within thumb reach.
  - No horizontal gestures; nothing competes with row swipe actions.
- **PRODUCT DECISION:** whether the floating bottom row exists (thumb reach) or everything goes in the header (Google Calendar).

### Option 3 (no bar): home hub with live tiles

- **References:** [FocusFlight](https://mobbin.com/screens/ca9a01ed-ad2f-4876-94c8-5494021c73d8?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Turo](https://mobbin.com/screens/1a99526c-5176-4381-8351-f1a5b319e6ae?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Transit hub](https://mobbin.com/screens/5f1b7103-2b8a-4507-a0da-9e8006e148bf?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Canopi](https://mobbin.com/screens/e4bce6de-7ae6-40d5-ab9e-998c4a82560b?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Outlook widgets](https://mobbin.com/screens/c605eef8-c28d-4942-a987-ff2e87b78fcd?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp).
- **Key behaviours:**
  - The Next Up hero card fills the top with one big primary action ("Start directions"), as with FocusFlight's "Start Journey".
  - Below it, a 2×2 grid of large labelled tiles: Events (shows the next event), Places (shows a pinned place), Groups (shows the group name and member count), Settings. Each tile pushes its section.
  - Every section returns to home via back; no persistent navigation chrome.
  - Contrast with Option 2: Option 2 shows the content itself inline; Option 3 shows entry points with previews, so the home screen stays short.
- **PRODUCT DECISION:** whether Settings is a tile (FocusFlight) or a header icon (TIDE).

Not recommended for prototyping: **C (swipe pages)**, because unlabelled dots and conflicts with row swipe actions; **D (top switcher)**, because of poor reach and because the sections are not views of one dataset; **E (palette)**, too heavy for 5 destinations. E's avatar sheet is reused inside Options 1 and 2 for the secondary areas.
