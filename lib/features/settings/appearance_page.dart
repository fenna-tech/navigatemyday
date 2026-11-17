import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/settings_scaffold.dart';
import 'package:navigatemyday/features/settings/widgets/settings_section_label.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/ui/ui.dart';

/// Appearance page, Settings v2 (V-SET-14, V-SET-20, V-SET-21, V-NAV-28).
class AppearancePage extends ConsumerWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsNotifierProvider);
    final notifier = ref.read(settingsNotifierProvider.notifier);
    final l10n = AppLocalizations.of(context);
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

    return SettingsScaffold(
      title: l10n.settingsRowAppearance,
      children: [
        SettingsSectionLabel(l10n.settingsColorThemeSection),
        AppRadioGroup(label: l10n.settingsColorThemeSection, child: grid),
        SettingsSectionLabel(l10n.settingsModeSection),
        AppSegmented<AppThemePreference>(
          groupLabel: l10n.settingsModeSection,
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
        const SizedBox(height: AppSpacing.xxl),
        SettingsToggleRow(
          title: l10n.appearanceTime24Title,
          value: settings.use24HourTime,
          onChanged: notifier.setUse24HourTime,
        ),
        SettingsToggleRow(
          title: l10n.appearanceAlwaysShowNavigationTitle,
          subtitle: l10n.appearanceAlwaysShowNavigationSubtitle,
          value: settings.alwaysShowNavigation,
          onChanged: notifier.setAlwaysShowNavigation,
        ),
      ],
    );
  }
}
