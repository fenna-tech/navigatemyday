# v2 spec: open questions for app-bridge (answer mode)

One per line, tagged `[layout]`. Answers go inline under each line. Source: `docs/design/v2/spec.md` (R0-2).

- [layout] V-NAV-18 and V-NAV-19: with the go_router version we will add, does `context.go(...)` leave an imperatively pushed `showModalBottomSheet` or dialog on the root navigator open, or must the deep-link handler pop them first? (The spec requires them dismissed first.)
- [layout] V-NAV-12: is `MediaQuery.accessibleNavigation` true on iOS for VoiceOver and Switch Control, and on Android for TalkBack and Switch Access, in the Flutter version we ship (3.47)? If not, which signal should gate the pill auto-hide?
- [layout] V-EV-20: when an event is hidden by the pending delete, should `ReminderSync`/`planReminders` treat it as already deleted (cancel its notification at once), or only after the delete commits? What does the Siri snapshot do?
- [layout] V-HOME-8 / OI-1: can the ETA tri-state (M-7) carry a fetch time so the hero can say "updated <age>", and does the MapKit or ORS result expose whether traffic was used?
- [layout] V-SET-10 / OI-4: what does `CalendarChoice.primaryId` do today when the primary calendar disappears or is unchecked, and which code reads it (event editor default, Home, Events)? Is a read-only calendar allowed as primary in the current picker?
- [layout] V-ONB-4 / V-SET-8: does `CalendarAccounts.connect` return a result that distinguishes cancelled, failed and success for each provider, and what is `AccountStatus` right after a cancelled Apple prompt?
- [layout] V-HOME-13 / V-SET-6: is there already an "open the OS app settings" call (for location and for notifications) reachable from a banner action, and which provider owns it?
- [layout] V-GR-7: which HTTP status and `code` does `POST /groups/join` return today for an unknown code, a rotated code and a revoked device (A-2), so the "Code not found" mapping is correct?
- [layout] V-PL-4: do Siri and CarPlay snapshots (`lib/features/siri/siri_snapshot_builder.dart`) read pinned places in a way that must include shared pinned places and the new `pinOrder` order?
