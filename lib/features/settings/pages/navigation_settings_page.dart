import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/settings_scaffold.dart';
import 'package:navigatemyday/features/settings/widgets/settings_section_label.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/ui/ui.dart';

/// Settings -> Navigation page (V-SET-4, V-SET-17, V-SET-20, A11Y-SET-3).
///
/// Default travel mode, the Maps app (iOS only: Android has one option) and
/// "Announce destination".
class NavigationSettingsPage extends ConsumerWidget {
  const NavigationSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsNotifierProvider);
    final notifier = ref.read(settingsNotifierProvider.notifier);
    final mapsApps = MapsAppPreference.availableOn(defaultTargetPlatform);

    return SettingsScaffold(
      title: l10n.settingsRowNavigation,
      children: [
        SettingsSectionLabel(l10n.settingsDefaultTravelModeSection),
        AppSegmented<TravelMode>(
          groupLabel: l10n.settingsDefaultTravelModeSection,
          stackWhenTight: true,
          segments: [
            AppSegment(
              value: TravelMode.driving,
              label: l10n.settingsTravelSegmentDrive,
            ),
            AppSegment(
              value: TravelMode.transit,
              label: l10n.settingsTravelSegmentTransit,
            ),
            AppSegment(
              value: TravelMode.walking,
              label: l10n.settingsTravelSegmentWalk,
            ),
            AppSegment(
              value: TravelMode.cycling,
              label: l10n.settingsTravelSegmentBike,
            ),
          ],
          value: settings.defaultTravelMode,
          onChanged: notifier.setDefaultTravelMode,
        ),
        if (mapsApps.length > 1) ...[
          SettingsSectionLabel(l10n.settingsMapsAppTitle),
          AppRadioGroup(
            label: l10n.settingsMapsAppTitle,
            child: Column(
              children: [
                for (final app in mapsApps)
                  AppRadioRow(
                    title: l10n.mapsAppLabel(app),
                    selected: settings.mapsApp == app,
                    onTap: () => notifier.setMapsApp(app),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xxl),
        SettingsToggleRow(
          title: l10n.settingsAutoStartNavigation,
          subtitle: l10n.settingsAutoStartNavigationSubtitle,
          value: settings.autoStartNavigation,
          onChanged: notifier.setAutoStartNavigation,
        ),
        SettingsToggleRow(
          title: l10n.settingsAnnounceDestination,
          subtitle: l10n.settingsAnnounceDestinationSubtitle,
          value: settings.announceDestination,
          onChanged: notifier.setAnnounceDestination,
        ),
      ],
    );
  }
}
