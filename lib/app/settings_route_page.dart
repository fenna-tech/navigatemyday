import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_theme.dart';

/// The `/home/settings` page: Settings under a 48 dp back chevron that
/// returns to Home (V-NAV-7, V-AC-2, A11Y-NAV-11).
class SettingsRoutePage extends StatelessWidget {
  const SettingsRoutePage({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.background,
        scrolledUnderElevation: 0,
        elevation: 0,
        leading: IconButton(
          icon: Icon(AppIcons.back.regular, color: palette.foreground),
          tooltip: AppLocalizations.of(context).onboardingBackTooltip,
          constraints: const BoxConstraints(
            minWidth: AppSizes.minTapTarget,
            minHeight: AppSizes.minTapTarget,
          ),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
        ),
      ),
      body: const SettingsPage(),
    );
  }
}
