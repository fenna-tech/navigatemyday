import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/app/app_shell.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/data/storage/flutter_secure_store.dart';
import 'package:navigatemyday/data/storage/secure_store_provider.dart';
import 'package:navigatemyday/features/events/providers/settings_controller_provider.dart';
import 'package:navigatemyday/features/onboarding/onboarding_flow.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  runApp(const NavigateMyDayApp());
}

/// Root widget hosting the `ProviderScope`, theme configuration, onboarding,
/// and the app shell.
///
/// The `ProviderScope` is the root of NavigateMyDayApp so that it can expose
/// this widget's [SettingsController] through `settingsControllerProvider`.
class NavigateMyDayApp extends StatefulWidget {
  const NavigateMyDayApp({super.key, this.settingsController});

  final SettingsController? settingsController;

  @override
  State<NavigateMyDayApp> createState() => _NavigateMyDayAppState();
}

class _NavigateMyDayAppState extends State<NavigateMyDayApp> {
  late final SettingsController _settingsController;
  bool _ownsSettingsController = false;

  @override
  void initState() {
    super.initState();
    if (widget.settingsController != null) {
      _settingsController = widget.settingsController!;
    } else {
      _settingsController = SettingsController();
      _ownsSettingsController = true;
    }
  }

  @override
  void dispose() {
    if (_ownsSettingsController) {
      _settingsController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        settingsControllerProvider.overrideWithValue(_settingsController),
        // Keychain / Keystore for the device id and group tokens. Wired here
        // because the plugin cannot be imported from provider files (build.yaml).
        secureStoreProvider.overrideWithValue(const FlutterSecureStore()),
      ],
      child: ListenableBuilder(
        listenable: _settingsController,
        builder: (context, _) {
          final themeMode = switch (_settingsController.themePreference) {
            AppThemePreference.system => ThemeMode.system,
            AppThemePreference.light => ThemeMode.light,
            AppThemePreference.dark => ThemeMode.dark,
          };

          return MaterialApp(
            onGenerateTitle: (c) => AppLocalizations.of(c).appTitle,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            debugShowCheckedModeBanner: false,
            home: !_settingsController.hasOnboarded
                ? OnboardingFlow(
                    controller: _settingsController,
                    onJoinGroup: () {
                      _settingsController.completeOnboarding();
                    },
                  )
                : AppShell(settingsController: _settingsController),
          );
        },
      ),
    );
  }
}
