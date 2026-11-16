import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/app/app_shell.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/calendar_live_overrides.dart';
import 'package:navigatemyday/data/settings/settings_repository.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';
import 'package:navigatemyday/data/storage/flutter_secure_store.dart';
import 'package:navigatemyday/data/storage/secure_store_provider.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/onboarding/onboarding_flow.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_sync.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();

  // The settings are read before the first frame, so the first route
  // (onboarding or the shell) and the theme are right from the start (S-R6).
  // A failed read falls back to the defaults.
  late final AppSettings startupSettings;
  final container = ProviderContainer(
    overrides: [
      initialSettingsProvider.overrideWith((ref) => startupSettings),
      // Keychain / Keystore for the device id and group tokens. Wired here
      // because the plugin cannot be imported from provider files (build.yaml).
      secureStoreProvider.overrideWithValue(const FlutterSecureStore()),
      // The real calendar providers and, on iOS, the EventKit permission
      // service: their plugins cannot be imported from provider files either.
      ...calendarLiveOverrides(),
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
      debugPrint('Calendar account restore failed: $e');
    }),
  );

  // Siri / Shortcuts read the snapshot on iOS only; it lives as long as the app.
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    SiriSnapshotSync(container).start();
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const NavigateMyDayApp(),
    ),
  );
}

/// Root widget: theme configuration, onboarding, and the app shell.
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
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  bool _joinPushPending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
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
              debugPrint('Permission refresh on resume failed: $e');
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
      debugPrint('Calendar account restore on resume failed: $e');
    }
    // Events exist from the shell on; not while onboarding is shown.
    if (!mounted || !ref.read(settingsNotifierProvider).hasOnboarded) return;
    try {
      await ref.read(eventsProvider.notifier).refresh();
    } on Object catch (e) {
      debugPrint('Calendar refresh on resume failed: $e');
    }
  }

  /// "Join a shared group" (S-R4): completes onboarding, then opens the Groups
  /// hub, whose join section is the entry point, once the shell is in place.
  void _joinGroupAfterOnboarding() {
    if (_joinPushPending) return; // a double tap pushes once
    _joinPushPending = true;
    ref.read(settingsNotifierProvider.notifier).completeOnboarding();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _joinPushPending = false;
      _navigatorKey.currentState?.push(
        CupertinoPageRoute<void>(builder: (ctx) => const GroupsHubPage()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsNotifierProvider);
    final themeMode = switch (settings.themePreference) {
      AppThemePreference.system => ThemeMode.system,
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.dark => ThemeMode.dark,
    };

    return MaterialApp(
      navigatorKey: _navigatorKey,
      onGenerateTitle: (c) => AppLocalizations.of(c).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      debugShowCheckedModeBanner: false,
      home: !settings.hasOnboarded
          ? OnboardingFlow(onJoinGroup: _joinGroupAfterOnboarding)
          : const AppShell(),
    );
  }
}
