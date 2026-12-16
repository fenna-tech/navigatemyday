# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## [1.0.0] - 2026-12-16

NavigateMyDay 1.0 is here, on the App Store and Google Play.

### Added

- Settings > About & support has a Contact support row that starts an email to us.
- Each group now has a Report a problem button. It starts an email to us with the group's ID, so you can tell us about anything in a group that shouldn't be there.

### Changed

- Assisted Care is now switched on and set up right on the main Settings screen, instead of on its own page.

### Fixed

- All-day events from an Outlook calendar no longer show a day early when they were made in a time zone east of UTC, like in Europe or Asia.

## [0.4.3] - 2026-12-16

### Changed

- Address suggestions in Places and Events now favour places near you and list the closest first, when location access is on. Without it, search works as before.

### Fixed

- Picking a business, like a restaurant, as an event's location now saves its full street address with the name, so Maps can find it. Before, the location had no street number and Maps often couldn't find it.
- Directions to a saved place you picked from the suggestions now open that exact place in Google Maps.

## [0.4.2] - 2026-12-15

### Changed

- The location and notification steps in setup now have one Continue button, which always shows the system permission prompt. "Not now" is gone. If you choose not to allow access in the prompt, setup carries on as before, and you can turn it on later in Settings.

### Fixed

- On iPhone, this is the first TestFlight build with the Google sign-in fix from 0.4.1. The 0.4.1 iPhone build never finished uploading.

## [0.4.1] - 2026-12-08

### Fixed

- Google sign-in works in the store builds again. 0.4.0 was built with the sign-in settings of the old Google Cloud project.

## [0.4.0] - 2026-12-07

### Added

- "Auto-start navigation" switch in Settings → Navigation. When on, Directions, Go, Siri and CarPlay open Google Maps, or Apple Maps on iOS 18.4 and later, straight into turn-by-turn guidance; when off (the default), they show the route preview first.

### Changed

- Settings polish: rows show a value only when it needs attention (for example "Needs sign-in" for a calendar, or "Notifications off" for reminders), with better contrast in dark mode. In Settings → Calendars, Google and Microsoft accounts have a Disconnect button under "Accounts" that tells you what happens to your calendar source before you confirm.
- Google sign-in now goes through NavigateMyDay's new Google Cloud project, so the consent screen shows the app's current name and details.

### Fixed

- The highlight behind the selected tab in the navigation pill fills the whole tab again, instead of shrinking to fit the icon and label.
- Connecting Google Calendar for the first time on iPhone no longer leaves Continue spinning after you allow access. Before, the app sometimes had to be restarted to finish connecting.
- The Places, Home and Events labels in the navigation pill, and the first-run tip above it, no longer show a yellow double underline.
- A calendar account whose silent sign-in restore hangs (seen after an update) no longer stays on "Checking…": after about 15 seconds it shows "Needs sign-in", and Home and Events say "Your Google sign-in expired." with "Sign in again". Signing in again restores your events without running onboarding again.
- In Settings → Calendars, a connected account whose name isn't known yet reads "Connected" instead of "Checking…".
- Home shows a "Couldn't load your calendar" banner with Retry when loading your events fails.
- Siri "Next stop in My Day" and CarPlay's Upcoming list no longer send you to an event that has already ended; they move to the following event on their own, and the background refresh keeps the stop list current without opening the app.
- Home's leave-by and travel time come back within 2 minutes after a failed address lookup (they used to stay hidden for an hour), and address lookups run one at a time so Apple's rate limit no longer drops them.
- When the next stop's location gives no travel time (for example a room code), Home says "Add a street address for a leave-by time".
- An Apple Calendar event whose place was picked from Maps now shows a leave-by and travel time on iPhone, while still showing the place name.
- iOS: added the location permission description App Store Connect requires for the "always" location API; the app still only uses your location while it is open.

## [0.3.1] - 2026-11-17

### Fixed

- iOS: the release build no longer fails in Xcode 26 after the database library upgrade (a leftover Swift package pin was removed).

## [0.3.0] - 2026-11-17

### Added

- Groups redesign: each group shows your role (Owner, Editor or Viewer), and owners also see how many members it has; "Create group" and "Join group" sit at the bottom. Creating a group opens a sheet (Create turns on once there is a name) and then shows the invite QR code, code and link with Share and Copy. Joining has its own sheet with the code field, "Join as viewer" and "Scan QR code" (the scan fills in the code; you still tap Join), says "Code not found" for a code the server doesn't know, and confirms with "Joined <group>". The group page shows your role, the shared places and events (grouped by day); owners also see the members (remove one with a confirmation), Invite (with Rotate join code) and "Delete group", since owners can't leave; everyone else sees "Leave group". Leaving or deleting asks first and shows "Left group" or "Group deleted". An invite link that arrives while you're in a group page opens the Join sheet once you're back on Groups.
- Events redesign: events are grouped by day ("Today · Mon, Nov 16") with each row showing the time, title, place and travel time; a short placeholder shows while your calendar first loads, and a banner says when you're offline or when your calendar couldn't sync (with Retry, or Fix when you need to sign in again). Tapping an event shows when to leave ("Leave by 9:27 AM" or "Leave now"), lets you pick Drive, Transit, Walk or Bike for that event, and shows Edit and Delete (greyed out with a note for read-only calendars). The event editor has no all-day switch or notes; Save turns on once there is a title, dates and times use your phone's own pickers, it asks before discarding changes, and shows "Event added". Deleting an event shows "Event deleted" with Undo for a few seconds (kept open with "Always show navigation" or a screen reader); until then the event is hidden everywhere, including its reminder, and it comes back if the app is closed first.
- Places redesign: each place has an icon (pick one of 16 in the place editor; the map pin is the default) and a pin button that pins it to Home, including places shared in a group (pins stay on this device). Unpinning asks first. The editor shows Save only once a name and an address are filled in, confirms before discarding changes and before deleting, and shows "Place saved" when done. The Pinned / Private / Groups filter chips and the Go button on rows are gone; search stays.
- New navigation: a floating pill with Places, Home and Events replaces the bottom tab bar. Home is where the app opens. The pill fades after 5 seconds without activity and comes back on any touch or key; it stays on screen with VoiceOver or TalkBack, and with the new Settings → Appearance → "Always show navigation" switch (which also keeps Undo and Retry messages open until dismissed).
- Home: pinned places appear as pills under the date; tap one for directions. "+ Pin" lists your unpinned places (yours and your groups') to pin one to Home, or takes you to Places to add one.
- Redesigned Home: today's date at the top with the Settings gear; a large card for your next stop that says when to leave ("Leave by 9:27 AM", or "Leave now") when the travel time is known, with "Live ETA" (iPhone, driving) or "ETA" minutes and an "Updating travel time…" line while it is being worked out; "Later today" lists the rest of the day's stops. When nothing is left today, the card offers View Events and Saved Places. A short placeholder shows while your calendar loads, and a banner tells you when you're offline or location is off (with a shortcut to the system settings). With VoiceOver or TalkBack, the app announces the new next stop when one ends, and moving focus keeps the item above the navigation pill.
- Settings now opens from the gear on Home (and on the Assisted Care screen); Groups is under Settings.
- Android: back from Places or Events returns to Home.
- Colour schemes: choose Earth (new default), Forest, Coast or Dusk in Settings → Appearance; each works in light and dark mode. This picker is temporary until the redesigned Appearance page.
- "Start directions" and "Go" open the Starting directions sheet first, then Apple Maps (iOS) or Google Maps (Android) with the event's address and travel mode, from Home and from an event's details. Assisted Care still opens Maps directly.
- Settings redesigned: a root with seven rows (Navigation, Reminders, Calendars, Groups, Assisted Care, Appearance, About & support), each opening its own page.
- Reminders: lead-time chips (5–30 min) that wrap on small screens, a notification permission status or banner, and a confirmation before turning leave-by alerts off.
- Calendars: account state on each source, "Default for new events", disconnect Google or Microsoft with a confirmation, and a checkbox calendar picker. The official Microsoft logo is on the Microsoft row.
- Assisted Care page: "Show navigation pill" moved here, shown only while Assisted Care is on.
- Appearance: theme cards, Light/Dark/System, 24-hour time, "Always show navigation".
- About & support: Replay onboarding, Privacy policy link, app version.
- New app icon, with dark and tinted variants on iOS and an adaptive, themed icon on Android.
- A one-time tip on Home explains that the navigation bar hides and how to bring it back (new installs only).
- Starting directions sheet: Directions from the Home hero, a pinned place pill, the Home detail sheet and an event's details shows the destination, travel mode, ETA, Leave by (Now for places) and, when Announce destination is on, the sentence that will be spoken, before "Open in <Maps app>". Cancel, swipe down, back or Escape close it without speaking or opening Maps.
- With Announce destination on, an "Opening <Maps app>…" screen with Cancel shows while the destination is spoken; Cancel stops the speech and Maps does not open.
- With VoiceOver or TalkBack running, the destination is announced through the screen reader instead of the app's own speech.
- When Maps cannot be opened, an error toast "Couldn't open Maps" shows on Home, Events and Assisted Care, replacing the old bar.
- A toast that waits for you (with Undo or an error) is cleared when you switch tabs.
- Accessibility: focus returns to the button, pill or row that opened a sheet; the Home detail sheet has a heading, closes with Escape, and its Directions button grows with large text.

### Changed

- New icon set across the app (Phosphor): outlined icons, filled for the selected tab or option and for status messages. Back and forward arrows mirror in right-to-left languages.
- New default colours (Earth: warm cream and terracotta). In dark mode, filled buttons are now a light accent with dark text, and Settings and onboarding icon badges use softer, earthier colours.
- Theme changes apply instantly, with no fade.
- The calendar permission recovery sheet uses the new sheet style, with a Cancel button. Screen readers read its steps as "Step n of 3".
- New onboarding: six short steps (welcome, calendar, location, notifications, maps and travel mode, theme). Connecting a calendar now happens during onboarding, and location and notification access are asked for with clear "Not now" options. "Join a shared group" is still on the welcome screen.
- The launch screen shows the new app icon in light and dark mode.

### Fixed

- Connecting Google Calendar on iPhone no longer sits on "Connecting…" for 10–30 seconds after you approve access: the app no longer asks Google a second time for permissions you just granted.
- A Google or Microsoft calendar account that needs sign-in can now be disconnected.
- Microsoft calendar sign-in now works on Android builds installed from Google Play and on CI builds: the app picks its Microsoft sign-in redirect from the key it is signed with (debug, upload or Play App Signing), not always the debug key's.
- Dependencies upgraded (Riverpod 3, freezed 4, drift 2.35) and the app code migrated to match; no change in behaviour.

## [0.2.0] - 2026-11-16

### Added

- Leave-by reminders: a notification before it's time to leave for each upcoming event with a location (10 minutes before leave-by by default; choose 5, 10, 15, 20 or 30 in Settings → Navigation → Remind me). The Leave-by reminders switch asks for notification permission when you turn it on; tapping a reminder opens the event. Reminders are refreshed in the background about every 30 minutes.
- Live travel times: Next Up and Events show how long it takes to get to each event from where you are (Apple Maps with traffic on iPhone; on Android, without traffic). Needs location access, which onboarding and Settings now really ask for.
- Announce destination: when the destination is in another state, province or country, the announcement says so, for example "…, Seattle, Washington."
- Announce destination (Settings → Navigation, off by default): before Maps opens, the app says where you're going, for example "Heading to Home." for a saved place or "Heading to Dentist, at 12 34 North Main Street, Springfield." for an event (street and city only; "In the area of …" for events located by coordinates). With it on, CarPlay speaks the same sentence and Siri's reply includes it.
- Groups: invite links (`https://fenna.tech/join/<code>`) open the app on Groups with the join code filled in; the older `navigatemyday://join/<code>` links still work.
- Groups: scan an invite QR code with the camera to fill in the join code, with a flashlight toggle and an "Enter code instead" option.
- Groups: the invite screen shows a real QR code of the invite link, and Share opens the system share sheet.
- CarPlay: a list of your next 3 stops and your places; tap one to start driving directions in Apple Maps or Google Maps. Follows Assisted Care when it is on.
- iOS: the app is iPhone only.
- iOS 18+: Siri and Shortcuts. "Next stop in My Day" and "Go to <place> with My Day" open your maps app with directions, without opening the app. In Assisted Care mode the next stop is the one Assisted Care shows.
- iOS: requires iOS 16 or later (Microsoft sign-in).
- iOS bundle identifier is now `tech.fenna.navigatemyday` (new App Store app).
- Places: address search with Google suggestions when adding or editing a place, and in the event editor's Search tab.
- Places: "Go" opens Apple Maps (iOS) or Google Maps (Android) for the place.
- Places: saved places are kept on the device between launches.
- Places: your groups' shared places appear on Places; editors can edit them and move a private place into a group.
- Shared groups sync with the server when you open Groups or pull to refresh, and restore your groups after a reinstall (iOS).
- Group tokens and the device ID are stored in the iOS Keychain / Android Keystore and excluded from Android backup.
- Deleting an event asks for confirmation.
- Onboarding appears on first launch, and your settings are kept on the device between launches.
- Settings: choose Apple Maps or Google Maps for directions (iOS).
- Assisted Care: Later Today includes the assisted group's events, and Quick Places show the group's shared places (else your pinned places).
- Settings: choose the assisted group for Assisted Care.
- Assisted Care: "Take me there", Later Today and place cards open directions in Maps; pull down to refresh groups.
- Connect Google Calendar, Microsoft Outlook/365 (personal and work/school accounts) and Apple Calendar (iOS) to see and edit your real events. Create, edit and delete sync back to your calendar; editing a recurring event changes only that occurrence.
- Events stay available offline, with an "Offline · Last updated …" notice; pull down on Events to refresh.
- Connect, Disconnect and Sign in again controls in the calendar picker (temporary until the UI redesign).

### Changed

- Assisted Care: dates follow your locale; larger tap targets and a layout that holds up at large text sizes.
- Settings: the Simple display option is hidden (it had no effect).
- Places: a place needs an address; deleting a place asks for confirmation; viewers of a group see its places read-only.
- Places: the built-in sample places are gone outside the demo.
- Dark mode: buttons, switches and other filled accent surfaces use a deeper blue so white labels stay readable; accent text is slightly brighter. Status badge colours are darker for contrast.
- Appearance settings: cards and rows are slightly larger and spacing is more consistent.
- Next Up shows today's remaining events from your calendars instead of built-in sample stops, and updates when a stop starts or ends.
- Next Up shows "Starts at" instead of a leave-by time; the "Route all" button is removed.
- Next Up times follow the 24-hour setting.
- Shared groups no longer show a built-in sample group outside the demo build.
- Group errors show short, friendly messages instead of raw error text.
- The group day sheet is removed.
- Only group owners see the Invite and Members sheet and the member count; editors and viewers can leave a group from its page.
- Groups buttons and fields are at least 48 dp, with screen-reader labels.
- Group event times show in your local time, grouped by day.
- Events tab no longer shows built-in sample events outside the demo build.
- Events now shows only your primary and extra calendars.
- Multi-day and all-day events appear on every day they cover.
- Travel-time estimates are hidden until real estimates are available.
- Event dates refresh after midnight and when you return to the app.
- Events asks for calendar access with a full-screen prompt instead of a banner.
- Cancel in the event time pickers now discards changes.
- All-day events are edited with date-only pickers.
- The end date of an all-day event in the editor now shows the last day it covers.
- Onboarding and Settings no longer claim calendar sync or on-device travel times; permission help shows iOS or Android steps and opens system Settings.
- Settings: removed options that had no effect (auto-start navigation, speak destination, Siri, contrast, density, emphasize places, app icon).
- Preview and debug controls are hidden in release builds.
- Saving or deleting an event now waits for your calendar and shows an error inside the sheet if it fails.

### Fixed

- Events: the header no longer overflows at large text sizes, every button in the event editor and detail sheets has a 48 dp tap target, and the "couldn't open Maps" message now shows above the event sheet instead of behind it.
- The bottom navigation bar grows with large text instead of clipping its labels.
- Android release builds can reach the network (missing INTERNET permission).
- Places: Go, filter and add buttons work with screen readers.
- Home no longer shows "Calendar access denied" for Google/Microsoft accounts; the calendar empty-state button is readable in dark mode and has a 48 dp tap target.
