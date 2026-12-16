import 'dart:async';

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/app/app_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/background/background_refresh.dart';
import 'package:navigatemyday/data/background/live_overrides.dart';
import 'package:navigatemyday/data/links/app_links_deep_link_source.dart';
import 'package:navigatemyday/data/links/deep_link_providers.dart';
import 'package:navigatemyday/data/links/join_link.dart';
import 'package:navigatemyday/data/settings/settings_repository.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_sync.dart';
import 'package:navigatemyday/ui/app_toast.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Periodic leave-by refresh (WorkManager / BGAppRefresh). Never throws; not
  // awaited so the first frame does not wait for the platform call.
  unawaited(registerBackgroundRefresh());
  await initializeDateFormatting();

  // The settings are read before the first frame, so the first route
  // (onboarding or the shell) and the theme are right from the start (S-R6).
  // A failed read falls back to the defaults.
  late final AppSettings startupSettings;
  final container = ProviderContainer(
    retry: noProviderRetry,
    overrides: [
      initialSettingsProvider.overrideWith((ref) => startupSettings),
      // Universal / App Links and the legacy scheme (plugin: it cannot be
      // imported from provider files, see build.yaml).
      deepLinkSourceProvider.overrideWithValue(AppLinksDeepLinkSource()),
      // Secure store, calendar providers, location, ETA and notifications:
      // shared with the background refresh container so they cannot drift.
      ...liveOverrides(),
    ],
  );
  startupSettings = await container
      .read(settingsRepositoryProvider)
      .loadOrDefaults();

  // Silently restores the calendar sessions (no UI). Not awaited: the first
  // frame must not wait for the network; the accounts state updates when done.
  unawaited(
    container.read(calendarAccountsProvider.notifier).restoreAll().catchError((
      Object e,
    ) {
      debugPrint('Calendar account restore failed: ${e.runtimeType}');
    }),
  );

  // Siri / Shortcuts read the snapshot on iOS only; it lives as long as the app.
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    SiriSnapshotSync(container).start();
  }

  registerPhosphorLicense();
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const NavigateMyDayApp(),
    ),
  );
}

/// Root widget: theme configuration, the router and the toast host.
///
/// Must sit below a `ProviderScope` that overrides [initialSettingsProvider]
/// and `secureStoreProvider` (`main()` does; tests override them too).
class NavigateMyDayApp extends ConsumerStatefulWidget {
  const NavigateMyDayApp({super.key});

  @override
  ConsumerState<NavigateMyDayApp> createState() => _NavigateMyDayAppState();
}

class _NavigateMyDayAppState extends ConsumerState<NavigateMyDayApp>
    with WidgetsBindingObserver {
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Subscribed at startup so a cold-start link (the first event) is caught.
    _linkSubscription = ref
        .read(deepLinkSourceProvider)
        .links
        .listen(
          _onLink,
          onError: (Object e) =>
              debugPrint('Deep link stream failed: ${e.runtimeType}'),
        );
  }

  @override
  void dispose() {
    unawaited(_linkSubscription?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Re-reads the OS permissions when the user comes back, for example from
  /// the OS settings (S-R37).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(
        ref
            .read(permissionStatusNotifierProvider.notifier)
            .onAppResumed()
            .catchError((Object e) {
              debugPrint(
                'Permission refresh on resume failed: ${e.runtimeType}',
              );
            }),
      );
      unawaited(_refreshCalendars());
    }
  }

  /// On resume: restores the calendar sessions again (a source that was
  /// signed out or offline may work now), then refreshes the events of the
  /// active source. Errors are logged, never thrown.
  Future<void> _refreshCalendars() async {
    try {
      await ref.read(calendarAccountsProvider.notifier).restoreAll();
    } on Object catch (e) {
      debugPrint('Calendar account restore on resume failed: ${e.runtimeType}');
    }
    // Events exist from the shell on; not while onboarding is shown.
    if (!mounted || !ref.read(settingsNotifierProvider).hasOnboarded) return;
    try {
      await ref.read(eventsProvider.notifier).refresh();
    } on Object catch (e) {
      debugPrint('Calendar refresh on resume failed: ${e.runtimeType}');
    }
  }

  /// An invite link (`https://fenna.tech/join/<code>` or the legacy scheme):
  /// dismisses open sheets and pages, then lets the router open the Groups hub
  /// (or onboarding first), where the code is prefilled (never joined
  /// automatically). Other links are ignored (V-NAV-19).
  void _onLink(Uri uri) {
    final code = JoinLinks.codeFromUri(uri);
    if (code == null) {
      debugPrint('Ignoring a link that is not a group invite');
      return;
    }
    // After the frame, so a cold-start link finds the router.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted) return;
        goDismissingOverlays(ref.read(appRouterProvider), AppRoutes.join(code));
      })
      ..ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsNotifierProvider);
    final themeMode = switch (settings.themePreference) {
      AppThemePreference.system => ThemeMode.system,
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.dark => ThemeMode.dark,
    };

    return MaterialApp.router(
      routerConfig: ref.watch(appRouterProvider),
      builder: (context, child) =>
          _AppToastHost(child: child ?? const SizedBox.shrink()),
      onGenerateTitle: (c) => AppLocalizations.of(c).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.build(settings.colorScheme, Brightness.light),
      darkTheme: AppTheme.build(settings.colorScheme, Brightness.dark),
      themeMode: themeMode,
      // A scheme or mode change re-themes at once (V-GLB-2).
      themeAnimationDuration: Duration.zero,
      debugShowCheckedModeBanner: false,
    );
  }
}

/// The app-wide [ToastHost]: action and error toasts stay open when "Always
/// show navigation" is on, and sit above the nav pill clearance (V-NAV-27,
/// V-NAV-28).
class _AppToastHost extends ConsumerWidget {
  const _AppToastHost({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final persistent = ref.watch(
      settingsNotifierProvider.select((s) => s.alwaysShowNavigation),
    );
    final clearance = ref.watch(toastBottomClearanceProvider);
    return ValueListenableBuilder<double>(
      valueListenable: clearance,
      builder: (context, extent, _) => ToastHost(
        controller: ref.watch(toastControllerProvider),
        bottomClearance: extent,
        persistentTasks: persistent,
        child: child,
      ),
    );
  }
}
