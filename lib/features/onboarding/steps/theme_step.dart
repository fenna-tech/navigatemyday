import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/features/onboarding/widgets/onboarding_step_scaffold.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_radio_group.dart';
import 'package:navigatemyday/ui/app_segmented.dart';
import 'package:navigatemyday/ui/theme_card.dart';

/// Step 6 of 6: Theme (V-ONB-8). Choosing a card or a mode re-themes the
/// screen at once; "Finish" completes onboarding.
class ThemeStep extends ConsumerStatefulWidget {
  const ThemeStep({
    super.key,
    required this.headingFocusNode,
    required this.onFinish,
    required this.onBack,
    this.reverse = false,
  });

  final FocusNode headingFocusNode;
  final VoidCallback onFinish;
  final VoidCallback onBack;
  final bool reverse;

  @override
  ConsumerState<ThemeStep> createState() => _ThemeStepState();
}

class _ThemeStepState extends ConsumerState<ThemeStep> {
  bool _finishing = false;

  void _finish() {
    if (_finishing) return;
    _finishing = true;
    widget.onFinish();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsNotifierProvider);
    final notifier = ref.read(settingsNotifierProvider.notifier);
    final brightness = Theme.of(context).brightness;
    final singleColumn = MediaQuery.textScalerOf(context).scale(1) >= 1.3;

    String schemeName(AppColorScheme scheme) => switch (scheme) {
      AppColorScheme.earth => l10n.appearanceColorSchemeEarth,
      AppColorScheme.forest => l10n.appearanceColorSchemeForest,
      AppColorScheme.coast => l10n.appearanceColorSchemeCoast,
      AppColorScheme.dusk => l10n.appearanceColorSchemeDusk,
    };

    Widget card(AppColorScheme scheme) {
      final name = schemeName(scheme);
      final selected = settings.colorScheme == scheme;
      void onTap() => notifier.setColorScheme(scheme);
      // The node label differs from the visible name, so the card's own node
      // is replaced by one with the full spoken label (swatches excluded).
      return Semantics(
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        label: scheme == AppColorScheme.earth
            ? l10n.settingsThemeCardSemantic(
                name,
                l10n.settingsThemeDescriptionDefault,
              )
            : name,
        onTap: onTap,
        excludeSemantics: true,
        child: ThemeCard(
          scheme: scheme,
          brightness: brightness,
          label: name,
          selected: selected,
          onTap: onTap,
        ),
      );
    }

    const schemes = AppColorScheme.values;
    final Widget grid = singleColumn
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < schemes.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.md),
                card(schemes[i]),
              ],
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var r = 0; r < schemes.length; r += 2) ...[
                if (r > 0) const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: card(schemes[r])),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: r + 1 < schemes.length
                          ? card(schemes[r + 1])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ],
            ],
          );

    return OnboardingStepScaffold(
      step: 6,
      heading: l10n.onbThemeTitle,
      headingFocusNode: widget.headingFocusNode,
      body: l10n.onbThemeBody,
      reverse: widget.reverse,
      onBack: widget.onBack,
      primaryAction: AppButton(
        label: l10n.onbFinish,
        expand: true,
        onPressed: _finish,
      ),
      children: [
        AppRadioGroup(label: l10n.appearanceColorSchemeLabel, child: grid),
        AppSegmented<AppThemePreference>(
          groupLabel: l10n.onbThemeModeLabel,
          stackWhenTight: true,
          value: settings.themePreference,
          onChanged: notifier.setThemePreference,
          segments: [
            AppSegment(
              value: AppThemePreference.light,
              label: l10n.appearanceThemeLight,
            ),
            AppSegment(
              value: AppThemePreference.dark,
              label: l10n.appearanceThemeDark,
            ),
            AppSegment(
              value: AppThemePreference.system,
              label: l10n.appearanceThemeSystem,
            ),
          ],
        ),
      ],
    );
  }
}
