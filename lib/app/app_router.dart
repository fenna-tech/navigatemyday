import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/app/app_shell.dart';
import 'package:navigatemyday/app/pending_reminder_event.dart';
import 'package:navigatemyday/data/links/deep_link_providers.dart';
import 'package:navigatemyday/features/assisted_care/assisted_care_home_page.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/groups/group_detail_page.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/home/home_page.dart';
import 'package:navigatemyday/features/onboarding/onboarding_flow.dart';
import 'package:navigatemyday/features/places/places_page.dart';
import 'package:navigatemyday/features/settings/appearance_page.dart';
import 'package:navigatemyday/features/settings/calendar_picker_page.dart';
import 'package:navigatemyday/features/settings/pages/about_settings_page.dart';
import 'package:navigatemyday/features/settings/pages/assisted_care_settings_page.dart';
import 'package:navigatemyday/features/settings/pages/calendars_settings_page.dart';
import 'package:navigatemyday/features/settings/pages/navigation_settings_page.dart';
import 'package:navigatemyday/features/settings/pages/reminders_settings_page.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';

/// The root navigator: pushed pages, sheets, dialogs and onboarding (spec 2.1).
/// Every pushed page uses it as `parentNavigatorKey`, so it covers the shell
/// and its pill (V-NAV-25).
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

/// Dismisses every sheet, dialog and imperatively pushed page above the
/// shell, then goes to [location]. Reminder taps and invite links enter
/// through here (V-NAV-18, V-NAV-19): `go` alone is not relied on to close
/// pageless routes.
///
/// Only pageless routes are popped. Page-backed routes (Settings, the Groups
/// hub) are left to go_router: popping them would leave its location unchanged
/// and a following `go` to the same location would be a no-op, so no page
/// would be left. `go` rebuilds the page stack and drops what it no longer
/// needs.
void goDismissingOverlays(GoRouter router, String location) {
  rootNavigatorKey.currentState?.popUntil((route) => route.settings is Page);
  router.go(location);
}

/// Bumps when a setting the redirect depends on changes.
class _RouterRefresh extends ChangeNotifier {
  void bump() => notifyListeners();
}

/// The app router (V-NAV-1..V-NAV-28). Hand-written, not generated: this file
/// imports Flutter (see `build.yaml`). It is never rebuilt on settings changes;
/// a [_RouterRefresh] re-runs the redirect instead.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh();
  final placesKey = GlobalKey<NavigatorState>(debugLabel: 'places');
  final homeKey = GlobalKey<NavigatorState>(debugLabel: 'home');
  final eventsKey = GlobalKey<NavigatorState>(debugLabel: 'events');

  // "Join a shared group" or a join link before onboarding finished: open the
  // Groups hub afterwards (V-NAV-19, V-ONB-3).
  var hubAfterOnboarding = false;

  ref.listen(
    settingsNotifierProvider.select(
      (s) => (s.hasOnboarded, s.assistedCareEnabled, s.showPageBar),
    ),
    (_, _) => refresh.bump(),
  );

  var disposed = false;

  // Provider writes from `redirect` are deferred to a microtask: a redirect can
  // run while the tree builds (the initial location, a refresh), and Riverpod
  // throws when a provider changes during build. The microtask runs before the
  // next frame, so the Groups hub prefill (its own microtask in `initState`)
  // and the shell's reminder listener still see the value.
  void deferred(void Function() write) {
    Future<void>.microtask(() {
      if (!disposed) write();
    });
  }

  /// The single redirect (spec 2.1). Reads providers but never writes them
  /// synchronously; see [deferred].
  String? redirect(BuildContext context, GoRouterState state) {
    final settings = ref.read(settingsNotifierProvider);
    final segments = state.uri.pathSegments;
    final path = state.uri.path;
    final acNoPill = settings.assistedCareEnabled && !settings.showPageBar;

    // 1. Invite link: keep the code, never join.
    if (segments.length == 2 && segments[0] == 'join') {
      final code = segments[1];
      deferred(() => ref.read(pendingJoinCodeProvider.notifier).offer(code));
      if (!settings.hasOnboarded) {
        hubAfterOnboarding = true;
        return AppRoutes.onboarding;
      }
      return AppRoutes.groups;
    }

    // 2. Reminder tap: remember the event, show the list it belongs to.
    final reminderId = switch (segments) {
      ['events', final id] => id,
      ['home', 'event', final id] => id,
      _ => null,
    };
    if (reminderId != null && settings.hasOnboarded) {
      deferred(
        () =>
            ref.read(pendingReminderEventProvider.notifier).state = reminderId,
      );
      return segments[0] == 'events' && !acNoPill
          ? AppRoutes.events
          : AppRoutes.home;
    }

    // 3. Onboarding gate.
    if (!settings.hasOnboarded) {
      return path == AppRoutes.onboarding ? null : AppRoutes.onboarding;
    }

    // 4. Onboarding done: Home, or the hub when a join is waiting.
    if (path == AppRoutes.onboarding) {
      final toHub =
          hubAfterOnboarding || ref.read(pendingJoinCodeProvider) != null;
      hubAfterOnboarding = false;
      return toHub ? AppRoutes.groups : AppRoutes.home;
    }

    // 5. Assisted Care without the pill: Home is the only branch.
    if (acNoPill &&
        segments.isNotEmpty &&
        (segments[0] == 'places' || segments[0] == 'events')) {
      return AppRoutes.home;
    }
    return null;
  }

  CupertinoPage<void> page(GoRouterState state, Widget child) =>
      CupertinoPage<void>(key: state.pageKey, child: child);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.home,
    refreshListenable: refresh,
    redirect: redirect,
    routes: [
      GoRoute(
        path: AppRoutes.onboarding,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => OnboardingFlow(
          onJoinGroup: () {
            hubAfterOnboarding = true;
            ref.read(settingsNotifierProvider.notifier).completeOnboarding();
          },
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            navigatorKey: placesKey,
            routes: [
              GoRoute(
                path: AppRoutes.places,
                builder: (context, state) => const PlacesPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: homeKey,
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const _HomeBranchRoot(),
                routes: [
                  GoRoute(
                    path: 'settings',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        page(state, const SettingsPage()),
                    // Settings subpages and the calendar picker (spec 2.1,
                    // V-SET-3), all on the root navigator above the shell.
                    routes: [
                      GoRoute(
                        path: 'navigation',
                        parentNavigatorKey: rootNavigatorKey,
                        pageBuilder: (context, state) =>
                            page(state, const NavigationSettingsPage()),
                      ),
                      GoRoute(
                        path: 'reminders',
                        parentNavigatorKey: rootNavigatorKey,
                        pageBuilder: (context, state) =>
                            page(state, const RemindersSettingsPage()),
                      ),
                      GoRoute(
                        path: 'calendars',
                        parentNavigatorKey: rootNavigatorKey,
                        pageBuilder: (context, state) =>
                            page(state, const CalendarsSettingsPage()),
                        routes: [
                          GoRoute(
                            path: 'choose',
                            parentNavigatorKey: rootNavigatorKey,
                            pageBuilder: (context, state) =>
                                page(state, const CalendarPickerPage()),
                          ),
                        ],
                      ),
                      GoRoute(
                        path: 'assisted-care',
                        parentNavigatorKey: rootNavigatorKey,
                        pageBuilder: (context, state) =>
                            page(state, const AssistedCareSettingsPage()),
                      ),
                      GoRoute(
                        path: 'appearance',
                        parentNavigatorKey: rootNavigatorKey,
                        pageBuilder: (context, state) =>
                            page(state, const AppearancePage()),
                      ),
                      GoRoute(
                        path: 'about',
                        parentNavigatorKey: rootNavigatorKey,
                        pageBuilder: (context, state) =>
                            page(state, const AboutSettingsPage()),
                      ),
                      GoRoute(
                        path: 'groups',
                        name: 'groups',
                        parentNavigatorKey: rootNavigatorKey,
                        pageBuilder: (context, state) =>
                            page(state, const GroupsHubPage()),
                        routes: [
                          GoRoute(
                            path: ':groupId',
                            parentNavigatorKey: rootNavigatorKey,
                            pageBuilder: (context, state) => page(
                              state,
                              GroupDetailPage(
                                groupId: state.pathParameters['groupId']!,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: eventsKey,
            routes: [
              GoRoute(
                path: AppRoutes.events,
                builder: (context, state) => const EventsPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    disposed = true;
    router.dispose();
    refresh.dispose();
  });
  return router;
});

/// The Home branch root: Assisted Care Home or the regular Home, switching
/// live when the setting changes (V-NAV-22).
///
/// Uses `listenManual` rather than `ref.watch`: riverpod 3 pauses watch
/// subscriptions while the branch is hidden (TickerMode off), e.g. under Settings.
class _HomeBranchRoot extends ConsumerStatefulWidget {
  const _HomeBranchRoot();

  @override
  ConsumerState<_HomeBranchRoot> createState() => _HomeBranchRootState();
}

class _HomeBranchRootState extends ConsumerState<_HomeBranchRoot> {
  late bool _assistedCare;

  @override
  void initState() {
    super.initState();
    _assistedCare = ref.read(
      settingsNotifierProvider.select((s) => s.assistedCareEnabled),
    );
    ref.listenManual(
      settingsNotifierProvider.select((s) => s.assistedCareEnabled),
      (prev, next) {
        if (next != _assistedCare) setState(() => _assistedCare = next);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return _assistedCare ? const AssistedCareHomePage() : const HomePage();
  }
}
