import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';

/// Appearance, theme, and visual customization page (S14).
class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key, required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(CupertinoIcons.chevron_back, color: palette.foreground),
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
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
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
                    groupValue: controller.themePreference,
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
                        controller.setThemePreference(pref);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              // Contrast & Density Section
              _buildSectionHeader(
                context,
                l10n.appearanceSectionContrastDensity.toUpperCase(),
              ),
              Container(
                decoration: _cardDecoration(palette),
                child: Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.md,
                      ),
                      child: Row(
                        children: <Widget>[
                          Text(
                            l10n.appearanceContrastLabel,
                            style: textTheme.titleSmall?.copyWith(
                              color: palette.foreground,
                            ),
                          ),
                          const Spacer(),
                          CupertinoSlidingSegmentedControl<
                            AppContrastPreference
                          >(
                            groupValue: controller.contrastPreference,
                            backgroundColor: palette.border.withValues(
                              alpha: 0.5,
                            ),
                            thumbColor: palette.surface,
                            children: <AppContrastPreference, Widget>{
                              AppContrastPreference.standard: _SegmentLabel(
                                l10n.appearanceContrastStandard,
                              ),
                              AppContrastPreference.high: _SegmentLabel(
                                l10n.appearanceContrastHigh,
                              ),
                            },
                            onValueChanged: (val) {
                              if (val != null) {
                                controller.setContrastPreference(val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    _buildDivider(palette),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.md,
                      ),
                      child: Row(
                        children: <Widget>[
                          Text(
                            l10n.appearanceDensityLabel,
                            style: textTheme.titleSmall?.copyWith(
                              color: palette.foreground,
                            ),
                          ),
                          const Spacer(),
                          CupertinoSlidingSegmentedControl<
                            AppDensityPreference
                          >(
                            groupValue: controller.densityPreference,
                            backgroundColor: palette.border.withValues(
                              alpha: 0.5,
                            ),
                            thumbColor: palette.surface,
                            children: <AppDensityPreference, Widget>{
                              AppDensityPreference.comfortable: _SegmentLabel(
                                l10n.appearanceDensityComfortable,
                              ),
                              AppDensityPreference.compact: _SegmentLabel(
                                l10n.appearanceDensityCompact,
                              ),
                            },
                            onValueChanged: (val) {
                              if (val != null) {
                                controller.setDensityPreference(val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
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
                      value: controller.use24HourTime,
                      onChanged: controller.setUse24HourTime,
                    ),
                    _buildDivider(palette),
                    _buildSwitchRow(
                      context,
                      title: l10n.appearanceEmphasizePlacesTitle,
                      subtitle: l10n.appearanceEmphasizePlacesSubtitle,
                      value: controller.emphasizePlaces,
                      onChanged: controller.setEmphasizePlaces,
                    ),
                    _buildDivider(palette),
                    _buildSwitchRow(
                      context,
                      title: l10n.appearanceShowPageBarTitle,
                      subtitle: l10n.appearanceShowPageBarSubtitle,
                      value: controller.showPageBar,
                      onChanged: controller.setShowPageBar,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              // App Icon Section
              _buildSectionHeader(
                context,
                l10n.appearanceSectionAppIcon.toUpperCase(),
              ),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _AppIconCard(
                      label: l10n.appearanceIconStandard,
                      isSelected: controller.appIcon == AppIconOption.standard,
                      color: palette.appIconStandard,
                      onTap: () =>
                          controller.setAppIcon(AppIconOption.standard),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _AppIconCard(
                      label: l10n.appearanceIconMonochrome,
                      isSelected:
                          controller.appIcon == AppIconOption.monochrome,
                      color: palette.appIconMonochrome,
                      onTap: () =>
                          controller.setAppIcon(AppIconOption.monochrome),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _AppIconCard(
                      label: l10n.appearanceIconFounders,
                      isSelected: controller.appIcon == AppIconOption.founders,
                      color: palette.appIconFounders,
                      onTap: () =>
                          controller.setAppIcon(AppIconOption.founders),
                    ),
                  ),
                ],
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

class _AppIconCard extends StatelessWidget {
  const _AppIconCard({
    required this.label,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: AnimatedContainer(
          duration: AppMotion.fast,
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.lg,
            horizontal: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: isSelected ? palette.primary : palette.border,
              width: isSelected ? AppStroke.selected : AppStroke.hairline,
            ),
          ),
          child: Column(
            children: <Widget>[
              // Squircle vector icon preview
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: color.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    CupertinoIcons.compass,
                    size: 28,
                    color: palette.onAccent,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                label,
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? palette.primary : palette.foreground,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Icon(
                isSelected
                    ? CupertinoIcons.checkmark_circle_fill
                    : CupertinoIcons.circle,
                size: 16,
                color: isSelected ? palette.primary : palette.mutedForeground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
