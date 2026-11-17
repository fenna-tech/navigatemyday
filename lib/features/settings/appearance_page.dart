import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/theme/app_icons.dart';

/// Appearance, theme, and visual customization page (S14).
class AppearancePage extends ConsumerWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final settings = ref.watch(settingsNotifierProvider);
    final notifier = ref.read(settingsNotifierProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(AppIcons.back.regular, color: palette.foreground),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          l10n.appearanceTitle,
          style: textTheme.titleLarge?.copyWith(color: palette.foreground),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(AppStroke.hairline),
          child: Container(color: palette.border, height: AppStroke.hairline),
        ),
      ),
      body: Builder(
        builder: (context) {
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: <Widget>[
              // Theme Section
              _buildSectionHeader(
                context,
                l10n.appearanceSectionTheme.toUpperCase(),
              ),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: _cardDecoration(palette),
                child: SizedBox(
                  width: double.infinity,
                  child: CupertinoSlidingSegmentedControl<AppThemePreference>(
                    groupValue: settings.themePreference,
                    backgroundColor: palette.border.withValues(alpha: 0.5),
                    thumbColor: palette.surface,
                    children: <AppThemePreference, Widget>{
                      AppThemePreference.system: _SegmentLabel(
                        l10n.appearanceThemeSystem,
                        wide: true,
                      ),
                      AppThemePreference.light: _SegmentLabel(
                        l10n.appearanceThemeLight,
                        wide: true,
                      ),
                      AppThemePreference.dark: _SegmentLabel(
                        l10n.appearanceThemeDark,
                        wide: true,
                      ),
                    },
                    onValueChanged: (pref) {
                      if (pref != null) {
                        notifier.setThemePreference(pref);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: _cardDecoration(palette),
                child: Semantics(
                  label: l10n.appearanceColorSchemeLabel,
                  container: true,
                  child: SizedBox(
                    width: double.infinity,
                    child: CupertinoSlidingSegmentedControl<AppColorScheme>(
                      groupValue: settings.colorScheme,
                      backgroundColor: palette.border.withValues(alpha: 0.5),
                      thumbColor: palette.surface,
                      children: <AppColorScheme, Widget>{
                        AppColorScheme.earth: _SegmentLabel(
                          l10n.appearanceColorSchemeEarth,
                          wide: true,
                        ),
                        AppColorScheme.forest: _SegmentLabel(
                          l10n.appearanceColorSchemeForest,
                          wide: true,
                        ),
                        AppColorScheme.coast: _SegmentLabel(
                          l10n.appearanceColorSchemeCoast,
                          wide: true,
                        ),
                        AppColorScheme.dusk: _SegmentLabel(
                          l10n.appearanceColorSchemeDusk,
                          wide: true,
                        ),
                      },
                      onValueChanged: (scheme) {
                        if (scheme != null) {
                          notifier.setColorScheme(scheme);
                        }
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              // Display Section
              _buildSectionHeader(
                context,
                l10n.appearanceSectionDisplay.toUpperCase(),
              ),
              Container(
                decoration: _cardDecoration(palette),
                child: Column(
                  children: <Widget>[
                    _buildSwitchRow(
                      context,
                      title: l10n.appearanceTime24Title,
                      subtitle: l10n.appearanceTime24Subtitle,
                      value: settings.use24HourTime,
                      onChanged: notifier.setUse24HourTime,
                    ),
                    _buildDivider(palette),
                    _buildSwitchRow(
                      context,
                      title: l10n.appearanceAlwaysShowNavigationTitle,
                      subtitle: l10n.appearanceAlwaysShowNavigationSubtitle,
                      value: settings.alwaysShowNavigation,
                      onChanged: notifier.setAlwaysShowNavigation,
                    ),
                    _buildDivider(palette),
                    _buildSwitchRow(
                      context,
                      title: l10n.appearanceShowPageBarTitle,
                      subtitle: l10n.appearanceShowPageBarSubtitle,
                      value: settings.showPageBar,
                      onChanged: notifier.setShowPageBar,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  BoxDecoration _cardDecoration(AppPalette palette) {
    return BoxDecoration(
      color: palette.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      border: Border.all(color: palette.border),
    );
  }

  Widget _buildDivider(AppPalette palette) {
    return Divider(
      height: AppStroke.hairline,
      thickness: AppStroke.hairline,
      indent: AppSpacing.lg,
      color: palette.border,
    );
  }

  Widget _buildSectionHeader(BuildContext context, String text) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.xs,
        bottom: AppSpacing.sm,
      ),
      child: Text(
        text,
        style: AppTextStyles.tabular(
          Theme.of(context).textTheme.labelSmall!
              .copyWith(color: palette.mutedForeground),
        ),
      ),
    );
  }

  Widget _buildSwitchRow(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      color: palette.foreground,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: palette.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 44, // switch control size, not a gap
              child: CupertinoSwitch(
                value: value,
                activeTrackColor: palette.primaryFill,
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Segment text for the sliding segmented controls.
class _SegmentLabel extends StatelessWidget {
  const _SegmentLabel(this.text, {this.wide = false});

  final String text;

  /// Wider vertical padding used by the theme selector.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: wide ? AppSpacing.sm : AppSpacing.md,
        vertical: wide ? AppSpacing.md : AppSpacing.sm,
      ),
      child: Text(text, style: Theme.of(context).textTheme.labelMedium),
    );
  }
}
