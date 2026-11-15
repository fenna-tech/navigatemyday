> **LEGACY (Gemini). PLANNED, NOT IMPLEMENTED unless confirmed in `docs/app-map.md` or `docs/integrations/*.md`. Code wins.** See `docs/legacy-inventory.md` → "Doc vs code disagreements". Kept in place until its planned rules are extracted into `docs/design/<feature>/spec.md`. Mobbin links carry `utm_source=antigravity` tracking parameters; strip them when copying.

# Design Research & Pattern Comparison (Mobbin iOS)

> Research conducted on iOS industry apps via Mobbin to inform the **NavigateMyDay** Flutter v1 storyboard. All references below are iOS screens and flows.

---

## 1. Daily Agenda & "Next Up" Dashboard

### Industry Patterns Observed
- **Structured** ([Daily Agenda](https://mobbin.com/screens/09f881ee-da6b-484f-b474-e52e15e35089?utm_source=antigravity&utm_medium=ai-assistant&utm_source_platform=mcp), [Timeline](https://mobbin.com/screens/f87538a4-bf7c-46ac-80ed-061e9ee855a5?utm_source=antigravity&utm_medium=ai-assistant&utm_source_platform=mcp)):
  - Uses a horizontal 7-day date strip, a vertical time-blocked timeline, and inline gap callouts (*"Brief calm for 21m, then go!"*).
  - Floating pill bottom navigation bar paired with a detached circular `+` primary action button.
- **Joi** ([Daily Timeline](https://mobbin.com/screens/362e5a69-9886-49b8-be3e-a260377a8681?utm_source=antigravity&utm_medium=ai-assistant&utm_source_platform=mcp)):
  - High-contrast hero greeting/status header at the top (*"21 Friday — You have nothing left today"*) with a rounded white sheet below for today's items.
- **Trainline** ([Live Tracker](https://mobbin.com/screens/d4ecbdab-8650-4a2a-97b0-679340c754f0?utm_source=antigravity&utm_medium=ai-assistant&utm_source_platform=mcp)) & **Waymo** ([Route Overview](https://mobbin.com/screens/ba739e29-bfd7-40b5-b497-d3734a8baa3c?utm_source=antigravity&utm_medium=ai-assistant&utm_source_platform=mcp)):
  - Node-and-connector visual leg indicators (`Origin -> Travel Duration/Mode -> Destination`) that make transit/drive time immediately scannable without reading dense text.

### Decision for NavigateMyDay
- **Combine Joi's Hero Focus + Structured's Timeline Clarity + Trainline's Travel Connector**:
  - **Next Up Tab (Standard)**: Top hero card dedicated to the *single next stop* showing **Leave by [Time]**, **Travel ETA + Mode pill** (e.g., `18 min drive`), destination address, and a prominent **"Go / Start Directions"** CTA. Below it, a clean chronological list of today's remaining located stops with a **"Route All Stops"** (`openAll`) action in the header/footer.
  - **Assisted Care Mode**: Adopts Joi's ultra-high-contrast, low-clutter hero layout—oversized typography, single primary "Take Me There" button, optional "Later Today" list (`showLaterToday`), and simplified quick-tap saved places.

---

## 2. Events & 30-Day Lookahead + Event Creation

### Industry Patterns Observed
- **Google Calendar** ([Daily View](https://mobbin.com/screens/37c2a113-b98c-46e2-98ce-d574368ed25c?utm_source=antigravity&utm_medium=ai-assistant&utm_source_platform=mcp), [Create Event](https://mobbin.com/screens/01c96a69-7aa2-4a6c-bf10-268b9bc8ab0f?utm_source=antigravity&utm_medium=ai-assistant&utm_source_platform=mcp)):
  - Compact top bar with source/month selector, today jump button, and `+` FAB. Create modal uses clean inline toggles and a top-right `Save` pill.
- **Luma** ([Create Event](https://mobbin.com/screens/3f460684-6afa-4787-acee-a529754d4a11?utm_source=antigravity&utm_medium=ai-assistant&utm_source_platform=mcp)):
  - Grouped rounded cards with a vertical dotted `Start -> End` connector and a dedicated `Choose Location` row.
- **Mindtrip** ([Custom Event](https://mobbin.com/screens/21141dad-9144-4df4-b708-35edcbd06e9c?utm_source=antigravity&utm_medium=ai-assistant&utm_source_platform=mcp)):
  - Segmented tabs (`Search | Saved | Custom`) inside the location/event sheet so users can pick a saved place or search a street address without leaving the flow.

### Decision for NavigateMyDay
- **Events Tab**: Grouped chronological list (by day) across the 30-day lookahead, with color-coded calendar source tags (Apple/Google/Microsoft + Group badges), read-only lock indicator when `!isWritable`, and per-event travel mode override pill.
- **Create/Edit Event Sheet**: Luma-style grouped form (`Title`, `Start -> End` card, `Location` picker with Mindtrip-style `Search | Saved Places` tabs, `Calendar / Group` destination selector, and `Travel Mode` override).

---

## 3. Saved Places (Private & Shared Group)

### Industry Patterns Observed
- **Waymo** ([Favourites](https://mobbin.com/screens/e8f39f87-242e-427a-89bf-86bc87a6d198?utm_source=antigravity&utm_medium=ai-assistant&utm_source_platform=mcp)):
  - Quick-add action cards at top (`Add a place`) followed by icon-led rows (Home, Star) with address subtitle and distance/ETA on the trailing edge.
- **Places** ([Saved Places](https://mobbin.com/screens/050c2717-d351-4a49-8db9-d631cb34d043?utm_source=antigravity&utm_medium=ai-assistant&utm_source_platform=mcp)):
  - Top search bar + horizontal filter chips (`All`, `Pinned`, `Groups`) for fast filtering.

### Decision for NavigateMyDay
- **Places Tab**: Search bar + filter chips (`All | Pinned | Shared Groups`). Pinned private places appear first (A–Z), followed by unpinned private places (A–Z), then shared group places grouped by group name. Each row shows a one-tap **Navigate** button, Siri phrase badge (if assigned), and swipe/menu actions (Pin, Move to Group, Edit, Delete).

---

## 4. Shared Groups, Invites & Member Management

### Industry Patterns Observed
- **Uber Eats** ([Add People](https://mobbin.com/flows/1b21676c-3856-4774-98ff-2c687d63b3da?tab=screens&utm_source=antigravity&utm_medium=ai-assistant&utm_source_platform=mcp)):
  - Centered scannable QR code + 1-tap share pills (`Copy link`, `Message`, `Email`, `More`).
- **Canopi** ([Inviting a Member](https://mobbin.com/flows/ee31955e-fb87-488a-bf1c-82212d9c1f3a?tab=screens&utm_source=antigravity&utm_medium=ai-assistant&utm_source_platform=mcp)):
  - Clear permission explanation in the invite footer (*"People you invite can view/edit..."*).
- **Cal AI** ([Group Detail](https://mobbin.com/flows/3d1c0de7-4455-4b16-a9e0-ea19e9efa1b8?tab=screens&utm_source=antigravity&utm_medium=ai-assistant&utm_source_platform=mcp)):
  - Clean group detail header with segmented sub-tabs (`Events | Places | Day Sheet`) and top-right members button.

### Decision for NavigateMyDay
- **Groups Management (accessible from Settings & Places/Events filter)**:
  - Create Group, Join via Code / QR Scanner (`navigatemyday://join/<CODE>`), Group Detail (with Owner controls: rename, rotate code, view/revoke members; Editor/Viewer controls: leave group), and Uber Eats-style QR + Share Sheet for inviting.

---

## 5. Onboarding & System Permissions

### Industry Patterns Observed
- **Tinder** ([How Location Is Used](https://mobbin.com/flows/efc405e6-4272-4147-9382-46903f3836d9?tab=screens&utm_source=antigravity&utm_medium=ai-assistant&utm_source_platform=mcp)):
  - Privacy-first pre-permission framing before triggering the OS dialog.
- **Polarsteps** ([Location Services Info](https://mobbin.com/flows/a5eeb480-1524-4a31-b819-5cc74f7fbef2?tab=screens&utm_source=antigravity&utm_medium=ai-assistant&utm_source_platform=mcp)):
  - Visual mini-card showing exact iOS Settings steps (`Location -> Always` or `Calendars -> Full Access`) with an `Open phone settings` button when permission is restricted (e.g., `.writeOnly` EventKit).

### Decision for NavigateMyDay
- **4-Step Onboarding Flow**: Welcome & Value Prop -> Calendar Source & Full Access -> Location & Leave-By Notifications -> Optional Setup (Maps App / Assisted Care Mode). Uses Polarsteps-style Settings recovery sheets whenever permissions are partial or denied.

---

## 6. Settings & Customization

### Industry Patterns Observed
- **Structured** ([Settings](https://mobbin.com/screens/4be8fb61-ee6b-42d1-aeff-91d2a57da4db?utm_source=antigravity&utm_medium=ai-assistant&utm_source_platform=mcp)):
  - Native iOS inset-grouped list with colorful squircle icons, trailing current-value labels, and clear sectioning.

### Decision for NavigateMyDay
- **Settings Tab**: Inset-grouped sections for **Navigation** (Default Travel Mode, Maps App, Auto-Start, Spoken Destination, Leave-By Reminders, Siri), **Calendars** (Source: Apple/Google/Microsoft, Primary & Extra Calendars, Re-auth banner if expired), **Shared Groups** (Manage/Join/Create, Identity), **Assisted Care** (Toggle, Simple Display, Show Later Today, Target Group, Device Name), **Appearance** (Theme, Contrast, Density, 24-Hour Time, App Icon, Page Bar), and **Data & Legal** (Storage Recovery, Privacy, Terms).
