import 'package:flutter/material.dart';
import 'package:navigatemyday/app/app_shell.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/onboarding/onboarding_flow.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';

void main() {
  runApp(const NavigateMyDayApp());
}

/// Root widget hosting theme configuration, onboarding, and the app shell.
class NavigateMyDayApp extends StatefulWidget {
  const NavigateMyDayApp({
    super.key,
    this.settingsController,
  });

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
    return ListenableBuilder(
      listenable: _settingsController,
      builder: (context, _) {
        final themeMode = switch (_settingsController.themePreference) {
          AppThemePreference.system => ThemeMode.system,
          AppThemePreference.light => ThemeMode.light,
          AppThemePreference.dark => ThemeMode.dark,
        };

        return MaterialApp(
          title: 'NavigateMyDay',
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
    );
  }
}