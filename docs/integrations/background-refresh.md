# Background refresh (leave-by reminders)

No account, API key, OAuth scope or backend call of its own. A periodic background task re-syncs the active calendar and reschedules the leave-by reminders while the app is closed. No scopes are requested; it reuses the sessions of `docs/integrations/google.md` and `microsoft.md` silently (no UI).

Code: `lib/data/background/` (`background_refresh.dart` registration and dispatcher, `background_refresh_runner.dart` the run, `live_overrides.dart` the plugin wiring shared with `main()`), `lib/data/reminders/reminder_sync.dart`. Task: `docs/tasks.md` M14-4.

## Task
- Plugin: `workmanager` (federated: `workmanager_android`, `workmanager_apple`).
- Identifier: `tech.fenna.navigatemyday.refresh`. iOS: `BGTaskSchedulerPermittedIdentifiers` in `ios/Runner/Info.plist` and the launch handler registered in `ios/Runner/AppDelegate.swift`. Android: the unique periodic work name.
- iOS `UIBackgroundModes`: `fetch` (BGAppRefresh). No `processing`.
- Cadence: 30 min requested. Android raises anything under 15 min to 15 min; iOS decides the real timing itself (30 min is only the earliest start). Run budget 25 s (iOS gives about 30 s).
- Registered from `main()` on iOS and Android only; skipped in the demo flavor and in tests. Android keeps the existing periodic work (`keep`), iOS replaces its single pending request on each launch.

## What a run does
1. Loads the settings. Unreadable: touches nothing. `leaveByReminders` off: cancels every pending reminder (RM-1).
2. Refreshes the active source into the cache within 12 s, then reads the cache. A failed or timed-out refresh leaves the cache as it was.
   - Google and Microsoft: silent session restore, then the normal sync (`docs/integrations/calendar-sync.md`).
   - Apple Calendar: EventKit is a method channel of the main engine only, and no native code is added for the background engine. Apple always reads the cache.
3. Reschedules with `ReminderSync.sync(authoritative: false)`.

## Rules
- **Non-authoritative.** The background run cannot see everything (group events are in memory only; no location). It never cancels an id that does not belong to an event it was given, so it never wipes reminders the foreground scheduled. It still schedules and replaces planned reminders. The foreground (`authoritative: true`) keeps cancelling any pending id not in its plan (RM-7).
- **RM-10:** an event with no ETA keeps its pending reminder, in both modes, but only when the reminder was planned for the event's current start time. The notification payload is `v1|<startsAtMs>|<eventId>` (`startsAtMs` is the event start in UTC ms; the event id comes last, so a `|` inside it is safe; `lib/data/notifications/reminder_payload.dart`). A pending reminder whose payload start differs (the event moved) or that cannot be decoded is stale and is cancelled. The schedulers decode the payload themselves: taps and the launch payload still hand back the bare event id.
- **Schedule before cancel (RM-7).** A sync schedules the planned reminders first, then cancels the stale ids, so a failure part-way never leaves fewer reminders than before. A run that is cancelled (the background timeout) stops before its next scheduler call.
- **Cap of 32 (RM-5).** At most 32 reminders are planned. Because the new plan is scheduled before the stale ids are cancelled, the plan plus the previous plan's stale ids can be pending together; 2 x 32 = 64 stays within iOS's limit of 64 pending notifications (which silently drops the overflow).
- **No location in the background.** The app has foreground location permission only, so in the background the ETA estimator usually has no origin. ETAs then come from its cache or are absent (RM-10 keeps the existing reminder).
- Notification permission is only read, never requested (RM-8).
- No tokens, event titles or locations are logged; only exception `runtimeType`.

## Shared database
The foreground app and the background isolate open the same SQLite file `navigatemyday.sqlite`. The connection sets `PRAGMA busy_timeout = 5000` (`lib/data/db/app_database_connection.dart`) so they wait for each other instead of failing with "database is locked". Foreground streams do not see background cache writes until their next query.

## Android build
Needed for `flutter_local_notifications` 23 and `androidx.core` 1.19: compileSdk 37 (`android/app/build.gradle.kts`) and Android Gradle Plugin 9.1.1 (`android/settings.gradle.kts`, Gradle wrapper stays 9.3.1). minSdk and targetSdk are unchanged.
