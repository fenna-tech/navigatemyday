# App map

Planned v2 navigation (not built): `docs/design/v2/spec.md`.

Maintained by `app-bridge`. Terse, factual, with paths. Update it whenever something is found missing. Code wins over docs.

State as of branch `feature/redesign-specs` (2026-11-16). Plans live in `docs/tasks.md`; this file describes only what the code does now. Per-file migration history: `docs/legacy-inventory.md`.

Stack in one line: Flutter 3.47 / Dart 3.13, Riverpod 2 (codegen plus many hand-written providers), freezed + json_serializable, dio, drift (SQLite, schema v5 here; v6 lands with R1 on `main`), `flutter_secure_storage`, gen-l10n (English only), no router (`pubspec.yaml`, `AGENTS.md` Project conventions).

## Identity and build

| Item | Value | Source |
|---|---|---|
| iOS bundle ID | `tech.fenna.navigatemyday` (tests: `.RunnerTests`) | `ios/Runner.xcodeproj/project.pbxproj:538,555,573,589,725,750` |
| iOS minimum | iOS 16.0 | `project.pbxproj:512,645,697` |
| Android `applicationId` / `namespace` | `tech.fenna.navigatemyday` | `android/app/build.gradle.kts:19,33` |
| Android release signing | `android/key.properties` when present, else the debug config | `build.gradle.kts:9-12,46-63` |
| Native flavors | none: one identity for every build | `docs/tasks.md` M1 |
| Profile | `APP_FLAVOR` = `dev` (default, also for unknown values) / `prod` / `demo`, from `--dart-define-from-file=env/<name>.json` | `lib/core/config/app_env.dart:2-23`, `env/*.example.json` |
| Other compile-time keys | `GOOGLE_IOS_CLIENT_ID`, `GOOGLE_WEB_CLIENT_ID`, `GOOGLE_PLACES_API_KEY_IOS/_ANDROID`, `MSAL_CLIENT_ID`, `MSAL_TENANT_ID` (empty means `common`), `NMD_API_BASE_URL` (default `https://fenna.tech/api/nmd`) | `app_env.dart:25-69` |

## Startup (`lib/main.dart`)

Order in `main()`: `registerBackgroundRefresh()` (not awaited, `:31`), `initializeDateFormatting` (`:32`), `ProviderContainer` with overrides `initialSettingsProvider`, `deepLinkSourceProvider` (`AppLinksDeepLinkSource`) and `liveOverrides()` (`:38-48`), settings read before the first frame (`:49-51`), silent `calendarAccounts.restoreAll()` (`:55-61`), `SiriSnapshotSync(container).start()` on iOS only (`:64-66`), then `runApp` with `UncontrolledProviderScope` (`:68-73`).

`liveOverrides()` (`lib/data/background/live_overrides.dart:22-32`) is shared with the background isolate: secure store, `calendarLiveOverrides()`, `locationLiveOverrides()`, `etaLiveOverrides()`, `notificationsLiveOverrides()`. Plugin-importing providers cannot live in generator inputs (`build.yaml`), so each domain has a `*_live_overrides.dart` that only `main()`, the background dispatcher and tests import.

## Routes

There is no router. `MaterialApp(home:)` switches `OnboardingFlow` / `AppShell` on `settings.hasOnboarded` (`lib/main.dart:227-229`); the app has a `navigatorKey` (`:219`) for links. Tabs are an `IndexedStack` (`lib/app/app_shell.dart:114-122`); everything else is an imperative `Navigator.push` (`CupertinoPageRoute`) or a modal.

| Route | Screen widget | Guard | Entry points |
|---|---|---|---|
| `home:` onboarding | `OnboardingFlow`, 4 steps: welcome, calendar, permissions (location and alerts switches request the OS permission), maps/mode (`lib/features/onboarding/onboarding_flow.dart:20,180-183`) | `!hasOnboarded` (default `false`, `lib/data/settings/models/app_settings.dart:65`). Fresh installs see it | Cold start; Settings "Replay onboarding" (`settings_page.dart:483-488`) |
| Onboarding "Join a shared group" | Completes onboarding, then pushes `GroupsHubPage` after the first frame | | `lib/main.dart:198-207`, `onboarding_flow.dart:92-99` |
| `home:` app | `AppShell` | `hasOnboarded` | Cold start |
| Tab 0 "Next Up" | `HomePage` (`lib/features/home/home_page.dart:23`), or `AssistedCareHomePage` when `assistedCareEnabled` (`app_shell.dart:109-111`) | `assistedCareEnabled` | Bottom bar (`app_shell.dart:149-155`) |
| Assisted Care, no tabs | `AssistedCareHomePage` as the whole screen; Settings opens as a pushed page with a back button (`assisted_care_home_page.dart:107-130`) | `assistedCareEnabled && !showPageBar` (`app_shell.dart:105-107`) | Settings toggle; onboarding step 4 |
| Tab 1 "Events" | `EventsPage` (`lib/features/events/events_page.dart:26`) | none | Bottom bar; Next Up empty state; leave-by notification tap |
| Tab 2 "Places" | `PlacesPage` (`lib/features/places/places_page.dart:26`) | none | Bottom bar |
| Tab 3 "Settings" | `SettingsPage` (`settings_page.dart:62`) | none | Bottom bar |
| Push | `CalendarPickerPage` (`settings_page.dart:389-395`), `GroupsHubPage` (named `/groups`, `:404-413`), `AppearancePage` (`:466-472`) | none | Settings rows |
| Push | `GroupDetailPage` (`lib/features/groups/group_detail_page.dart:17`) | none; no role gating of the screen | Hub row (`groups_hub_page.dart:483`), after create (`:178`) or join (`:232`) |
| Modal sheets | `EventDetailSheet` (`event_detail_sheet.dart:50`), `EventEditorSheet` (`lib/features/events/widgets/`, opened from `events_page.dart:30,39`), `PlaceEditorSheet` (`lib/features/places/widgets/place_editor_sheet.dart:92-96`, group picker `:464`), `GroupInviteMembersSheet` (`.../group_invite_members_sheet.dart:25`; QR code and share), `QrScanSheet` (`lib/features/groups/widgets/qr_scan_sheet.dart:41`; camera, returns `QrScannedCode` / `QrManualEntry`), `PermissionRecoverySheet` (`lib/features/settings/widgets/permission_recovery_sheet.dart:41`), Home stop detail (`home_page.dart:74-77`) | none | Row taps, "+" buttons, permission banners, "Scan QR code" in the hub |
| Action sheets / dialogs | Settings action sheets: travel mode, maps app, assisted group, leave-by lead time (`settings_page.dart:78-207`); create group dialog (`groups_hub_page.dart:127`); confirm dialogs in event detail, invite sheet, place editor, group detail, calendar picker | none | In-screen |
| Debug rows | Settings "permission preview" row (`settings_page.dart:489-499`); onboarding debug block (`onboarding_flow.dart:347`) | `showDebugControlsFor(flavor)`: `dev` and `demo` only (`lib/core/config/app_flavor_provider.dart:10`, `settings_page.dart:268`) | |

### Deep links and notifications

| Entry | Handling | Source |
|---|---|---|
| Group invite link `https://fenna.tech/join/<CODE>` (iOS Universal Link, Android App Link with `autoVerify`) and legacy `navigatemyday://join/<CODE>` | `AppLinksDeepLinkSource` exposes `AppLinks.uriLinkStream` (emits the launch link first) (`lib/data/links/app_links_deep_link_source.dart:16-23`). `_onLink` parses with `JoinLinks.codeFromUri`, offers the code to `pendingJoinCodeProvider` (`lib/data/links/deep_link_providers.dart:13`), then after the first frame: if not onboarded, completes onboarding and pushes the hub; otherwise pops to an open hub or pushes one (`lib/main.dart:152-194`). The hub prefills the code; it never joins automatically (`groups_hub_page.dart:65-77`). Other links are ignored | `ios/Runner/Runner.entitlements:7-10`, `Info.plist:107-112`, `AndroidManifest.xml:44-56`, `docs/integrations/universal-links.md` |
| OAuth callbacks | Google reversed client ID and `msauth.<bundle id>` URL types; Android `msauth` scheme on `BrowserTabActivity` | `Info.plist:85-102`, `AndroidManifest.xml:62-74` |
| Leave-by reminder tap (local notification) | Payload holds the event id and start time (`lib/data/notifications/reminder_payload.dart`). `AppShell` registers `scheduler.initialize(onTap:)` and reads `takeLaunchPayload()` for a cold start (`app_shell.dart:50-59`); the tap switches to tab 1 and sets `pendingEventIdProvider` (`lib/features/events/providers/pending_event_provider.dart:6`); `EventsPage` waits for the event to appear, then opens its detail sheet (`events_page.dart:89-107`). No-op in Assisted Care without the page bar (`app_shell.dart:83-90`) | `docs/integrations/` has no notification doc; code in `lib/data/notifications/` |
| Push notifications (remote) | None | |

Shell refreshers `NowRefresher` / `HomeRefresher` wrap the shell so "now" stays current on every tab (`app_shell.dart:101-102`). On app resume: permissions re-read, calendar accounts restored, events refreshed (`main.dart:116-147`); `ReminderCoordinator` also re-reads permissions and resyncs reminders (`lib/app/reminder_coordinator.dart:70-77`).

## State ownership

Riverpod everywhere. `ProviderContainer` is built in `main()` (see Startup). Hand-written providers below are not `@riverpod` because they reach plugins or Flutter (`build.yaml`).

| State | Provider | Path | Persisted? |
|---|---|---|---|
| Settings and `hasOnboarded` | `settingsNotifierProvider` (`SettingsNotifier`) | `lib/features/settings/providers/settings_notifier.dart:37,202` | Yes: drift `stored_settings` via `SettingsRepository` |
| OS permission statuses (calendar, location, notifications) | `permissionStatusNotifierProvider` (generated; `requestCalendar/Location/Notifications`) | `.../providers/permission_status_provider.dart:48,80-94` | No; re-read on resume and on `PermissionService.changes` |
| Calendar connection per source | `calendarAccountsProvider` (hand-written `Notifier<Map<CalendarSource, AccountStatus>>`) | `lib/data/calendars/accounts/calendar_accounts.dart:35,40` | No (rebuilt by `restoreAll`; credentials stay in the sign-in plugins) |
| Calendar access for the active source | `activeCalendarAccessProvider` (hand-written) | `lib/features/settings/providers/calendar_access_provider.dart:29` | No |
| Calendars per source (catalog) | `calendarsBySourceProvider` | `.../providers/calendars_provider.dart:22` | No (choices are in settings) |
| Events list, group events, ETA, travel overrides | `eventsProvider` (hand-written `AutoDisposeNotifier<List<CalendarEvent>>`, class `Events`) | `lib/features/events/providers/events_provider.dart:87,710` | Calendar events: drift cache. Group events: in memory only. Kept alive by `AppShell` (`app_shell.dart:45`) |
| Event to open from a reminder | `pendingEventIdProvider` (`StateProvider<String?>`) | `lib/features/events/providers/pending_event_provider.dart:6` | No |
| Next Up stops | `homeStopsProvider` (hand-written, derived from events, settings, access, now) | `lib/features/home/providers/home_stops_provider.dart:25` | No |
| "Now" | `currentNowProvider` (refreshed on resume and at local midnight), `sessionNowProvider`, `clockProvider` | `lib/data/clock_providers.dart:10,18,28` | No |
| Groups, members, places, events, day sheets, sync cursor | `groupsNotifierProvider` (generated, keep-alive) | `lib/features/groups/providers/groups_notifier.dart:20` | No (memory); tokens and device id in secure storage |
| Invite code from a link | `pendingJoinCodeProvider` (`NotifierProvider<PendingJoinCodeNotifier, String?>`, `offer` / `consume`) | `lib/data/links/deep_link_providers.dart:13-18` | No |
| Saved places (private) | `savedPlacesProvider` (`StreamProvider`), `placeEntriesProvider` (private plus shared, deduped), `hasGroupsProvider`, `placesActionsProvider` | `lib/features/places/providers/places_providers.dart:23,52,83`, `places_notifier.dart:251` | Yes: drift `saved_places` |
| Assisted Care data | `assistedCareSyncProvider` (once-per-launch restore and sync), `assistedCareStopsProvider`, `assistedCarePlacesProvider` | `lib/features/assisted_care/providers/` | No |
| Leave-by reminder sync | `reminderCoordinatorProvider` (foreground listener, 1 s debounce), `reminderSyncProvider` (`ReminderSync`) | `lib/app/reminder_coordinator.dart:101`, `lib/data/reminders/reminder_sync_provider.dart:14` | Schedule lives in the OS (`flutter_local_notifications`) |
| Notification scheduler | `notificationSchedulerProvider` (fake in demo, else live, else `NoNotificationScheduler`) | `lib/data/notifications/notification_scheduler_provider.dart:13,20` | OS |
| Location and geocoding | `locationServiceProvider`, `addressGeocoderProvider` | `lib/data/location/location_service_provider.dart:13,30`, `lib/data/geocoding/address_geocoder_provider.dart:12` | No |
| Destination announcement | `announcedDirectionsProvider` (`AnnouncedDirections`, single-flight), `destinationAnnouncerProvider`, `currentAreaResolverProvider` | `lib/features/announce/announced_directions.dart:93`, `lib/data/announce/*_provider.dart` | No |
| Selected tab | `_AppShellState._currentIndex` | `app_shell.dart:33` | No |
| Places search and filter (`PlacesFilter`: all, pinned, mine, groups) | widget state | `places_page.dart:35`, `places_selection.dart:5` | No |

## Data layer (`lib/data/**`)

Domains: `announce`, `background`, `calendars`, `db`, `eta`, `events`, `fakes`, `geocoding`, `groups`, `http`, `links`, `location`, `maps`, `notifications`, `permissions`, `places`, `reminders`, `settings`, `siri`, `storage`, `travel`, plus `clock.dart`, `clock_providers.dart`, `result.dart`.

Repositories return `Result<T, AppFailure>` (`lib/data/result.dart`, `lib/data/groups/app_failure.dart`); no transport, parse or storage exception reaches the UI.

| Domain | Interface -> real impl | Fake (demo and tests) | Notes |
|---|---|---|---|
| Groups (NMD backend) | `GroupsRepository` (`groups/groups_repository.dart:47`) -> `NmdGroupsRepository` | `fake_groups_repository.dart` | dio client `lib/data/http/nmd_dio.dart`: `X-Device-Id`, per-group bearer via `kGroupIdExtra`, `Idempotency-Key`, 401 restore-once, `RetryPolicy` 2 retries on 429/502/503/504 (`nmd_dio.dart:11-70`). `syncAll`: max 50 pages, one 410 reset, one 401 restore (`groups_repository.dart:71-82`). Contract: `docs/integrations/nmd-backend.md` |
| Places (saved) | `PlacesRepository` -> `DriftPlacesRepository` | `fake_places_repository.dart` | Fields in `places/models/saved_place.dart:15-48`; Google coordinates renewed or cleared after 30 days by `PlaceCoordinateRefresher` (`place_coordinate_refresher.dart:9`) |
| Address search | `AddressSearch` -> `GooglePlacesAddressSearch`, or `NoAddressSearch` when the platform key is empty | `fake_address_search.dart` | `lib/data/places/places_providers.dart:58-72`. iOS and Android keys are separate; Android SHA-1 via channel `navigatemyday/app_identity` (`method_channel_android_cert_lookup.dart:6`). `docs/integrations/google-places.md` |
| Geocoding | `AddressGeocoder` -> `PlatformAddressGeocoder` (`geocoding` plugin; wired in `addressGeocoderProvider`) | `fake_reverse_geocoder.dart` | Used by the ETA estimator and destination announcements |
| Settings | `SettingsRepository` -> `DriftSettingsRepository` | `fake_settings_repository.dart` | Fields: `lib/data/settings/models/app_settings.dart:35-66` (incl. `leaveByReminders` default true, `leaveByLeadMinutes`, `announceDestination`, `showPageBar`) |
| Calendar providers | `CalendarProvider` (`calendars/providers/calendar_provider.dart`) -> `GoogleCalendarProvider`, `MicrosoftCalendarProvider`, `AppleCalendarProvider` (iOS only, `CalendarSource.isAvailableOn`, `models/calendar_source.dart:12`) | `fake_calendar_provider.dart`, `fake_google_auth.dart`, `fake_msal_client.dart`, `fake_eventkit_api.dart` | Built only in `calendarLiveOverrides()` (`calendar_live_overrides.dart:30-45`); without it dev and prod see every source `unavailable` |
| Accounts | `CalendarAccounts` notifier | | States `unavailable / notConfigured / signedOut / connecting / connected / needsReauth / denied` (`accounts/models/account_status.dart:9-32`). `restoreAll` at startup, on resume and in the background run; account switch clears that source's cache |
| Calendar sync | `CalendarSyncRepository` -> `DriftCalendarSyncRepository` over `CalendarCache` | `fake_calendar_sync_repository.dart`, `fake_calendar_cache.dart` | Reads stream the cache and never wait for the network. Window: local today 00:00 to today + 31 days, daily token reset, single flight per source, partial failure per calendar, writes need the network, no queue, only the single occurrence of recurring events (`docs/integrations/calendar-sync.md`) |
| Calendar catalog | `CalendarCatalog` -> `ProviderCalendarCatalog` (`EmptyCalendarCatalog` without providers) | `fake_calendar_catalog.dart` | `calendar_catalog_provider.dart:19-41` |
| Permissions | `PermissionService` (`permissions/permission_service.dart:28`): calendar, location, notifications, `openAppSettings`, `onAppResumed`, `changes` | `fake_permission_service.dart` (everything granted) | Dev and prod stack three layers (`permission_service_provider.dart:44-62`): `NotificationAwarePermissionService` (real notification state and prompt via the scheduler) over `LocationAwarePermissionService` (real location via `geolocator`, `GeolocatorLocationPermission`) over the platform service: `EventKitPermissionService` on iOS (calendar, `app-settings:`), `UnknownPermissionService` elsewhere (calendar never granted, `openAppSettings` false). On Android, calendar access comes from the account state, not the OS |
| Location | `LocationService` -> `GeolocatorLocationService` (foreground only, `geolocator`) | `fake_location_service.dart` | `lib/data/location/`; wired by `locationLiveOverrides()`. No background location |
| ETA | `EtaEstimator` -> `CachingEtaEstimator` (10 min cache, 2 min within 30 min of the event, single-flight, max 3 concurrent) over Apple MapKit on iOS (`nmd/eta`, `EtaChannel.swift`, traffic-aware) or the fenna.tech ORS proxy (`OrsRouteTimeSource`, `docs/integrations/eta-proxy.md`) on Android (no traffic); `NoEtaEstimator` elsewhere or without a route source, location or geocoder | `FixedEtaEstimator` (fixed table per travel mode) | `eta/eta_estimator_provider.dart:37-54`; live wiring `etaLiveOverrides()` (`eta_live_overrides.dart:42-59`); origin from `locationServiceProvider` |
| Reminders | `planReminders` / `remindableEvents` (pure, `reminders/reminder_planner.dart`) and `ReminderSync` (`reminders/reminder_sync.dart:21`) over `NotificationScheduler` -> `LocalNotificationScheduler` (`flutter_local_notifications`; Android channel `leave_by_reminders`, inexact alarms, boot receiver; iOS asks permission only on request) | `fake_notification_scheduler.dart`; `NoNotificationScheduler` | Rules: off cancels all (RM-1); no notification permission does nothing and never prompts (RM-8); skips all-day, no location, already started; window 48 h, max 32 pending (`reminder_planner.dart:9,16`); `fireAt = start - ETA - lead`, no late alerts (RM-4); no ETA keeps a reminder planned for the same start (RM-10); schedule first, then cancel stale (RM-7). Foreground: `ReminderCoordinator` (`app/reminder_coordinator.dart`), started by `AppShell` |
| Background refresh | `registerBackgroundRefresh` (`background/background_refresh.dart:56`; `workmanager`) -> `backgroundCallbackDispatcher` -> `runBackgroundRefresh` (`background_refresh_runner.dart:64`) | | Task id `tech.fenna.navigatemyday.refresh`, every 30 min (Android floors at 15; iOS decides timing). Skipped in demo, on other platforms and in tests. Run: 25 s cap, 12 s live-sync cap; reloads settings, restores accounts, refreshes the active source except Apple Calendar (EventKit channel is not registered in the background engine), reads the cache, then a non-authoritative `ReminderSync` (never cancels reminders for events it cannot see; group events and location are unavailable there). `docs/integrations/background-refresh.md` |
| Destination announcement | `DestinationAnnouncer` -> `FlutterTtsDestinationAnnouncer` (`flutter_tts`); `AnnouncedDirections` (`features/announce/announced_directions.dart:39`) speaks (max 8 s, geocode max 3 s) then opens Maps; `CurrentAreaResolver` adds the out-of-area suffix | `fake_destination_announcer.dart` | Only when `settings.announceDestination`. Called from Home, Assisted Care, event detail sheet and Places (`home_page.dart:59`, `assisted_care_home_page.dart:85`, `event_detail_sheet.dart:124`, `places_notifier.dart:227`) |
| Invite links, share | `JoinLinks` (`links/join_link.dart`), `DeepLinkSource`, `InviteShareService` -> `SharePlusInviteShareService` (`share_plus`) | `NoDeepLinkSource` | Code pattern `[A-Za-z0-9]{4,12}`; QR payloads accept an invite URL or a bare code (`JoinLinks.codeFromText`). `docs/integrations/universal-links.md` |
| Maps hand-off | `MapsLauncher` -> `UrlMapsLauncher` | `fake_maps_launcher.dart` | See Integrations |
| Group events (local) | `EventsRepository` -> `InMemoryEventsRepository` | `fake_events_repository.dart` | In memory only; the demo seed contributes only the group event ("Care Team Check-in") (`events_provider.dart:60-61`) |
| Secure storage | `SecureStore` -> `FlutterSecureStore` (wired in `liveOverrides()`) | `fake_secure_store.dart` | Keys `nmd.deviceID`, `nmd.token.<groupId>` |
| Clock | `Clock` -> `SystemClock`; `FixedClock` in fakes | | `clock_providers.dart` |

### Database (drift, `lib/data/db/app_database.dart`)

`schemaVersion = 5` (`:36`) on this branch; v6 lands with R1 on `main`. Tables: `SavedPlaces`, `StoredSettings`, `CachedEvents`, `CalendarSyncStates`, `CalendarCacheOwners` (`:19-25`). Migrations: v1 to v2 creates `stored_settings`; v2 to v3 creates the three calendar cache tables; v3 to v4 adds `announce_destination`; v4 to v5 adds `leave_by_lead_minutes`, both columns added to `stored_settings` only when the table predates them (`:43-65`). Add `from < 6` steps for the next change (`:66`). Opened by `app_database_connection.dart` (kept out of generator inputs); tests use `AppDatabase.inMemory()`. Demo flavor never opens it for places or calendars.

## Screen data sources

| Screen | Data | Source | Latency and failure modes |
|---|---|---|---|
| Next Up (`HomePage`) | Today's timed, not-ended, single-day events with a non-blank location, ordered by start, end, title, id (`home_stops_provider.dart:16-24`); ETA; travel mode | Events cache (calendar providers) | Empty with `hasCalendarAccess: false` unless access is `fullAccess` (`:33-35`). ETA is live in dev and prod (`CachingEtaEstimator`); none while pending, without location permission, or on transit on Android |
| Assisted Care home | Same stops; care places = shared places of the assisted group, else private places, first `assistedCareMaxPlaces` = 4 (`assisted_care_places_provider.dart:13,40-67`) | Events cache, Groups, saved places | Sync once per launch; failures are logged, no banner (`assisted_care_sync_provider.dart:7-14`); pull to refresh (`assisted_care_home_page.dart:170`); single column above a text-scale threshold (`:162-163`) |
| Events | Events of the active source's chosen calendars plus local group events, grouped by local day, sorted; ETA; read-only flag per calendar | Provider cache plus in-memory group events | Cache streams without waiting. Network refresh on pull and the stale-notice tap (`events_page.dart:156,233`) and on app resume (`main.dart:143`); offline or "last updated" notice (`events_page.dart:119-143`, `eventsOffline`, `eventsLastUpdated`); permission empty states (`events_page.dart:50-75`) |
| Event detail and editor | Event, writable calendars, saved-place chips, address suggestions | Calendar choice, saved places, Places API | Writes need network; read-only events cannot be edited; no queue. Directions go through `AnnouncedDirections` |
| Places | Private plus shared places, search (name, address, Siri phrase, group), filter chips | drift, Groups state | Read errors are stream errors that recover on the next emission (`features/places/providers/places_providers.dart:23-40`). Groups chip hidden without groups (`places_page.dart:141-152`) |
| Settings, calendar picker, appearance | Settings, account status per source, calendars per source, OS permission state (notifications drive the leave-by hint row, `settings_page.dart:261-264,336-343`) | drift, accounts, catalog, `PermissionService` | Picker shows `needsReauth`, `notConfigured`, `denied` states; `admin_consent_required` comes from `SyncOutcome.failures` |
| Groups hub, detail, invite sheet | Groups, members (owner only gets counts), places, events, day sheets; invite QR and share link | NMD backend | Failures mapped with `groupFailureMessage` (`lib/features/groups/group_failure_message.dart`); sync banner from `GroupsState.syncFailure` (`groups_hub_page.dart:239`); skeleton row on first sync (`:423-425`); join code field 4 to 12 alphanumerics, "Join as viewer" switch; cold-start restore once per run (`:42,98-104`) |

Not available anywhere: group events in calendar providers (D1), recurring-series edits, calendar event notes, background location, remote push, exact-time alarms on Android (reminders use inexact alarms).

## Auth and permission states

| State | How detected | Where handled |
|---|---|---|
| No user account | The app has no sign-in of its own. Groups use a device ID plus per-group tokens | `lib/data/groups/group_token_store.dart`, `lib/data/storage/device_id_store.dart` |
| Provider not configured | Missing client ID: Google `isConfigured` from `GoogleAuth` (`google_calendar_provider.dart:72`), Microsoft `_clientId.isNotEmpty` (`microsoft_calendar_provider.dart:101`) | `CalendarConnection.notConfigured`; access reads as `denied` (`calendar_access_provider.dart:44-48`) |
| Signed out, connecting, needs re-auth | `CalendarAccounts` | `signedOut` reads `notDetermined`; `connecting` reads null (no "Connect" flash); `needsReauth` keeps cached events and reads `denied` |
| Microsoft admin consent | `admin_consent_required` is not a re-auth trigger | Shown from `SyncOutcome.failures` (`docs/integrations/calendar-sync.md`) |
| Scopes | Google: `calendar.events`, `calendar.calendarlist.readonly` (`google_auth.dart:14-23`). Microsoft: `User.Read`, `Calendars.ReadWrite` (`microsoft_calendar_provider.dart:25-27`) | `docs/integrations/google.md`, `microsoft.md` |
| Apple calendar permission | EventKit via `EventKitPermissionService`: `fullAccess`, `writeOnly` (iOS 17 add-only, not enough to read), `denied`, `notDetermined` | Events empty states, picker warning, `PermissionRecoverySheet` ("Open settings" calls `openAppSettings`, `app-settings:`, `eventkit_permission_service.dart:102-111`) |
| Location permission | Real foreground state via `geolocator` (`GeolocatorLocationPermission`), both platforms; `notDetermined` / `denied` / `granted` | Requested from onboarding step 3 only (`onboarding_flow.dart:440-442`); denied or off opens `PermissionRecoverySheet` (`:63-76`). Without it there is no ETA origin, so no travel time and no ETA-based reminders. iOS string `NSLocationWhenInUseUsageDescription` (`Info.plist:135-136`); Android `ACCESS_COARSE/FINE_LOCATION` (`AndroidManifest.xml:8-9`) |
| Notification permission | Real state via `LocalNotificationScheduler.status()` (Android `areNotificationsEnabled`, iOS `checkPermissions`); a refusal in this run reads `denied`, else `notDetermined` | Requested when the Leave-by switch is turned on (`settings_page.dart:234-250`) and from onboarding step 3; refusal opens the recovery sheet. `leaveByReminders` defaults to true (`app_settings.dart:39`) but nothing is scheduled until granted (RM-8); Settings then shows a hint row with an "Allow" action (`settings_page.dart:336-343`). Android `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` (`AndroidManifest.xml:12-13`); iOS needs no usage string |
| Camera permission | Handled by `mobile_scanner` when `QrScanSheet` opens | Sheet offers manual code entry (`QrManualEntry`). iOS `NSCameraUsageDescription` (`Info.plist:5-6`); Android `CAMERA`, camera feature optional (`AndroidManifest.xml:6,14`) |
| Background refresh availability | OS decides (BGAppRefresh on iOS, WorkManager on Android) | No UI; iOS `UIBackgroundModes: fetch` and `BGTaskSchedulerPermittedIdentifiers` (`Info.plist:7-10,69-72`) |
| Group token missing or expired | 401 | Restore once and retry inside the dio layer |
| Group role | `owner` / `editor` / `viewer` on `SharedGroup` | Owner-only member management; viewer limits are partial (see `docs/integrations/nmd-backend.md`) |

`PermissionRecoverySheet` has separate iOS and Android copy (`app_en.arb:772,800`).

## Integrations

| Integration | Facts | Where |
|---|---|---|
| Google Calendar | Google sign-in plus Calendar REST over `createProviderDio` (retry, `Retry-After`); sync tokens; all-day end date exclusive | `lib/data/calendars/google/`, `docs/integrations/google.md` |
| Microsoft Graph | MSAL via `PluginMsalClient`; all-day events written in the device time zone (`device_time_zone.dart`); keychain group `com.microsoft.adalcache` | `lib/data/calendars/microsoft/`, `ios/Runner/Runner.entitlements:11-14`, `docs/integrations/microsoft.md` |
| Apple Calendar (EventKit) | Method channel `nmd/eventkit` (`eventkit_channel.dart:6`): `authorizationStatus`, `requestFullAccess`, `calendars`, `events`, `save`, `delete`, `defaultCalendarId`. Registered in `AppDelegate.swift:31-33`; native side `ios/Runner/EventKitChannel.swift`. iOS only | `lib/data/calendars/apple/`, `docs/integrations/apple-calendar.md` |
| Google Places (New) | Address suggestions and Place Details; per-platform restricted keys; empty key disables suggestions (manual entry stays) | `lib/data/places/`, `docs/integrations/google-places.md` |
| Maps hand-off | `UrlMapsLauncher.openDirections`: no origin, no auto-start. Apple Maps unified URL on iOS 18.4+, legacy `daddr` URL below (cycling has no flag); Google Maps `https://www.google.com/maps/dir/`; Android falls back to `geo:`. Blank address returns false. Preference stored in settings; unsupported choice falls back to platform default (`url_maps_launcher.dart:20-126`). Android `<queries>` for `https`, `geo`, `text/plain`, and TTS (`AndroidManifest.xml:95-113`) | `docs/integrations/maps.md` |
| ETA | iOS: `nmd/eta` channel to MapKit (`EtaChannel.swift`, `AppDelegate.swift:37-38`). Android: ORS proxy through an NMD `Dio` with `X-Device-Id` only | `lib/data/eta/`, `docs/integrations/eta-proxy.md` |
| Siri / App Shortcuts / CarPlay | `SiriSnapshotSync` (`lib/features/siri/siri_snapshot_sync.dart:36`) builds the snapshot (`siri_snapshot_builder.dart`) and publishes it via `SiriSnapshotPublisher` (`lib/data/siri/`, channel `nmd/siri`, `publishSnapshot`, iOS only; no-op elsewhere). App Shortcuts (iOS 18+, `ios/Runner/AppIntents/`) and the CarPlay scene (`ios/Runner/CarPlay/`) read it from `UserDefaults` key `nmd.siri.snapshot`. Directions URLs, including CarPlay `carUrl`/`carFallbackUrl` (`lib/data/maps/car_maps_urls.dart`), are built in Dart. Stops and CarPlay places follow Assisted Care mode when it is on | `docs/integrations/siri.md` |
| Share and QR | `share_plus` share sheet and `qr_flutter` `QrImageView` in the invite sheet (`group_invite_members_sheet.dart:127,407`); `mobile_scanner` in `QrScanSheet` | `docs/integrations/universal-links.md` |
| NMD backend | `fenna.tech/api/nmd` (also in `Info.plist:141-142` as `NavigateAPIBaseURL`) | `docs/integrations/nmd-backend.md`, `fenna-api-structure.md` |

## Profiles (what each flavor wires)

Every provider below picks by `AppFlavor` in a `...ForFlavor` function (grep `AppFlavor.demo` in `lib/`).

| Piece | `demo` | `dev` / `prod` |
|---|---|---|
| Settings | `FakeSettingsRepository` (`settings_repository_provider.dart:29`) | `DriftSettingsRepository` |
| Calendar providers, catalog, cache, sync | Signed-in fakes for the platform's sources, sample calendars, `FakeCalendarCache`, `FakeCalendarSyncRepository.demo` seeded relative to a fixed "now" (`calendar_providers_provider.dart:41`, `calendar_sync_repository_provider.dart:36-38`) | Real providers, drift cache and sync (`calendarLiveOverrides()`) |
| Permissions | `FakePermissionService`, all granted | Notification and location wrappers over EventKit on iOS, else unknown |
| Notifications | `FakeNotificationScheduler` | `LocalNotificationScheduler` (`notificationsLiveOverrides()`) |
| Location | `FakeLocationService` | `GeolocatorLocationService` |
| Background refresh | Not registered (`background_refresh.dart:63`) | Registered on iOS and Android |
| Groups | `FakeGroupsRepository` with `sample_groups.dart` | `NmdGroupsRepository` |
| Places and address search | `FakePlacesRepository.demo`, `FakeAddressSearch`; database not opened | Drift and Google Places, or `NoAddressSearch` |
| ETA | `FixedEtaEstimator` | `CachingEtaEstimator` (MapKit on iOS, ORS proxy on Android); `NoEtaEstimator` elsewhere |
| Group events | Seeded `FakeEventsRepository` | Empty in-memory |
| Debug controls in Settings and onboarding | Shown | `dev` shown, `prod` hidden |

Rule (`AGENTS.md`): sample data lives only in `test/fixtures/` and `lib/data/fakes/`, reached through the demo profile or tests.

## Shared components and tokens

| Component | Path | Use for |
|---|---|---|
| `AppPalette` `ThemeExtension` (semantic roles, light and dark; `primaryFill` for filled accents), read with `context.palette` | `lib/theme/app_palette.dart` | All color |
| `AppTheme.light/dark`, `AppTextStyles` (incl. tabular figures) | `lib/theme/app_theme.dart` | Themes (`main.dart:223-224`) |
| `AppSpacing`, `AppRadius`, `AppSizes`, `AppStroke`, `AppMotion` | `lib/theme/` | Spacing, radius, sizes, strokes, motion. Specs: `docs/design/theme/` |
| Strings | `lib/l10n/app_en.arb` | All user-facing text; English only |
| `NextStopHeroCard`, `LaterTodayStopCard` | `lib/features/home/widgets/` | Next Up and Assisted Care cards (take `HomeStop`) |
| `EventRowCard`, `PermissionEmptyState` | `lib/features/events/widgets/` | Event rows; permission empty states |
| `PlaceRowCard` | `lib/features/places/widgets/place_row_card.dart` | Place rows |
| `PermissionRecoverySheet.show`, `GroupInviteMembersSheet.show`, `PlaceEditorSheet.show`, `QrScanSheet.show` | see Routes | Recovery, invite, place editor, QR scan |
| Reference screen for token use | `lib/features/settings/appearance_page.dart` | |
| Private, not reusable as-is | `_NavBarItem` (`app_shell.dart:186`), labels from l10n: `navTabNextUp` (`:150`), `navTabEvents` (`:157`), and `placesTitle` / `settingsTitle` for tabs 3 and 4 (`:164,171`; no `navTab*` keys for them) | Promote when design asks |

## Platform differences

- **Maps and calendar defaults**: fresh installs get Apple Maps and Apple Calendar on iOS, Google Maps and Google Calendar elsewhere (`app_settings.dart:68-80`, `calendar_source.dart:16`).
- **iOS**: usage strings for camera, location when in use, and calendars (`Info.plist:5-6,135-140`); no notification string needed. Background: `fetch` mode plus BGTask identifier (`Info.plist:7-10,69-72`). Associated domain `applinks:fenna.tech` (`Runner.entitlements:7-10`). Swift sources: `AppDelegate.swift` (workmanager periodic task, notification center delegate, channels), `SceneDelegate.swift`, `EventKitChannel.swift`, `EtaChannel.swift` (channel `nmd/eta`), `SiriSnapshotChannel.swift` (channel `nmd/siri`), `AppIntents/` (App Shortcuts, iOS 18+), `CarPlay/CarPlaySceneDelegate.swift` and `CarPlayAnnouncer.swift` (CarPlay scene in `UIApplicationSceneManifest`, `UIApplicationSupportsMultipleScenes` true). Entitlements: associated domains, MSAL keychain group and `com.apple.developer.carplay-driving-task`. iPhone only (`TARGETED_DEVICE_FAMILY = 1`), automatic signing. The background engine does not register the EventKit, Siri or ETA channels (`AppDelegate.swift:14-21`).
- **Android**: permissions `INTERNET`, `ACCESS_NETWORK_STATE`, `CAMERA` (optional feature), `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION`, `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` (`AndroidManifest.xml:2-14`); invite App Links with `autoVerify` and the `navigatemyday://join` fallback (`:44-56`); notification receivers (`:75-83`); Apple Calendar is unavailable; no traffic in ETA; the `navigatemyday/app_identity` channel returns the signing SHA-1 for Places (`AGENTS.md` Dependencies).
- **iOS-first UI on both platforms**: Cupertino widgets and page transitions; permission recovery has separate iOS and Android copy.
- **Size classes**: no `LayoutBuilder` or `OrientationBuilder`, and no breakpoints; the only size reads are the Place editor sheet height (`place_editor_sheet.dart:596`) and the Assisted Care text-scale single-column switch (`assisted_care_home_page.dart:162-163`). iPhone only, portrait and landscape left/right (`Info.plist:79-84`), so landscape layouts are unspecified and untested.
- **Background**: periodic refresh every 30 min target (iOS BGAppRefresh, Android WorkManager, 15 min floor) that re-syncs the active non-Apple calendar and reschedules leave-by reminders (see Data layer). No push, no background location. Otherwise calendar refresh runs on launch, resume and user actions.
- **Tests**: widget, rule and unit tests under `test/` with fakes from `lib/data/fakes/`; no goldens, no `integration_test/`.

## Known gaps

Plans and ordering are in `docs/tasks.md`; this list only states what the code lacks.

- Groups hub strings are hard-coded English: title "Shared groups", "Create group" dialog, "Scan QR code", join labels, "Retry" (`groups_hub_page.dart:130-156,382,465,634,650`). The QR viewfinder box in the join card is a decorative icon (`:589-609`); scanning itself is the real `QrScanSheet`.
- ETA is missing while pending, without location permission, or on transit on Android; reminders need an ETA (RM-3), so they are not scheduled for those events. Background runs have no location, so they only keep an existing reminder (RM-10).
- Apple Calendar is not refreshed by the background run (EventKit is main-engine only); its events come from the cache.
- Group events are in memory only, never go to a calendar provider, and are invisible to the background run.
- `leaveByReminders` defaults to on, but notification permission is only requested from onboarding step 3 or by toggling the switch in Settings.
- Siri/App Shortcuts (iOS 18+) and the CarPlay Driving Task scene (one `CPListTemplate` from the Siri snapshot) exist.
- Shell and sheets are not adaptive for landscape.
