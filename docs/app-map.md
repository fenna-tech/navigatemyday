# App map

Maintained by `app-bridge`. Terse, factual, with paths. Update it whenever something is found missing. Code wins over docs.

State as of `main` after PR #18 (2026-11-15). Plans live in `docs/tasks.md` (M9 to M15); this file describes only what the code does now. Per-file migration history: `docs/legacy-inventory.md`.

Stack in one line: Flutter 3.47 / Dart 3.13, Riverpod 2 (codegen plus a few hand-written providers), freezed + json_serializable, dio, drift (SQLite, schema v3), `flutter_secure_storage`, gen-l10n (English only), no router (`pubspec.yaml`, `AGENTS.md` Project conventions).

## Identity and build

| Item | Value | Source |
|---|---|---|
| iOS bundle ID | `tech.fenna.navigatemyday` (tests: `.RunnerTests`) | `ios/Runner.xcodeproj/project.pbxproj:394,577,601` |
| iOS minimum | iOS 16.0 | `project.pbxproj:369,498,550` |
| Android `applicationId` / `namespace` | `tech.fenna.navigatemyday` | `android/app/build.gradle.kts:19,29` |
| Android release signing | `android/key.properties` when present, else the debug config | `build.gradle.kts:42-59` |
| Native flavors | none: one identity for every build | `docs/tasks.md` M1 |
| Profile | `APP_FLAVOR` = `dev` (default, also for unknown values) / `prod` / `demo`, from `--dart-define-from-file=env/<name>.json` | `lib/core/config/app_env.dart:2-23`, `env/*.example.json` |
| Other compile-time keys | `GOOGLE_IOS_CLIENT_ID`, `GOOGLE_WEB_CLIENT_ID`, `GOOGLE_MAPS_API_KEY`, `GOOGLE_PLACES_API_KEY_IOS/_ANDROID`, `MSAL_CLIENT_ID`, `MSAL_TENANT_ID` (empty means `common`), `NMD_API_BASE_URL` (default `https://fenna.tech/api/nmd`) | `app_env.dart:25-74` |

## Routes

There is no router. `MaterialApp(home:)` switches `OnboardingFlow` / `AppShell` on `settings.hasOnboarded` (`lib/main.dart:158-160`). Tabs are an `IndexedStack` (`lib/app/app_shell.dart:66-74`); everything else is an imperative `Navigator.push` (`CupertinoPageRoute`) or a modal.

| Route | Screen widget | Guard | Entry points |
|---|---|---|---|
| `home:` onboarding | `OnboardingFlow`, 4 steps: welcome, calendar, permissions, maps/mode (`lib/features/onboarding/onboarding_flow.dart:20,179-183`) | `!hasOnboarded` (default `false`, `lib/data/settings/models/app_settings.dart:58`). Fresh installs see it | Cold start; Settings "Replay onboarding" (`settings_page.dart:351`) |
| Onboarding "Join a shared group" | Completes onboarding, then pushes `GroupsHubPage` after the first frame | | `lib/main.dart:128-138` |
| `home:` app | `AppShell` | `hasOnboarded` | Cold start |
| Tab 0 "Next Up" | `HomePage` (`lib/features/home/home_page.dart`), or `AssistedCareHomePage` when `assistedCareEnabled` (`app_shell.dart:61-63`) | `assistedCareEnabled` | Bottom bar (`app_shell.dart:97-103`) |
| Assisted Care, no tabs | `AssistedCareHomePage` as the whole screen | `assistedCareEnabled && !showPageBar` (`app_shell.dart:57-59`) | Settings toggle; onboarding step 4 |
| Tab 1 "Events" | `EventsPage` (`lib/features/events/events_page.dart:26`) | none | Bottom bar; Next Up empty state |
| Tab 2 "Places" | `PlacesPage` (`lib/features/places/places_page.dart`) | none | Bottom bar |
| Tab 3 "Settings" | `SettingsPage` | none | Bottom bar |
| Push | `CalendarPickerPage` (`settings_page.dart:260`), `GroupsHubPage` (`:275`), `AppearancePage` (`:334`) | none | Settings rows |
| Push | `GroupDetailPage` (`lib/features/groups/group_detail_page.dart`) | none; no role gating of the screen | Hub row, after create or join |
| Modal sheets | `EventDetailSheet`, `EventEditorSheet` (`lib/features/events/widgets/`), `PlaceEditorSheet` (`lib/features/places/widgets/place_editor_sheet.dart:96`), `GroupInviteMembersSheet` (`.../group_invite_members_sheet.dart:22`), `PermissionRecoverySheet` (`lib/features/settings/widgets/permission_recovery_sheet.dart:41`), Home stop detail (`home_page.dart:75`) | none | Row taps, "+" buttons, permission banners |
| Action sheets / dialogs | Travel mode, Maps app, calendar source (`settings_page.dart:67-159`); create group and the mock QR dialog (`groups_hub_page.dart:94,154`) | none | In-screen |
| Debug rows | Settings debug controls | `showDebugControlsFor(flavor)`: `dev` and `demo` only (`lib/core/config/app_flavor_provider.dart:10`, `settings_page.dart:173,354`) | |
| Deep links | None. URL types registered are OAuth callbacks only: Google reversed client ID and `msauth.<bundle id>` (`ios/Runner/Info.plist:69-87`); Android `msauth` scheme on `BrowserTabActivity` (`AndroidManifest.xml:38-48`) | | |
| Notifications | None | | |

Shell refreshers `NowRefresher` / `HomeRefresher` wrap the shell so "now" stays current on every tab (`app_shell.dart:53-55`). On app resume: permissions re-read, calendar accounts restored, events refreshed (`main.dart:94-124`).

## State ownership

Riverpod everywhere. `ProviderContainer` is built in `main()` with three groups of overrides: `initialSettingsProvider` (settings read before the first frame), `secureStoreProvider`, and `calendarLiveOverrides()` (`main.dart:30-40`). Plugin-importing providers cannot live in generator inputs (`build.yaml`), so they are wired at the root. Hand-written providers below are not `@riverpod` for that reason.

| State | Provider | Path | Persisted? |
|---|---|---|---|
| Settings and `hasOnboarded` | `settingsNotifierProvider` (`SettingsNotifier`) | `lib/features/settings/providers/settings_notifier.dart:37,195` | Yes: drift `stored_settings` via `SettingsRepository` |
| OS permission statuses (calendar, location, notifications) | `permissionStatusNotifierProvider` (generated) | `.../providers/permission_status_provider.dart:48` | No; re-read on resume and on `PermissionService.changes` |
| Calendar connection per source | `calendarAccountsProvider` (hand-written `Notifier<Map<CalendarSource, AccountStatus>>`) | `lib/data/calendars/accounts/calendar_accounts.dart:35,40` | No (rebuilt by `restoreAll`; credentials stay in the sign-in plugins) |
| Calendar access for the active source | `activeCalendarAccessProvider` (hand-written) | `lib/features/settings/providers/calendar_access_provider.dart:29` | No |
| Calendars per source (catalog) | `calendarsBySourceProvider` | `.../providers/calendars_provider.dart:22` | No (choices are in settings) |
| Events list, group events, ETA, travel overrides | `eventsProvider` (hand-written `AutoDisposeNotifier<List<CalendarEvent>>`, class `Events`) | `lib/features/events/providers/events_provider.dart:77,610` | Calendar events: drift cache. Group events: in memory only. Kept alive by `AppShell` (`app_shell.dart:35`) |
| Next Up stops | `homeStopsProvider` (hand-written, derived from events, settings, access, now) | `lib/features/home/providers/home_stops_provider.dart:25` | No |
| "Now" | `currentNowProvider` (refreshed on resume and at local midnight), `sessionNowProvider`, `clockProvider` | `lib/data/clock_providers.dart:11,19,29` | No |
| Groups, members, places, events, day sheets, sync cursor | `groupsNotifierProvider` (generated, keep-alive) | `lib/features/groups/providers/groups_notifier.dart:20` | No (memory); tokens and device id in secure storage |
| Saved places (private) | `savedPlacesProvider` (`StreamProvider`), `placeEntriesProvider` (private plus shared, deduped), `hasGroupsProvider`, `placesActionsProvider` | `lib/features/places/providers/places_providers.dart:23,52,83`, `places_notifier.dart:244` | Yes: drift `saved_places` |
| Assisted Care data | `assistedCareSyncProvider` (once-per-launch restore and sync), `assistedCareStopsProvider`, `assistedCarePlacesProvider` | `lib/features/assisted_care/providers/` | No |
| Selected tab | `_AppShellState._currentIndex` | `app_shell.dart:27` | No |
| Places search and filter (`PlacesFilter`: all, pinned, mine, groups) | widget state | `places_page.dart:34-35`, `places_selection.dart:5` | No |

## Data layer (`lib/data/**`)

Repositories return `Result<T, AppFailure>` (`lib/data/result.dart`, `lib/data/groups/app_failure.dart`); no transport, parse or storage exception reaches the UI.

| Domain | Interface -> real impl | Fake (demo and tests) | Notes |
|---|---|---|---|
| Groups (NMD backend) | `GroupsRepository` (`groups/groups_repository.dart:47`) -> `NmdGroupsRepository` | `fake_groups_repository.dart` | dio client `lib/data/http/nmd_dio.dart`: `X-Device-Id`, per-group bearer via `kGroupIdExtra`, `Idempotency-Key`, 401 restore-once, `RetryPolicy` 2 retries on 429/502/503/504 (`nmd_dio.dart:11-70`). `syncAll`: max 50 pages, one 410 reset, one 401 restore (`groups_repository.dart:71-82`). Contract: `docs/integrations/nmd-backend.md` |
| Places (saved) | `PlacesRepository` -> `DriftPlacesRepository` | `fake_places_repository.dart` | Fields in `places/models/saved_place.dart:15-48`; Google coordinates renewed or cleared after 30 days by `PlaceCoordinateRefresher` (`place_coordinate_refresher.dart:9`) |
| Address search | `AddressSearch` -> `GooglePlacesAddressSearch`, or `NoAddressSearch` when the platform key is empty | `fake_address_search.dart` | `places_providers.dart:58-72`. iOS and Android keys are separate; Android SHA-1 via channel `navigatemyday/app_identity` (`method_channel_android_cert_lookup.dart:6`). `docs/integrations/google-places.md` |
| Settings | `SettingsRepository` -> `DriftSettingsRepository` | `fake_settings_repository.dart` | Fields: `lib/data/settings/models/app_settings.dart:33-59` |
| Calendar providers | `CalendarProvider` (`calendars/providers/calendar_provider.dart`) -> `GoogleCalendarProvider`, `MicrosoftCalendarProvider`, `AppleCalendarProvider` (iOS only, `CalendarSource.isAvailableOn`, `models/calendar_source.dart:12`) | `fake_calendar_provider.dart`, `fake_google_auth.dart`, `fake_msal_client.dart`, `fake_eventkit_api.dart` | Built only in `calendarLiveOverrides()` (`calendar_live_overrides.dart:30-45`); without it dev and prod see every source `unavailable` |
| Accounts | `CalendarAccounts` notifier | | States `unavailable / notConfigured / signedOut / connecting / connected / needsReauth / denied` (`accounts/models/account_status.dart:9-32`). `restoreAll` at startup and on resume; account switch clears that source's cache |
| Calendar sync | `CalendarSyncRepository` -> `DriftCalendarSyncRepository` over `CalendarCache` | `fake_calendar_sync_repository.dart`, `fake_calendar_cache.dart` | Reads stream the cache and never wait for the network. Window: local today 00:00 to today + 31 days, daily token reset, single flight per source, partial failure per calendar, writes need the network, no queue, only the single occurrence of recurring events (`docs/integrations/calendar-sync.md`) |
| Calendar catalog | `CalendarCatalog` -> `ProviderCalendarCatalog` (`EmptyCalendarCatalog` without providers) | `fake_calendar_catalog.dart` | `calendar_catalog_provider.dart:19-41` |
| Permissions | `PermissionService` (`permissions/permission_service.dart:28`): calendar, location, notifications, `openAppSettings`, `onAppResumed`, `changes` | `fake_permission_service.dart` (everything granted) | iOS dev and prod: `EventKitPermissionService` for calendar only. Location and notifications, and every other platform: `UnknownPermissionService` (conservative, never granted) (`permission_service_provider.dart:28-49`, `calendar_live_overrides.dart:71-78`) |
| ETA | `EtaEstimator` -> `CachingEtaEstimator` (10 min cache, 2 min within 30 min of the event, single-flight, max 3 concurrent) over Apple MapKit on iOS (`nmd/eta`, traffic-aware) or the NMD `/eta` proxy on Android (no traffic); `NoEtaEstimator` elsewhere | `FixedEtaEstimator` (fixed table per travel mode) | `eta/eta_estimator_provider.dart`; live wiring `etaLiveOverrides()` in `main.dart`; origin from `locationLiveOverrides()` |
| Maps hand-off | `MapsLauncher` -> `UrlMapsLauncher` | `fake_maps_launcher.dart` | See Integrations |
| Group events (local) | `EventsRepository` -> `InMemoryEventsRepository` | `fake_events_repository.dart` | In memory only; the demo seed contributes only the group event ("Care Team Check-in") (`events_provider.dart:48-54`) |
| Secure storage | `SecureStore` -> `FlutterSecureStore` (wired in `main()`) | `fake_secure_store.dart` | Keys `nmd.deviceID`, `nmd.token.<groupId>` |
| Clock | `Clock` -> `SystemClock`; `FixedClock` in fakes | | `clock_providers.dart` |

### Database (drift, `lib/data/db/app_database.dart`)

`schemaVersion = 3` (`:36`). Tables: `SavedPlaces`, `StoredSettings`, `CachedEvents`, `CalendarSyncStates`, `CalendarCacheOwners` (`:19-25`). Migrations: v1 to v2 creates `stored_settings`; v2 to v3 creates the three calendar cache tables (`:43-53`). Add `from < 4` steps for the next change. Opened by `app_database_connection.dart` (kept out of generator inputs); tests use `AppDatabase.inMemory()`. Demo flavor never opens it for places or calendars.

## Screen data sources

| Screen | Data | Source | Latency and failure modes |
|---|---|---|---|
| Next Up (`HomePage`) | Today's timed, not-ended, single-day events with a non-blank location, ordered by start, end, title, id (`home_stops_provider.dart:16-24`); ETA; travel mode | Events cache (calendar providers) | Empty with `hasCalendarAccess: false` unless access is `fullAccess` (`:33-35`). ETA is live in dev and prod (`CachingEtaEstimator`); none while pending, without location permission, or on transit on Android |
| Assisted Care home | Same stops; care places = shared places of the assisted group, else private places, first `assistedCareMaxPlaces` (`assisted_care_places_provider.dart:39-67`) | Events cache, Groups, saved places | Sync once per launch; failures are logged, no banner (`assisted_care_sync_provider.dart:7-14`); pull to refresh (`assisted_care_home_page.dart:168`) |
| Events | Events of the active source's chosen calendars plus local group events, grouped by local day, sorted; ETA; read-only flag per calendar | Provider cache plus in-memory group events | Cache streams without waiting. Network refresh on pull and retry (`events_page.dart:131,204`) and on app resume (`main.dart:120`); offline notice from `SyncOutcome` (`events_page.dart:311`); permission empty states (`events_page.dart:50-75`) |
| Event detail and editor | Event, writable calendars, saved-place chips, address suggestions | Calendar choice, saved places, Places API | Writes need network; read-only events cannot be edited; no queue |
| Places | Private plus shared places, search (name, address, Siri phrase, group), filter chips | drift, Groups state | Read errors are stream errors that recover on the next emission (`places_providers.dart:17-22`). Groups chip hidden without groups (`places_page.dart:146-152`) |
| Settings, calendar picker, appearance | Settings, account status per source, calendars per source, OS permission state | drift, accounts, catalog, `PermissionService` | Picker shows `needsReauth`, `notConfigured`, `denied` states; `admin_consent_required` comes from `SyncOutcome.failures` |
| Groups hub, detail, invite sheet | Groups, members (owner only gets counts), places, events, day sheets | NMD backend | Failures mapped with `GroupStrings.failure`; sync banner from `GroupsState.syncFailure` |

Not available anywhere: notifications or leave-by alerts, background refresh, camera or QR scanning, group events in calendar providers (D1), recurring-series edits, calendar event notes.

## Auth and permission states

| State | How detected | Where handled |
|---|---|---|
| No user account | The app has no sign-in of its own. Groups use a device ID plus per-group tokens | `lib/data/groups/group_token_store.dart`, `lib/data/storage/device_id_store.dart` |
| Provider not configured | Missing client ID: Google `isConfigured` from `GoogleAuth` (`google_calendar_provider.dart:72`), Microsoft `_clientId.isNotEmpty` (`microsoft_calendar_provider.dart:101`) | `CalendarConnection.notConfigured`; access reads as `denied` (`calendar_access_provider.dart:44-48`) |
| Signed out, connecting, needs re-auth | `CalendarAccounts` | `signedOut` reads `notDetermined`; `connecting` reads null (no "Connect" flash); `needsReauth` keeps cached events and reads `denied` |
| Microsoft admin consent | `admin_consent_required` is not a re-auth trigger | Shown from `SyncOutcome.failures` (`docs/integrations/calendar-sync.md`) |
| Scopes | Google: `calendar.events`, `calendar.calendarlist.readonly` (`google_auth.dart:14-23`). Microsoft: `User.Read`, `Calendars.ReadWrite` (`microsoft_calendar_provider.dart:25-27`) | `docs/integrations/google.md`, `microsoft.md` |
| Apple calendar permission | EventKit via `EventKitPermissionService`: `fullAccess`, `writeOnly` (iOS 17 add-only, not enough to read), `denied`, `notDetermined` | Events empty states, picker warning, `PermissionRecoverySheet` ("Open settings" calls `openAppSettings`, `app-settings:`) |
| Location and notification permissions | Statuses exist in `PermissionService`; both read as the unknown service today | No usage strings in `Info.plist` (only calendars, `:97-100`); onboarding step 3 toggles are not OS requests |
| Group token missing or expired | 401 | Restore once and retry inside the dio layer |
| Group role | `owner` / `editor` / `viewer` on `SharedGroup` | Owner-only member management; viewer limits are partial (see `docs/integrations/nmd-backend.md`) |

## Integrations

| Integration | Facts | Where |
|---|---|---|
| Google Calendar | Google sign-in plus Calendar REST over `createProviderDio` (retry, `Retry-After`); sync tokens; all-day end date exclusive | `lib/data/calendars/google/`, `docs/integrations/google.md` |
| Microsoft Graph | MSAL via `PluginMsalClient`; all-day events written in the device time zone (`device_time_zone.dart`); keychain group `com.microsoft.adalcache` | `lib/data/calendars/microsoft/`, `ios/Runner/Runner.entitlements`, `docs/integrations/microsoft.md` |
| Apple Calendar (EventKit) | Method channel `nmd/eventkit` (`eventkit_channel.dart:6`): `authorizationStatus`, `requestFullAccess`, `calendars`, `events`, `save`, `delete`, `defaultCalendarId`. Registered in `AppDelegate.swift:15-16`; native side `ios/Runner/EventKitChannel.swift`. iOS only | `lib/data/calendars/apple/`, `docs/integrations/apple-calendar.md` |
| Google Places (New) | Address suggestions and Place Details; per-platform restricted keys; empty key disables suggestions (manual entry stays) | `lib/data/places/`, `docs/integrations/google-places.md` |
| Maps hand-off | `UrlMapsLauncher.openDirections`: no origin, no auto-start. Apple Maps unified URL on iOS 18.4+, legacy `daddr` URL below (cycling has no flag); Google Maps `https://www.google.com/maps/dir/`; Android falls back to `geo:`. Blank address returns false. Preference stored in settings; unsupported choice falls back to platform default (`url_maps_launcher.dart:20-126`). Android `<queries>` for `https`, `geo`, `text/plain` (`AndroidManifest.xml:61-73`) | `docs/integrations/maps.md` |
| Siri / App Shortcuts / CarPlay | `SiriSnapshotSync` (`lib/features/siri/siri_snapshot_sync.dart`) builds the snapshot (`siri_snapshot_builder.dart`) and publishes it via `SiriSnapshotPublisher` (`lib/data/siri/`, channel `nmd/siri`, `publishSnapshot`, iOS only; no-op elsewhere). App Shortcuts (iOS 18+, `ios/Runner/AppIntents/`) and the CarPlay scene (`ios/Runner/CarPlay/`) read it from `UserDefaults` key `nmd.siri.snapshot`. Directions URLs, including CarPlay `carUrl`/`carFallbackUrl` (`lib/data/maps/car_maps_urls.dart`), are built in Dart. Stops and CarPlay places follow Assisted Care mode when it is on | `docs/integrations/siri.md` |
| NMD backend | `fenna.tech/api/nmd` (also in `Info.plist:101-102` as `NavigateAPIBaseURL`) | `docs/integrations/nmd-backend.md`, `fenna-api-structure.md` |

## Profiles (what each flavor wires)

Every provider below picks by `AppFlavor` in a `...ForFlavor` function (grep `AppFlavor.demo` in `lib/`).

| Piece | `demo` | `dev` / `prod` |
|---|---|---|
| Settings | `FakeSettingsRepository` (`settings_repository_provider.dart:29`) | `DriftSettingsRepository` |
| Calendar providers, catalog, cache, sync | Signed-in fakes for the platform's sources, sample calendars, `FakeCalendarCache`, `FakeCalendarSyncRepository.demo` seeded relative to a fixed "now" (`calendar_providers_provider.dart:41-47`, `calendar_sync_repository_provider.dart:36-38`) | Real providers, drift cache and sync (`calendarLiveOverrides()`) |
| Permissions | `FakePermissionService`, all granted | EventKit on iOS (calendar only), else unknown |
| Groups | `FakeGroupsRepository` with `sample_groups.dart` | `NmdGroupsRepository` |
| Places and address search | `FakePlacesRepository.demo`, `FakeAddressSearch`; database not opened | Drift and Google Places, or `NoAddressSearch` |
| ETA | `FixedEtaEstimator` | `CachingEtaEstimator` (MapKit on iOS, `/eta` proxy on Android); `NoEtaEstimator` elsewhere |
| Group events | Seeded `FakeEventsRepository` | Empty in-memory |
| Debug controls in Settings | Shown | `dev` shown, `prod` hidden |

Rule (`AGENTS.md`): sample data lives only in `test/fixtures/` and `lib/data/fakes/`, reached through the demo profile or tests.

## Shared components and tokens

| Component | Path | Use for |
|---|---|---|
| `AppPalette` `ThemeExtension` (semantic roles, light and dark; `primaryFill` for filled accents), read with `context.palette` | `lib/theme/app_palette.dart` | All color |
| `AppTheme.light/dark`, `AppTextStyles` (incl. tabular figures) | `lib/theme/app_theme.dart` | Themes (`main.dart:154-156`) |
| `AppSpacing`, `AppRadius`, `AppSizes`, `AppStroke`, `AppMotion` | `lib/theme/` | Spacing, radius, sizes, strokes, motion. Specs: `docs/design/theme/` |
| Strings | `lib/l10n/app_en.arb` (+ `lib/features/*/*_strings.dart` helpers) | All user-facing text; English only |
| `NextStopHeroCard`, `LaterTodayStopCard` | `lib/features/home/widgets/` | Next Up and Assisted Care cards (take `HomeStop`) |
| `EventRowCard`, `PermissionEmptyState` | `lib/features/events/widgets/` | Event rows; permission empty states |
| `PlaceRowCard` | `lib/features/places/widgets/place_row_card.dart` | Place rows |
| `PermissionRecoverySheet.show`, `GroupInviteMembersSheet.show`, `PlaceEditorSheet.show` | see Routes | Recovery, invite, place editor |
| Reference screen for token use | `lib/features/settings/appearance_page.dart` | |
| Private, not reusable as-is | `_NavBarItem` (`app_shell.dart:133`, hard-coded labels 'Next Up' / 'Events' / 'Places' / 'Settings' at `:98-122`) | Promote when design asks |

## Platform differences

- **Maps and calendar defaults**: fresh installs get Apple Maps and Apple Calendar on iOS, Google Maps and Google Calendar elsewhere (`app_settings.dart:66-73`, `calendar_source.dart:16`).
- **iOS**: calendar usage strings only (`Info.plist:97-100`); no location, notification or camera entries. Swift sources: `AppDelegate.swift`, `SceneDelegate.swift`, `EventKitChannel.swift`, `SiriSnapshotChannel.swift` (channel `nmd/siri`), `AppIntents/` (App Shortcuts, iOS 18+), `CarPlay/CarPlaySceneDelegate.swift` (CarPlay scene in `UIApplicationSceneManifest`, `UIApplicationSupportsMultipleScenes` true). Entitlements: MSAL keychain group and `com.apple.developer.carplay-driving-task`. iPhone only (`TARGETED_DEVICE_FAMILY = 1`), automatic signing.
- **Android**: permissions `INTERNET` and `ACCESS_NETWORK_STATE` only (`AndroidManifest.xml:2,4`); Apple Calendar is unavailable; the `navigatemyday/app_identity` channel returns the signing SHA-1 for Places (`AGENTS.md` Dependencies).
- **iOS-first UI on both platforms**: Cupertino widgets and page transitions; permission recovery copy still says iOS settings.
- **Size classes**: no `LayoutBuilder`, `OrientationBuilder` or adaptive layout; iPhone only, portrait and landscape left/right (`Info.plist`), so landscape layouts are unspecified and untested.
- **Background**: none. No background fetch, push, or scheduled work; calendar refresh runs on launch, resume and user actions only.
- **Tests**: widget, rule and unit tests under `test/` with fakes from `lib/data/fakes/`; no goldens, no `integration_test/`.

## Known gaps

Plans and ordering are in `docs/tasks.md`; this list only states what the code lacks.

- The QR scanner in the Groups hub is a mock dialog with a placeholder viewfinder and hard-coded English (`groups_hub_page.dart:154-190,579-625`); no camera access. Join flow: M11.
- Live ETA (M13): dev and prod use `CachingEtaEstimator`; Next Up and Events show no travel time while the estimate is pending, without location permission, or on transit on Android.
- `leaveByReminders` is stored (`app_settings.dart:37`) but nothing schedules a notification; location and notification permissions are not requested. M14.
- No destination announcement (M12). Siri/App Shortcuts (M9, iOS 18+) and the CarPlay Driving Task scene (M10, one `CPListTemplate` from the Siri snapshot) exist.
- Group events are in memory only and never go to a calendar provider.
- `AppShell` tab labels and the Groups hub QR dialog still use hard-coded strings. M15.
- Shell and sheets are not adaptive for landscape.
