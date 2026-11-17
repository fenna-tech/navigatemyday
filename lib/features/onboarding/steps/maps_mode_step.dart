import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/onboarding/widgets/onboarding_step_scaffold.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_radio_group.dart';
import 'package:navigatemyday/ui/app_radio_row.dart';
import 'package:navigatemyday/ui/app_segmented.dart';

/// Step 5 of 6: Maps and mode (V-ONB-7). The Maps app rows only show when the
/// platform offers a choice (iOS); the travel mode segmented control always
/// does. Changes apply and persist at once.
class MapsModeStep extends ConsumerWidget {
  const MapsModeStep({
    super.key,
    required this.headingFocusNode,
    required this.onNext,
    required this.onBack,
    this.reverse = false,
  });

  final FocusNode headingFocusNode;
  final VoidCallback onNext;
  final VoidCallback onBack;
  final bool reverse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsNotifierProvider);
    final notifier = ref.read(settingsNotifierProvider.notifier);
    final apps = MapsAppPreference.availableOn(defaultTargetPlatform);
    final selectedApp = MapsAppPreference.resolve(
      defaultTargetPlatform,
      settings.mapsApp,
    );

    return OnboardingStepScaffold(
      step: 5,
      heading: l10n.onbMapsTitle,
      headingFocusNode: headingFocusNode,
      body: l10n.onbMapsBody,
      reverse: reverse,
      onBack: onBack,
      primaryAction: AppButton(
        label: l10n.onboardingContinue,
        expand: true,
        onPressed: onNext,
      ),
      children: [
        if (apps.length > 1)
          AppRadioGroup(
            label: l10n.onbMapsAppLabel,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final app in apps)
                  AppRadioRow(
                    title: l10n.mapsAppLabel(app),
                    selected: app == selectedApp,
                    onTap: () => notifier.setMapsApp(app),
                  ),
              ],
            ),
          ),
        AppSegmented<TravelMode>(
          groupLabel: l10n.onbTravelModeLabel,
          stackWhenTight: true,
          value: settings.defaultTravelMode,
          onChanged: notifier.setDefaultTravelMode,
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
        ),
      ],
    );
  }
}
