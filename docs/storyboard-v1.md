> **LEGACY (Gemini). PLANNED, NOT IMPLEMENTED unless confirmed in `docs/app-map.md` or `docs/integrations/*.md`. Code wins.** See `docs/legacy-inventory.md` → "Doc vs code disagreements". Kept in place until its planned rules are extracted into `docs/design/<feature>/spec.md`.

# NavigateMyDay — v1 App Storyboard

> Complete v1 screen-by-screen storyboard for the Flutter (iOS-first) rewrite, synthesized from `FEATURES.md` and Mobbin iOS design research.

---

## 1. Navigation Architecture

### Standard Mode (4-Tab Bar + Floating/Header Actions)
```mermaid
flowchart TD
    Launch["App Launch"] --> CheckOnboard{"hasOnboarded?"}
    CheckOnboard -- No --> Onboard["Onboarding Flow (4 Steps)"]
    Onboard --> ModeCheck
    CheckOnboard -- Yes --> StorageCheck{"LocalStore OK?"}
    StorageCheck -- Corrupted --> Recovery["S18: Storage Recovery"]
    StorageCheck -- OK --> ModeCheck{"assistedCare == true?"}

    ModeCheck -- No --> Tabs["Main Tab Shell (Standard)"]
    Tabs --> T1["Tab 1: Next Up (S1)"]
    Tabs --> T2["Tab 2: Events (S3)"]
    Tabs --> T3["Tab 3: Places (S6)"]
    Tabs --> T4["Tab 4: Settings (S12)"]

    ModeCheck -- Yes --> Care["Assisted Care Home (S2)"]
    Care --> CareSettings["Long-press / Gear -> S12 Settings"]
```

---

## 2. Screen Inventory

| ID | Screen Name | Mode / Entry | Primary Purpose |
|---|---|---|---|
| **S0** | **Onboarding Flow (4 Steps)** | First launch (`!hasOnboarded`) | Welcome, Calendar connection, Location & Notifications, Maps/Care setup |
| **S1** | **Next Up (Dashboard)** | Standard Tab 1 | Hero card for next located stop + Leave-By ETA + remaining today + Route All |
| **S2** | **Assisted Care Home** | Assisted Care Mode | Simplified high-contrast next stop, 1-tap Go, optional Later Today, Group Places |
| **S3** | **Events (30-Day Lookahead)** | Standard Tab 2 | Chronological 30-day list across primary, extra, and group calendars |
| **S4** | **Event Detail Sheet** | Tap event in S1/S3 | Full details, live ETA breakdown, travel mode override, edit/delete, Go |
| **S5** | **Create / Edit Event Modal** | `+` FAB or Edit in S4 | Title, Start/End, Location (`Search \| Saved`), Calendar/Group, Travel Mode |
| **S6** | **Places** | Standard Tab 3 | Private (pinned/unpinned) + Shared Group places, search, 1-tap Go |
| **S7** | **Add / Edit Place Modal** | `+` in S6 | Name, Address Autocomplete, Pin toggle, Siri Phrase, Move to Group |
| **S8** | **Groups Hub** | Settings / Group badge | List of joined groups, Create Group, Join by Code / QR |
| **S9** | **Join Group & QR Scanner** | S8 or `navigatemyday://join/<CODE>` | Camera QR scanner, manual 4–12 char code entry, Viewer toggle, Identity |
| **S10** | **Group Detail & Day Sheet** | Tap group in S8 | Segmented `Events \| Places \| Day Sheet`, Share/Invite QR, Members |
| **S11** | **Group Invite & Members Sheet** | S10 | QR code + Copy/Share link, member list, revoke/leave/rotate code |
| **S12** | **Settings** | Standard Tab 4 / Gear in S2 | Inset-grouped preferences: Navigation, Calendars, Groups, Care, Appearance |
| **S13** | **Calendar Source & Picker** | S12 -> Calendars | Switch Apple / Google / Microsoft, OAuth sign-in, Primary & Extra calendars |
| **S14** | **Appearance & App Icon** | S12 -> Appearance | Theme, Contrast, Density, 24h time, Alternate Icons (`Default`, `Monochrome`, `Founder's`) |
| **S15** | **Permission Recovery Modal** | Triggered on `.writeOnly` / denied | Polarsteps-style visual guide + `Open iOS Settings` CTA |
| **S16** | **Storage Recovery Screen** | Launch error (`storageFailed`) | Safe recovery / Reset LocalStore when `nmd-store.json` is unreadable |
| **S17** | **System Surfaces (iOS)** | Widget / CarPlay / Siri | Home/Lock Widget (`NavigateMyDayNextUp`), CarPlay `CPListTemplate`, App Intents |

---

## 3. Detailed Screen Storyboards

### S0. Onboarding Flow (4 Steps)
- **Step 1 — Welcome**: App icon, concise value prop (*"Know when to leave, and get there in one tap"*), `Get Started` CTA, and subtle `Join a Shared Group` link (for care recipients).
- **Step 2 — Connect Your Calendar**: Choose `Apple Calendar`, `Google Calendar`, or `Microsoft Outlook`. Triggers OAuth or EventKit Full Access. If `.writeOnly` is detected, shows **S15** inline.
- **Step 3 — Location & Leave-By Alerts**: Privacy-first explainer (*"Used only to calculate travel time and remind you when to leave"*), requests Location + Local Notifications.
- **Step 4 — Maps & Mode**: Pick `Apple Maps` or `Google Maps`, default `Travel Mode` (Drive/Walk/Transit/Cycle), and optional `Assisted Care Mode` toggle.

---

### S1. Next Up (Standard Dashboard)
```
+---------------------------------------+
| Next Up              [Route All (3)]  |  <- Header + multi-stop openAll pill
+---------------------------------------+
|  [!] Re-authenticate Google (if exp)  |  <- Non-blocking banner when needed
+---------------------------------------+
|  NEXT STOP · DRIVING                  |
|  Leave by 1:42 PM                     |  <- Bold countdown / leave-by time
|  Dentist Appointment                  |
|  2:00 PM – 2:45 PM · 18 min drive     |
|  📍 123 Main St, Suite 400            |
|  [  🧭 Start Directions  ]            |  <- Primary CTA (MapsHandoff + TTS)
+---------------------------------------+
|  LATER TODAY                          |
|  4:00 PM · Pharmacy Pickup            |
|  Leave by 3:48 PM · 12 min   [ Go > ] |
|  -----------------------------------  |
|  6:30 PM · Dinner with Alex           |
|  Leave by 6:05 PM · 25 min   [ Go > ] |
+---------------------------------------+
| [Next Up] [Events] [Places] [Settings]|
+---------------------------------------+
```
- **Empty State**: *"You're all clear for today"* with quick links to **Events** or **Saved Places**.
- **Interactions**: Tap `Start Directions` -> optional TTS announcement (`DestinationAnnouncer`) -> launches Apple/Google Maps. Tap `Route All` -> launches multi-stop Maps URL (`openAll`). Tap card -> opens **S4 Event Detail**.

---

### S2. Assisted Care Home
- **Layout**: High-contrast, extra-large touch targets, zero clutter (no tab bar when `showPageBar` is off; subtle gear icon in top-right corner).
- **Content**:
  - **Hero Card**: Giant `"Next: <Event Title>"`, `"Leave at <Time>"` (or `"Starts at <Time>"`), address, and a full-width primary button **`Take Me There`**.
  - **Later Today** (only if `showLaterToday == true`): Simple 1-line cards for remaining combined primary + `assistedGroupID` events.
  - **Quick Places**: Large 2-column grid (or large rows) of `assistedGroupID` shared places (e.g., *Home*, *Doctor*, *Grocery*) for 1-tap navigation.

---

### S3. Events (30-Day Lookahead)
- **Top Bar**: Title `Events`, filter/source badge (`Apple` / `Google` / `Microsoft` + Group indicator), and `+` button to create event (**S5**).
- **Body**: Sticky day headers (`Today, Nov 14`, `Tomorrow, Nov 15`, ...) covering `[today 00:00, +30 days]`.
- **Event Row**:
  - Leading calendar color bar + time range (`2:00 – 2:45 PM`).
  - Title + location subtitle (if present) + travel pill (`18m 🚗` if today/known).
  - Trailing lock icon if calendar is read-only (`!isWritable`), or group badge if from a shared group.
- **Offline / Expired Banner**: Non-blocking top banner if OAuth expired (`AccountState.expired(email)`) or offline (cached events still shown).

---

### S4. Event Detail Sheet
- **Modal Bottom Sheet / Push View**:
  - Event Title, Calendar Tag (with read-only indicator if applicable), Date & Time.
  - Address card with mini route summary (`18 min · Leave by 1:42 PM`).
  - **Travel Mode Override**: Segmented control (`Default | Drive | Walk | Transit | Cycle`) persisted in `nmd.travelOverrides`.
  - **Actions**: Primary `Start Directions` button, plus `Edit` and `Delete` (disabled/hidden if calendar is read-only).

---

### S5. Create / Edit Event Modal
- **Fields**:
  - `Title` (text input)
  - `Start` & `End` date/time pickers connected by a vertical dotted line (Luma pattern).
  - `Location` row -> opens inline/sheet picker with **`Search | Saved Places`** segmented tabs (Mindtrip pattern) using address autocomplete + saved private/group places.
  - `Destination Calendar / Group` picker (only writable calendars + editor/owner groups).
  - `Travel Mode Override` (optional).
- **Save**: Top-right `Save` button. If target is a shared group, writes optimistically to `LocalStore` + `OutboxItem` (`GroupSync`).

---

### S6. Places & S7. Add / Edit Place
- **S6 Places List**:
  - Top Search bar + filter chips: `All`, `Pinned`, `Private`, `Groups`.
  - **Sections**:
    1. `Pinned` (private pinned places, A–Z)
    2. `My Places` (private unpinned places, A–Z)
    3. `<Group Name>` (shared group places, A–Z)
  - Each row: Place Name, Address, Siri phrase pill (e.g., `"Hey Siri, take me to Gym"`), and trailing `Go` button.
- **S7 Add / Edit Place Modal**:
  - `Name`, `Address` (with live autocomplete suggestions), `Pin to Top` toggle, `Siri Phrase` input, and `Move to Group` action (which uploads to group and deletes local private copy per `FEATURES.md`).

---

### S8–S11. Shared Groups & Invites
- **S8 Groups Hub**: List of active groups (with role badge: `Owner`, `Editor`, `Viewer`), `+ Create Group`, and `Join Group` buttons.
- **S9 Join Group & QR Scanner**:
  - Camera QR viewfinder for `navigatemyday://join/<CODE>`, manual 4–12 char alphanumeric code input, `Join as Viewer` toggle, and Identity prompt (uses Google/Microsoft ID token if connected, otherwise `deviceName`).
- **S10 Group Detail**:
  - Header with Group Name, Role badge, and `Invite` / `Members` buttons.
  - Segmented tabs: `Events | Places | Day Sheet` (supports `PUT /groups/:id/daysheet/:date`).
- **S11 Group Invite & Members**:
  - **Invite Tab**: Scannable QR code + `Copy Link`, `Share`, and `Rotate Code` (owner only).
  - **Members Tab** (owner only): Member list with role & account/device name, `Revoke` button (`DELETE /groups/:id/members/:memberId`), or `Leave Group` for non-owners.

---

### S12–S14. Settings, Calendar Picker & Appearance
- **S12 Settings**: Inset grouped list:
  - **Navigation**: Default Travel Mode, Maps App (`Apple Maps` / `Google Maps`), Auto-Start Navigation, Announce Destination (TTS), Leave-By Reminders, Siri Integration.
  - **Calendars**: Active Source (`Apple` / `Google` / `Microsoft`), Primary & Extra Calendars (**S13**).
  - **Shared Groups**: Groups Hub (**S8**), Device Name.
  - **Assisted Care**: Assisted Care Mode toggle, Simple Display, Show Later Today, Assisted Group selector.
  - **Appearance**: Theme, Contrast, Density, 24-Hour Time, Emphasize Places, Show Page Bar, App Icon (**S14**).
  - **Support & Legal**: Privacy Policy, Terms of Service, Replay Onboarding.

---

### S15–S17. Recovery & iOS System Surfaces
- **S15 Permission Recovery**: Illustrated modal explaining how to grant `Full Access` (Calendars) or `Always` (Location) with `Open Settings` deep link.
- **S16 Storage Recovery**: Shown if `nmd-store.json` fails decoding; offers `Reset Local Data` (preserving Keychain `deviceID` so groups can be restored via `/groups/restore`).
- **S17 System Surfaces (iOS Native Extensions)**:
  - **Widget (`NavigateMyDayNextUp`)**: Shows up to 8 upcoming stops from `WidgetSnapshot`; tap opens `navigatemyday://navigate?event=<id>`.
  - **CarPlay (`CPListTemplate`)**: Displays Next Event + Places (filtered by Assisted Care if enabled).
  - **Siri / App Intents**: `"Next stop"` (`NextStopIntent`) and `"Take me to <place>"` (`NavigateToPlaceIntent`).
