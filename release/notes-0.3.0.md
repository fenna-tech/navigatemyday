# NavigateMyDay 0.3.0 (Beta 1) release notes

## TestFlight: What to Test

Thanks for testing Beta 1. This build has a new look and a faster Google calendar sign-in.

WHAT'S NEW
- A redesigned app. A floating pill at the bottom switches between Places, Home and Events. Home opens first.
- Home shows a large card for your next stop with when to leave ("Leave by 9:27 AM" or "Leave now") and a list of later stops. Pin your favorite places to Home.
- Events are grouped by day, with the time, place and travel time on each row.
- Places have icons (pick one of 16) and a pin button.
- Groups are redesigned: roles, invite QR code and link, a join sheet.
- Color schemes: Earth, Forest, Coast and Dusk, in Settings > Appearance.
- Leave-by reminders: a notification before it is time to leave for an event.
- Connecting Google Calendar on iPhone is much faster.

WHAT TO TEST
1. Google calendar: connect your Google calendar. After you approve access it should finish in a few seconds, not 10 to 30. You should see only one Google sheet. Tell us if it is still slow.
2. Microsoft: connect a personal account (outlook.com or hotmail.com) and, if you can, a work or school account. Check that your events appear. Then disconnect.
3. Home: check the next stop card and its leave-by time. Tap Directions, read the Starting directions sheet, then open Maps. Cancel once to be sure nothing opens.
4. Events: open an event, change the travel mode, add an event, edit it, then delete it and try Undo.
5. Places: add a place with an icon, pin it to Home, unpin it, and search for it.
6. Groups (Settings > Groups): create a group, view the invite QR code and link, and join one with a code.
7. Leave-by reminder: in Settings > Navigation, turn on Leave-by reminders and allow notifications. Add an event with a location starting in about 30 minutes. A reminder should arrive before you need to leave; tapping it opens the event.
8. Navigation pill: leave the app alone for 5 seconds. The pill fades and comes back when you touch the screen.
9. Accessibility, VoiceOver: with VoiceOver on, the pill should stay visible. Move through Home and Events and check that the focused item is never hidden under the pill. When your next stop ends, the app should announce the new next stop. Open and close a sheet and check that focus returns to the button that opened it.
10. Accessibility, large text: set the largest text size in iPhone Settings. Check Home, Events, the event editor and the pill for cut-off text or buttons you can't reach.
11. Always show navigation: turn it on in Settings > Appearance. The pill should never fade.

KNOWN ISSUES
- The Appearance color picker is temporary and will be redesigned.
- Travel times on Android have no traffic. iPhone uses Apple Maps traffic.
- The calendar Connect, Disconnect and Sign in again controls are temporary.
- Some accessibility checks on real devices (Switch Control, hardware keyboard, Voice Control) have not been done yet. Tell us if anything is hard to reach.

SEND FEEDBACK
Take a screenshot in the app and use the TestFlight share sheet to send it to us with a note, or open TestFlight, select NavigateMyDay and tap Send Beta Feedback. Include your iPhone model and iOS version.

## Google Play: What's new

A new look: a floating Places, Home and Events bar, a next-stop card with when to leave, redesigned Events, Places and Groups, color schemes, and leave-by reminders. Microsoft sign-in now works on Play builds.

## Google Play: what to test (Android)

- Microsoft sign-in: install from the Play testing link, then connect a personal and a work or school account. Sign-in must return to the app and show your events.
- Google sign-in: connect your Google calendar and check that events load.
- Back button: from Places or Events, back should return to Home. From Home, back leaves the app.
- TalkBack: turn it on and check that the bottom bar stays visible, focus is never hidden under it, and the next stop is announced when one ends.
- Large text: set font size and display size to the largest and look for cut-off text.
- Known: travel times have no traffic on Android.
- Feedback: use the feedback option on the Play Store testing page, or reply to the tester invitation with your phone model and Android version.
